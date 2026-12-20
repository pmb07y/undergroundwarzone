--!strict
-- Gardening: el servidor asigna un GrassPatch crecido a cada jugador en turno; se corta con un prompt
-- de mantener pulsado (el servidor mide HoldBegan → Triggered). El parche cortado vuelve a crecer en
-- RegrowMin–RegrowMax s. Solo paga el parche asignado.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local JobsConfig = require(Shared.Config.Jobs)
local MapConfig = require(Shared.Config.MapLayoutConfig)
local Texts = require(Shared.Config.Texts)
local Parts = require(script.Parent.Parent.MapBuilder.Parts)
local HoldTracker = require(script.Parent.HoldTracker)
local JobService = require(script.Parent.Parent.Services.JobService)
local NotifyService = require(script.Parent.Parent.Services.NotifyService)

local GardeningJob = {}

local JOB_ID = "Gardening"
local Rules = JobsConfig.Gardening
local Balance = JobsConfig.Balance.Gardening
local Style = MapConfig.Gardening

type Patch = { part: BasePart, prompt: ProximityPrompt, grown: boolean, owner: Player?, size: Vector3, cframe: CFrame }

local patches: { Patch } = {}
local assigned: { [Player]: Patch } = {}
local holds = HoldTracker.new(function(player: Player): boolean
	return JobService.isOnShift(player, JOB_ID)
end)
local random = Random.new()

local function setGrown(patch: Patch, grown: boolean)
	patch.grown = grown
	patch.part:SetAttribute("State", if grown then "Grown" else "Cut")
	patch.prompt.Enabled = grown
	if grown then
		patch.part.Size = patch.size
		patch.part.CFrame = patch.cframe
		patch.part.Color = Parts.color(Style.patchColor)
	else
		-- Cortado: más bajo y amarillento, apoyado en el mismo suelo.
		local height = patch.size.Y * Style.cutHeightRatio
		patch.part.Size = Vector3.new(patch.size.X, height, patch.size.Z)
		patch.part.CFrame = patch.cframe * CFrame.new(0, (height - patch.size.Y) / 2, 0)
		patch.part.Color = Parts.color(Style.cutColor)
	end
end

local function assignPatch(player: Player, notifyIfNone: boolean)
	if assigned[player] or not JobService.isOnShift(player, JOB_ID) then
		return
	end
	local free: { Patch } = {}
	for _, patch in patches do
		if patch.grown and not patch.owner then
			table.insert(free, patch)
		end
	end
	if #free == 0 then
		JobService.setTargets(player, JOB_ID, {})
		if notifyIfNone then
			NotifyService.send(player, "Info", Texts.Jobs.NoPatchFree)
		end
		return
	end
	local patch = free[random:NextInteger(1, #free)]
	patch.owner = player
	assigned[player] = patch
	JobService.setTargets(player, JOB_ID, { patch.part })
end

-- Da parche a quien esté en turno sin parche (al volver a crecer uno o al liberarse uno crecido).
local function assignWaiting()
	for _, player in Players:GetPlayers() do
		if JobService.isOnShift(player, JOB_ID) and not assigned[player] then
			assignPatch(player, false)
		end
	end
end

local function release(player: Player)
	local patch = assigned[player]
	holds:clear(player)
	if patch then
		patch.owner = nil
		assigned[player] = nil
		if patch.grown then
			assignWaiting()
		end
	end
end

local function onTriggered(player: Player, patch: Patch)
	local held = holds:consume(player, patch, Rules.HoldSeconds, JobsConfig.Common.HoldTolerance)
	if assigned[player] ~= patch then
		NotifyService.send(player, "Info", Texts.Jobs.NotYourTask)
		return
	end
	if not patch.grown or not JobService.checkTask(player, JOB_ID, patch.part) then
		return
	end
	if not held then
		return
	end
	-- Primero se corta (deja de estar libre) y luego se libera, para no reasignarlo a otro.
	setGrown(patch, false)
	release(player)
	JobService.markTask(player)
	JobService.pay(player, JOB_ID, Balance.payPerTask, Balance.famePerTask)
	task.delay(random:NextNumber(Rules.RegrowMin, Rules.RegrowMax), function()
		setGrown(patch, true)
		assignWaiting()
	end)
	assignPatch(player, true)
end

function GardeningJob.init() end

function GardeningJob.onClockIn(player: Player)
	assignPatch(player, true)
end

function GardeningJob.onClockOut(player: Player, _reason: string)
	release(player)
	JobService.setTargets(player, JOB_ID, {})
end

function GardeningJob.onPlayerRemoving(player: Player)
	release(player)
end

-- Sin efecto en este trabajo (contrato de JobService.JobModule).
function GardeningJob.onLeftZone(_player: Player) end

function GardeningJob.start()
	for _, part in CollectionService:GetTagged("GrassPatch") do
		if not part:IsA("BasePart") then
			continue
		end
		local prompt =
			JobService.createPrompt(part, Texts.Jobs.Cut, JobService.jobName(JOB_ID), Rules.HoldSeconds, true)
		local patch: Patch =
			{ part = part, prompt = prompt, grown = true, owner = nil, size = part.Size, cframe = part.CFrame }
		table.insert(patches, patch)
		holds:attach(prompt, patch)
		prompt.Triggered:Connect(function(player: Player)
			onTriggered(player, patch)
		end)
	end
end

return GardeningJob
