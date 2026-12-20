--!strict
-- Construction: recoger material en un MaterialPickup y entregarlo en el MaterialDropoff que asigna el
-- servidor. El servidor marca CarryingMaterial, suelda un bloque visual al personaje y exige un tiempo
-- mínimo de trayecto (distancia / (WalkSpeed × factor)) contra teletransportes.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local JobsConfig = require(Shared.Config.Jobs)
local MapConfig = require(Shared.Config.MapLayoutConfig)
local Texts = require(Shared.Config.Texts)
local JobRules = require(Shared.Jobs.JobRules)
local Parts = require(script.Parent.Parent.MapBuilder.Parts)
local JobService = require(script.Parent.Parent.Services.JobService)
local NotifyService = require(script.Parent.Parent.Services.NotifyService)

local ConstructionJob = {}

local JOB_ID = "Construction"
local ATTRIBUTE = "CarryingMaterial"
local Rules = JobsConfig.Construction
local Balance = JobsConfig.Balance.Construction

-- lastPos / lastSampleAt: última muestra de posición (anti-teletransporte durante el trayecto).
type Carry = {
	pickedAt: number,
	from: Vector3,
	dropoff: BasePart,
	visual: BasePart,
	lastPos: Vector3,
	lastSampleAt: number,
}

local carrying: { [Player]: Carry } = {}
local lastPickup: { [Player]: number } = {}
local pickups: { BasePart } = {}
local dropoffs: { BasePart } = {}
local random = Random.new()

local function dropMaterial(player: Player, notify: boolean)
	local carry = carrying[player]
	if not carry then
		return
	end
	carrying[player] = nil
	carry.visual:Destroy()
	if player.Parent ~= nil then
		player:SetAttribute(ATTRIBUTE, nil)
		if notify then
			NotifyService.send(player, "Warning", Texts.Jobs.MaterialLost)
		end
	end
end

local function weldVisual(root: BasePart): BasePart
	local style = MapConfig.Construction.carry
	local part = Instance.new("Part")
	part.Name = "CarriedMaterial"
	part.Size = Parts.vec3(style.size)
	part.Color = Parts.color(style.color)
	part.Material = Parts.material(style.material)
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	local offset = style.offset
	part.CFrame = root.CFrame * CFrame.new(offset.x, offset.y, offset.z)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
	part.Parent = root.Parent
	return part
end

local function onPickup(player: Player, pickup: BasePart)
	if carrying[player] or not JobService.checkTask(player, JOB_ID, pickup) then
		return
	end
	local now = os.clock()
	if now - (lastPickup[player] or 0) < Rules.PickupCooldown then
		return
	end
	local root = JobService.rootPart(player)
	if not root or #dropoffs == 0 then
		return
	end
	lastPickup[player] = now
	local dropoff = dropoffs[random:NextInteger(1, #dropoffs)]
	carrying[player] = {
		pickedAt = now,
		from = pickup.Position,
		dropoff = dropoff,
		visual = weldVisual(root),
		lastPos = root.Position,
		lastSampleAt = now,
	}
	player:SetAttribute(ATTRIBUTE, true)
	JobService.markTask(player)
	JobService.setTargets(player, JOB_ID, { dropoff })
end

local function onDropoff(player: Player, dropoff: BasePart)
	local carry = carrying[player]
	if not carry then
		return
	end
	if carry.dropoff ~= dropoff then
		NotifyService.send(player, "Info", Texts.Jobs.NotYourTask)
		return
	end
	if not JobService.checkTask(player, JOB_ID, dropoff) then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	-- WalkSpeed leído en el servidor: lo que cambie el cliente no se replica.
	local walkSpeed = if humanoid then humanoid.WalkSpeed else 0
	local distance = (dropoff.Position - carry.from).Magnitude
	if os.clock() - carry.pickedAt < JobRules.minTravelTime(distance, walkSpeed, Rules.SpeedFactor) then
		NotifyService.send(player, "Warning", Texts.Jobs.TooFast)
		dropMaterial(player, false)
		JobService.setTargets(player, JOB_ID, pickups)
		return
	end
	dropMaterial(player, false)
	JobService.markTask(player)
	JobService.pay(player, JOB_ID, Balance.payPerTask, Balance.famePerTask)
	JobService.setTargets(player, JOB_ID, pickups)
end

function ConstructionJob.init() end

function ConstructionJob.onClockIn(player: Player)
	JobService.setTargets(player, JOB_ID, pickups)
end

-- Fichar la salida o morir: el material se pierde.
function ConstructionJob.onClockOut(player: Player, reason: string)
	dropMaterial(player, reason ~= "Left")
	lastPickup[player] = nil
	JobService.setTargets(player, JOB_ID, {})
end

-- Salir de la zona (aunque sea un momento): el material se pierde y se vuelve a los puntos de recogida.
function ConstructionJob.onLeftZone(player: Player)
	if carrying[player] then
		dropMaterial(player, true)
		JobService.setTargets(player, JOB_ID, pickups)
	end
end

-- Muestreo de posición mientras se carga: un salto horizontal mayor que lo que permite WalkSpeed en el
-- intervalo es un teletransporte (complementa el tiempo mínimo total del trayecto).
local function sampleCarriers()
	local now = os.clock()
	for player, carry in carrying do
		local root = JobService.rootPart(player)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid then
			continue
		end
		local delta = root.Position - carry.lastPos
		local horizontal = Vector3.new(delta.X, 0, delta.Z).Magnitude
		local allowed = humanoid.WalkSpeed * Rules.SpeedFactor * (now - carry.lastSampleAt) + Rules.TeleportSlack
		carry.lastPos = root.Position
		carry.lastSampleAt = now
		if horizontal > allowed then
			NotifyService.send(player, "Warning", Texts.Jobs.TooFast)
			dropMaterial(player, false)
			JobService.setTargets(player, JOB_ID, pickups)
		end
	end
end

-- Sin efecto en este trabajo (contrato de JobService.JobModule).
function ConstructionJob.onPlayerRemoving(_player: Player) end

function ConstructionJob.start()
	for _, part in CollectionService:GetTagged("MaterialPickup") do
		if part:IsA("BasePart") then
			table.insert(pickups, part)
			JobService.createPrompt(part, Texts.Jobs.Pickup, JobService.jobName(JOB_ID), 0).Triggered
				:Connect(function(player: Player)
					onPickup(player, part)
				end)
		end
	end
	for _, part in CollectionService:GetTagged("MaterialDropoff") do
		if part:IsA("BasePart") then
			table.insert(dropoffs, part)
			JobService.createPrompt(part, Texts.Jobs.Dropoff, JobService.jobName(JOB_ID), 0).Triggered
				:Connect(function(player: Player)
					onDropoff(player, part)
				end)
		end
	end
	task.spawn(function()
		while true do
			task.wait(JobsConfig.Common.ZoneCheckInterval)
			sampleCarriers()
		end
	end)
end

return ConstructionJob
