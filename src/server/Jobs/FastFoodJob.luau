--!strict
-- FastFood: minijuego "Papas a la bolsa" sobre el framework de minijuegos (tipo "Fries").
-- El servidor genera la secuencia, mide el tiempo, valida cada atrapada { index, t } y paga
-- base × precisión al terminar el turno. El cooldown entre turnos lo aplica SessionManager.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local JobsConfig = require(Shared.Config.Jobs)
local MinigamesConfig = require(Shared.Config.Minigames)
local Texts = require(Shared.Config.Texts)
local FriesLogic = require(Shared.Jobs.FriesLogic)
local MinigameRemotes = require(Shared.Minigames.MinigameRemotes)
local Validate = require(Shared.Util.Validate)
local SessionManager = require(script.Parent.Parent.Minigames.SessionManager)
local JobService = require(script.Parent.Parent.Services.JobService)
local NotifyService = require(script.Parent.Parent.Services.NotifyService)

local FastFoodJob = {}

local JOB_ID = "FastFood"
local MINIGAME = FriesLogic.Type
local Fries = JobsConfig.FastFood
local Balance = JobsConfig.Balance.FastFood

type State = { fries: { FriesLogic.Fry }, caught: { [number]: boolean } }

local states: { [string]: State } = {}
local random = Random.new()
-- Todas las FriesStation (normalmente una; admite más si se añaden a mano).
local stations: { BasePart } = {}

local function onAction(_player: Player, session: SessionManager.Session, action: string, payload: unknown)
	local state = states[session.id]
	if not state or action ~= FriesLogic.Actions.Catch or type(payload) ~= "table" then
		return
	end
	local raw = payload :: { [string]: unknown }
	local index, reported = raw.index, raw.t
	if not Validate.isFiniteNumber(index) or not Validate.isFiniteNumber(reported) then
		return
	end
	local fryIndex = index :: number
	local fry = state.fries[fryIndex]
	-- Índice entero, existente y no reportado antes.
	if not fry or fryIndex % 1 ~= 0 or state.caught[fryIndex] then
		return
	end
	local elapsed = SessionManager.elapsed(session)
	if FriesLogic.validCatch(fry, reported :: number, elapsed, Fries, MinigamesConfig.Session.LatencyTolerance) then
		state.caught[fryIndex] = true
	end
end

local function onEnd(player: Player, session: SessionManager.Session, reason: SessionManager.EndReason)
	local state = states[session.id]
	states[session.id] = nil
	if not state or reason ~= "Completed" then
		return
	end
	local score = FriesLogic.score(state.fries, state.caught)
	local money = FriesLogic.pay(Balance.payPerTask, score.accuracy, Fries.MinAccuracy)
	local percent = math.floor(score.accuracy * 100)
	-- `paid` es lo cobrado de verdad (tras el tope por hora), que es lo que muestra la UI.
	local paid = 0
	if money > 0 then
		paid = JobService.pay(player, JOB_ID, money, math.floor(Balance.famePerTask * score.accuracy))
		JobService.markTask(player)
	else
		NotifyService.send(player, "Warning", string.format(Texts.Jobs.FriesResult, percent, Texts.Jobs.FriesLow))
	end
	SessionManager.send(player, MINIGAME, FriesLogic.Events.Result, { accuracy = score.accuracy, paid = paid })
end

function FastFoodJob.init()
	SessionManager.register(MINIGAME, {
		canStart = function(player: Player): (boolean, string?)
			if not JobService.isOnShift(player, JOB_ID) then
				return false, "NoShift"
			end
			local station = JobService.nearest(player, stations)
			if not station or JobService.distanceTo(player, station) > JobsConfig.Common.MaxTaskDistance then
				return false, "TooFar"
			end
			-- Validación común (turno, distancia y cooldown global entre tareas).
			if not JobService.checkTask(player, JOB_ID, station) then
				return false, "Cooldown"
			end
			return true, nil
		end,
		onStart = function(player: Player, session: SessionManager.Session): unknown
			local fries = FriesLogic.generate(Fries, function()
				return random:NextNumber()
			end)
			states[session.id] = { fries = fries, caught = {} }
			local duration = FriesLogic.duration(fries, Fries)
			-- El turno termina solo cuando cae la última papa (tiempo medido en servidor).
			task.delay(duration, function()
				local current = SessionManager.getSession(player)
				if current and current.id == session.id then
					SessionManager.endSession(player, "Completed")
				end
			end)
			return {
				fries = fries,
				lanes = Fries.Lanes,
				fallTime = Fries.FallTime,
				catchWindow = Fries.CatchWindow,
				duration = duration,
			}
		end,
		onAction = onAction,
		onEnd = onEnd,
	})
end

function FastFoodJob.onClockIn(player: Player)
	JobService.setTargets(player, JOB_ID, stations)
end

function FastFoodJob.onClockOut(player: Player, _reason: string)
	local session = SessionManager.getSession(player)
	if session and session.minigameType == MINIGAME then
		SessionManager.endSession(player, "Cancelled")
	end
	JobService.setTargets(player, JOB_ID, {})
end

-- Sin efecto en este trabajo (contrato de JobService.JobModule).
function FastFoodJob.onLeftZone(_player: Player) end

-- Sin efecto en este trabajo (contrato de JobService.JobModule).
function FastFoodJob.onPlayerRemoving(_player: Player) end

function FastFoodJob.start()
	for _, part in CollectionService:GetTagged("FriesStation") do
		if part:IsA("BasePart") then
			table.insert(stations, part)
			local prompt = JobService.createPrompt(part, Texts.Jobs.FriesStart, JobService.jobName(JOB_ID), 0)
			prompt.Triggered:Connect(function(player: Player)
				local _, reason = SessionManager.startSession(player, MINIGAME)
				if reason then
					SessionManager.send(player, MINIGAME, MinigameRemotes.Events.Rejected, { reason = reason })
				end
			end)
		end
	end
end

return FastFoodJob
