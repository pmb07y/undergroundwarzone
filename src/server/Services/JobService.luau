--!strict
-- Trabajos: fichaje (ProximityPrompt en JobClockIn), un solo turno activo, fichaje de salida automático
-- al salir de la JobZone más de N s o al morir, validación común de tareas (turno, distancia, cooldown
-- global) y pago con tope por hora por trabajo. La mecánica de cada trabajo vive en src/server/Jobs.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local JobsConfig = require(Shared.Config.Jobs)
local StudioConfig = require(Shared.Config.Studio)
local Texts = require(Shared.Config.Texts)
local IncomeLedger = require(Shared.Economy.IncomeLedger)
local JobRemotes = require(Shared.Jobs.JobRemotes)
local Net = require(Shared.Net.Net)
local Signal = require(Shared.Util.Signal)
local IncomeCaps = require(script.Parent.Parent.Data.IncomeCaps)
local EconomyService = require(script.Parent.EconomyService)
local FameService = require(script.Parent.FameService)
local NotifyService = require(script.Parent.NotifyService)

export type Shift = { jobId: string, startedAt: number, outsideSince: number?, lastTaskAt: number }

-- Cada trabajo de src/server/Jobs. Boot los registra antes de init() (así no hay require circular).
export type JobModule = {
	init: () -> (),
	start: () -> (),
	onClockIn: (player: Player) -> (),
	onClockOut: (player: Player, reason: string) -> (),
}

local JobService = {}

JobService.clockedIn = Signal.new() :: Signal.Signal<Player, string>
JobService.clockedOut = Signal.new() :: Signal.Signal<Player, string, string>

local Common = JobsConfig.Common
local shifts: { [Player]: Shift } = {}
local modules: { [string]: JobModule } = {}
local zones: { [string]: BasePart } = {}
local caps = IncomeCaps.new()
local updateRemote: RemoteEvent? = nil

function JobService.register(jobId: string, module: JobModule)
	modules[jobId] = module
end

function JobService.send(player: Player, event: string, payload: unknown)
	local remote = updateRemote
	if remote and player.Parent ~= nil then
		remote:FireClient(player, event, payload)
	end
end

function JobService.getShift(player: Player): Shift?
	return shifts[player]
end

function JobService.isOnShift(player: Player, jobId: string): boolean
	local shift = shifts[player]
	return shift ~= nil and shift.jobId == jobId
end

function JobService.rootPart(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

function JobService.distanceTo(player: Player, target: BasePart): number
	local root = JobService.rootPart(player)
	return if root then (root.Position - target.Position).Magnitude else math.huge
end

function JobService.inZone(player: Player, jobId: string): boolean
	local zone = zones[jobId]
	local root = JobService.rootPart(player)
	if not zone or not root then
		return false
	end
	local localPos = zone.CFrame:PointToObjectSpace(root.Position)
	local half = zone.Size / 2
	return math.abs(localPos.X) <= half.X and math.abs(localPos.Y) <= half.Y and math.abs(localPos.Z) <= half.Z
end

-- Validación común de una tarea: turno de ese trabajo, distancia al objetivo y cooldown global.
function JobService.checkTask(player: Player, jobId: string, target: BasePart): boolean
	local shift = shifts[player]
	if not shift or shift.jobId ~= jobId then
		return false
	end
	if os.clock() - shift.lastTaskAt < Common.GlobalTaskCooldown then
		return false
	end
	return JobService.distanceTo(player, target) <= Common.MaxTaskDistance
end

function JobService.markTask(player: Player)
	local shift = shifts[player]
	if shift then
		shift.lastTaskAt = os.clock()
	end
end

-- Envía al cliente los objetivos actuales del jugador para resaltarlos.
function JobService.setTargets(player: Player, jobId: string, targets: { BasePart })
	JobService.send(player, JobRemotes.Events.Targets, { jobId = jobId, targets = targets })
end

-- Paga dinero (con el tope por hora del trabajo) y fama, y avisa al jugador. Devuelve el dinero pagado.
function JobService.pay(player: Player, jobId: string, money: number, fame: number): number
	local cap = JobsConfig.Balance[jobId].hourlyCap
	local ledger = caps.ledgerFor(player.UserId)
	local room = IncomeLedger.room(ledger, jobId, math.floor(money), cap, IncomeCaps.now())
	local reason = `Job:{jobId}`
	local paid = if room > 0 then EconomyService.addMoney(player, room, reason) else 0
	IncomeLedger.record(ledger, jobId, paid, IncomeCaps.now())
	local fameGranted = if fame > 0 then FameService.addFame(player, fame, reason) else 0
	local jobName = Texts.Jobs.Names[jobId] or jobId
	if paid > 0 or fameGranted > 0 then
		NotifyService.send(player, "Success", string.format(Texts.Jobs.Paid, paid, fameGranted, jobName))
	elseif money > 0 then
		NotifyService.send(player, "Warning", string.format(Texts.Jobs.CapReached, jobName))
	end
	return paid
end

function JobService.clockOut(player: Player, reason: string)
	local shift = shifts[player]
	if not shift then
		return
	end
	shifts[player] = nil
	player:SetAttribute("ActiveJob", nil)
	local module = modules[shift.jobId]
	if module then
		module.onClockOut(player, reason)
	end
	JobService.send(player, JobRemotes.Events.ClockedOut, { jobId = shift.jobId, reason = reason })
	if reason == "LeftZone" then
		NotifyService.send(player, "Warning", Texts.Jobs.LeftZone)
	elseif reason == "Manual" then
		NotifyService.send(
			player,
			"Info",
			string.format(Texts.Jobs.ClockedOut, Texts.Jobs.Names[shift.jobId] or shift.jobId)
		)
	end
	JobService.clockedOut.fire(player, shift.jobId, reason)
end

local function clockIn(player: Player, jobId: string)
	local current = shifts[player]
	if current then
		if current.jobId == jobId then
			JobService.clockOut(player, "Manual")
		else
			NotifyService.send(
				player,
				"Warning",
				string.format(Texts.Jobs.OtherJobActive, Texts.Jobs.Names[current.jobId] or current.jobId)
			)
		end
		return
	end
	if not JobService.inZone(player, jobId) then
		return
	end
	shifts[player] = { jobId = jobId, startedAt = os.clock(), outsideSince = nil, lastTaskAt = 0 }
	player:SetAttribute("ActiveJob", jobId)
	JobService.send(player, JobRemotes.Events.ClockedIn, { jobId = jobId })
	NotifyService.send(player, "Success", string.format(Texts.Jobs.ClockedIn, Texts.Jobs.Names[jobId] or jobId))
	local module = modules[jobId]
	if module then
		module.onClockIn(player)
	end
	JobService.clockedIn.fire(player, jobId)
end

-- ProximityPrompt de servidor. `holdDuration` 0 = pulsación simple.
function JobService.createPrompt(
	part: BasePart,
	actionText: string,
	objectText: string,
	holdDuration: number
): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.HoldDuration = holdDuration
	prompt.MaxActivationDistance = Common.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	return prompt
end

local function checkZones()
	local now = os.clock()
	for player, shift in shifts do
		if JobService.inZone(player, shift.jobId) then
			shift.outsideSince = nil
		elseif not shift.outsideSince then
			shift.outsideSince = now
		elseif now - shift.outsideSince > Common.ClockOutAfterOutsideSeconds then
			JobService.clockOut(player, "LeftZone")
		end
	end
end

function JobService.init()
	updateRemote = JobRemotes.update()
	JobRemotes.request()
	for _, module in modules do
		module.init()
	end
end

function JobService.start()
	for _, zone in CollectionService:GetTagged("JobZone") do
		local jobId = zone:GetAttribute("JobId")
		if zone:IsA("BasePart") and type(jobId) == "string" then
			zones[jobId] = zone
		end
	end
	for _, clock in CollectionService:GetTagged("JobClockIn") do
		local jobId = clock:GetAttribute("JobId")
		if clock:IsA("BasePart") and type(jobId) == "string" then
			local prompt = JobService.createPrompt(clock, Texts.Jobs.ClockIn, Texts.Jobs.Names[jobId] or jobId, 0)
			prompt.Triggered:Connect(function(player: Player)
				if JobService.distanceTo(player, clock) <= Common.MaxTaskDistance then
					clockIn(player, jobId)
				end
			end)
		end
	end
	for _, module in modules do
		module.start()
	end
	Net.onServerEvent(JobRemotes.request(), { bucket = "Default", argTypes = { "string" } }, function(player, args)
		if args[1] == JobRemotes.Actions.ClockOut then
			JobService.clockOut(player, "Manual")
		end
	end)
	local function watchCharacter(player: Player, character: Model)
		local humanoid = character:WaitForChild("Humanoid", StudioConfig.CharacterWaitSeconds)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Connect(function()
				JobService.clockOut(player, "Died")
			end)
		end
	end
	local function onPlayerAdded(player: Player)
		player.CharacterAdded:Connect(function(character: Model)
			watchCharacter(player, character)
		end)
		if player.Character then
			task.spawn(watchCharacter, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		JobService.clockOut(player, "Left")
	end)
	task.spawn(function()
		while true do
			task.wait(Common.ZoneCheckInterval)
			checkZones()
		end
	end)
end

return JobService
