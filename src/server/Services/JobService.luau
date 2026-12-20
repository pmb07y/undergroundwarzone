--!strict
-- Trabajos: fichaje (ProximityPrompt en JobClockIn), un solo turno activo, fichaje de salida automático
-- al salir de la JobZone más de N s o al morir, validación común de tareas (turno, distancia, cooldown
-- global) y pago con tope por hora por trabajo. La mecánica de cada trabajo vive en src/server/Jobs.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local JobsConfig = require(Shared.Config.Jobs)
local PlayerAttributes = require(Shared.Config.PlayerAttributes)
local StudioConfig = require(Shared.Config.Studio)
local Texts = require(Shared.Config.Texts)
local IncomeLedger = require(Shared.Economy.IncomeLedger)
local JobRemotes = require(Shared.Jobs.JobRemotes)
local Net = require(Shared.Net.Net)
local Signal = require(Shared.Util.Signal)
local IncomeCaps = require(script.Parent.Parent.Data.IncomeCaps)
local CharacterUtil = require(script.Parent.Parent.Util.CharacterUtil)
local JobPrompt = require(script.Parent.Parent.Jobs.JobPrompt)
local EconomyService = require(script.Parent.EconomyService)
local FameService = require(script.Parent.FameService)
local NotifyService = require(script.Parent.NotifyService)

export type Shift = { jobId: string, outsideSince: number?, lastTaskAt: number }

-- Cada trabajo de src/server/Jobs. Boot los registra antes de init() (así no hay require circular).
export type JobModule = {
	init: () -> (),
	start: () -> (),
	onClockIn: (player: Player) -> (),
	onClockOut: (player: Player, reason: string) -> (),
	-- Al salir de la JobZone (antes del fichaje automático de salida).
	onLeftZone: (player: Player) -> (),
	-- Al irse el jugador del juego, para limpiar su estado aunque no estuviera de turno.
	onPlayerRemoving: (player: Player) -> (),
}

local JobService = {}

JobService.clockedIn = Signal.new() :: Signal.Signal<Player, string>
JobService.clockedOut = Signal.new() :: Signal.Signal<Player, string, string>

local Common = JobsConfig.Common
local shifts: { [Player]: Shift } = {}
local modules: { [string]: JobModule } = {}
local zones: { [string]: { BasePart } } = {}
local caps = IncomeCaps.new()
local updateRemote: RemoteEvent? = nil

-- Nombre visible de un trabajo (nunca el ID interno).
function JobService.jobName(jobId: string): string
	return Texts.Jobs.Names[jobId] or Texts.Jobs.UnknownJob
end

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

-- Helpers de personaje y volúmenes (en Util/CharacterUtil), expuestos aquí para los módulos de trabajo.
JobService.rootPart = CharacterUtil.rootPart
JobService.distanceTo = CharacterUtil.distanceTo
JobService.insidePart = CharacterUtil.insidePart
JobService.nearest = CharacterUtil.nearest

-- Dentro de cualquiera de las JobZone del trabajo (puede haber varias si se añaden a mano).
function JobService.inZone(player: Player, jobId: string): boolean
	local root = CharacterUtil.rootPart(player)
	if not root then
		return false
	end
	for _, zone in zones[jobId] or {} do
		if CharacterUtil.insidePart(zone, root.Position) then
			return true
		end
	end
	return false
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

-- Progreso para el panel de trabajo (Fase 8): dinero ganado en la última hora en este trabajo y su tope.
local function sendProgress(player: Player, jobId: string, paid: number)
	local earned = IncomeLedger.total(caps.ledgerFor(player.UserId), jobId, IncomeCaps.now())
	JobService.send(
		player,
		JobRemotes.Events.Progress,
		{ jobId = jobId, earned = earned, cap = JobsConfig.Balance[jobId].hourlyCap, paid = paid }
	)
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
	local jobName = JobService.jobName(jobId)
	if paid > 0 or fameGranted > 0 then
		NotifyService.send(player, "Success", string.format(Texts.Jobs.Paid, paid, fameGranted, jobName))
	end
	-- Tocaba cobrar dinero pero el tope lo dejó a 0: se avisa aunque haya habido fama.
	if money >= 1 and paid == 0 then
		NotifyService.send(player, "Warning", string.format(Texts.Jobs.CapReached, jobName))
	end
	sendProgress(player, jobId, paid)
	return paid
end

function JobService.clockOut(player: Player, reason: string)
	local shift = shifts[player]
	if not shift then
		return
	end
	shifts[player] = nil
	player:SetAttribute(PlayerAttributes.ActiveJob, nil)
	local module = modules[shift.jobId]
	if module then
		module.onClockOut(player, reason)
	end
	JobService.send(player, JobRemotes.Events.ClockedOut, { jobId = shift.jobId, reason = reason })
	if reason == "LeftZone" then
		NotifyService.send(player, "Warning", Texts.Jobs.LeftZone)
	elseif reason == "Manual" then
		NotifyService.send(player, "Info", string.format(Texts.Jobs.ClockedOut, JobService.jobName(shift.jobId)))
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
				string.format(Texts.Jobs.OtherJobActive, JobService.jobName(current.jobId))
			)
		end
		return
	end
	if not JobService.inZone(player, jobId) then
		return
	end
	shifts[player] = { jobId = jobId, outsideSince = nil, lastTaskAt = 0 }
	player:SetAttribute(PlayerAttributes.ActiveJob, jobId)
	JobService.send(player, JobRemotes.Events.ClockedIn, { jobId = jobId })
	sendProgress(player, jobId, 0)
	NotifyService.send(player, "Success", string.format(Texts.Jobs.ClockedIn, JobService.jobName(jobId)))
	local module = modules[jobId]
	if module then
		module.onClockIn(player)
	end
	JobService.clockedIn.fire(player, jobId)
end

-- ProximityPrompt de servidor. `holdDuration` 0 = pulsación simple. `lineOfSight` evita usarlo a
-- través de muros (manchas dentro de casas, parches).
-- Prompt estándar de las tareas (ver Jobs/JobPrompt).
JobService.createPrompt = JobPrompt.create

local function checkZones()
	local now = os.clock()
	for player, shift in shifts do
		if JobService.inZone(player, shift.jobId) then
			shift.outsideSince = nil
		elseif not shift.outsideSince then
			shift.outsideSince = now
			local module = modules[shift.jobId]
			if module then
				module.onLeftZone(player)
			end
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
			zones[jobId] = zones[jobId] or {}
			table.insert(zones[jobId], zone)
		end
	end
	for _, clock in CollectionService:GetTagged("JobClockIn") do
		local jobId = clock:GetAttribute("JobId")
		if clock:IsA("BasePart") and type(jobId) == "string" then
			local prompt = JobService.createPrompt(clock, Texts.Jobs.ClockIn, JobService.jobName(jobId), 0)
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
		for _, module in modules do
			module.onPlayerRemoving(player)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Common.ZoneCheckInterval)
			checkZones()
		end
	end)
end

return JobService
