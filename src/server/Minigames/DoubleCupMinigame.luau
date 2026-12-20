--!strict
-- Servir la bebida (Double Cup) en una LeanStation: la pública de la plaza o la del propio estudio.
-- Se necesita una carga en el inventario; se gasta al empezar a servir (Press). El servidor fija zona
-- verde y velocidad por sesión y puntúa con el tiempo pulsado medido con SU reloj (la tolerancia de
-- latencia de 0,3 s solo evita derrames injustos); si se pasa del 100 %, se derrama. El resultado da un buff de fama de mezcla (BuffService).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ItemsConfig = require(Shared.Config.Items)
local MinigamesConfig = require(Shared.Config.Minigames)
local Texts = require(Shared.Config.Texts)
local DoubleCupLogic = require(Shared.Minigames.DoubleCupLogic)
local MinigameRemotes = require(Shared.Minigames.MinigameRemotes)
local CharacterUtil = require(script.Parent.Parent.Util.CharacterUtil)
local BuffService = require(script.Parent.Parent.Services.BuffService)
local DataService = require(script.Parent.Parent.Services.DataService)
local NotifyService = require(script.Parent.Parent.Services.NotifyService)
local PlotService = require(script.Parent.Parent.Services.PlotService)
local SessionManager = require(script.Parent.SessionManager)

local DoubleCupMinigame = {}

local TYPE = DoubleCupLogic.Type
local Cup = MinigamesConfig.DoubleCup
local LATENCY = MinigamesConfig.Session.LatencyTolerance

type State = {
	params: DoubleCupLogic.Params,
	-- Barra en la que se abrió (se valida de nuevo al empezar a servir).
	station: BasePart,
	pressAt: number?,
	grade: DoubleCupLogic.Grade?,
	level: number,
}

local states: { [string]: State } = {}
local stations: { BasePart } = {}
local random = Random.new()

-- Barra utilizable: la pública o la del estudio del jugador.
local function canUseStation(player: Player, station: BasePart): boolean
	if station:GetAttribute("Public") == true then
		return true
	end
	local plotIndex = station:GetAttribute("PlotIndex")
	return type(plotIndex) == "number" and plotIndex == PlotService.getPlotIndex(player)
end

local function charges(player: Player): number
	local data = DataService.get(player)
	return if data then data.inventory[Cup.ItemId] or 0 else 0
end

-- Gasta una carga (sin yield). Devuelve si había.
local function consumeCharge(player: Player): boolean
	local consumed = false
	DataService.update(player, function(data)
		local have = data.inventory[Cup.ItemId] or 0
		if have >= 1 then
			data.inventory[Cup.ItemId] = if have > 1 then have - 1 else nil
			consumed = true
		end
	end)
	return consumed
end

local function finish(player: Player, session: SessionManager.Session, state: State, grade: DoubleCupLogic.Grade)
	state.grade = grade
	local current = SessionManager.getSession(player)
	if current and current.id == session.id then
		SessionManager.endSession(player, "Completed")
	end
end

local function nearStation(player: Player, station: BasePart): boolean
	return CharacterUtil.distanceTo(player, station) <= Cup.MaxStationDistance
end

-- Barra más cercana que el jugador puede usar, o el motivo de rechazo.
local function pickStation(player: Player): (BasePart?, string?)
	local station = CharacterUtil.nearest(player, stations)
	if not station or not nearStation(player, station) then
		return nil, "TooFar"
	end
	if not canUseStation(player, station) then
		return nil, "NotYourStation"
	end
	return station, nil
end

local function onAction(player: Player, session: SessionManager.Session, action: string, _payload: unknown)
	local state = states[session.id]
	if not state or state.grade then
		return
	end
	local elapsed = SessionManager.elapsed(session)
	if action == DoubleCupLogic.Actions.Press and not state.pressAt then
		-- Sigue vivo y junto a la barra en la que abrió el minijuego.
		if not nearStation(player, state.station) then
			SessionManager.endSession(player, "Cancelled")
			return
		end
		if not consumeCharge(player) then
			NotifyService.send(player, "Warning", Texts.Minigames.Rejected.NoCharges)
			SessionManager.endSession(player, "Cancelled")
			return
		end
		state.pressAt = elapsed
		-- Si no suelta antes de llenar el vaso (más la latencia), se derrama.
		task.delay(DoubleCupLogic.spillTime(state.params) + LATENCY, function()
			if states[session.id] == state and not state.grade then
				state.level = 100
				finish(player, session, state, "Spill")
			end
		end)
	elseif action == DoubleCupLogic.Actions.Release and state.pressAt then
		local serverHeld = elapsed - (state.pressAt :: number)
		state.level = DoubleCupLogic.level(state.params, serverHeld, LATENCY)
		finish(player, session, state, DoubleCupLogic.grade(state.params, state.level, Cup))
	end
end

local function onEnd(player: Player, session: SessionManager.Session, _reason: SessionManager.EndReason)
	local state = states[session.id]
	states[session.id] = nil
	local grade = state and state.grade
	if not state or not grade then
		return
	end
	local reward = Cup.Results[grade]
	if reward then
		BuffService.apply(player, Cup.BuffId, reward.multiplier, reward.minutes * 60)
		NotifyService.send(
			player,
			"Success",
			string.format(Texts.DoubleCup.Results[grade], reward.multiplier, reward.minutes)
		)
	else
		NotifyService.send(player, "Warning", Texts.DoubleCup.Results.Spill)
	end
	SessionManager.send(player, TYPE, DoubleCupLogic.Events.Result, { grade = grade, level = state.level })
end

function DoubleCupMinigame.init()
	SessionManager.register(TYPE, {
		canStart = function(player: Player): (boolean, string?)
			if charges(player) < 1 then
				return false, "NoCharges"
			end
			local station, why = pickStation(player)
			return station ~= nil, why
		end,
		onStart = function(player: Player, session: SessionManager.Session): unknown
			local params = DoubleCupLogic.params(Cup, function()
				return random:NextNumber()
			end)
			-- canStart acaba de validar la barra; si ya no está, se cancela en el primer Press.
			local station = pickStation(player) or stations[1]
			local state: State = { params = params, station = station, level = 0 }
			states[session.id] = state
			-- Si no empieza a servir a tiempo, se cierra sin gastar carga.
			task.delay(Cup.StartTimeout, function()
				local current = SessionManager.getSession(player)
				if states[session.id] == state and not state.pressAt and current and current.id == session.id then
					SessionManager.endSession(player, "Timeout")
				end
			end)
			return params
		end,
		onAction = onAction,
		onEnd = onEnd,
	})
end

function DoubleCupMinigame.start()
	local displayName = ItemsConfig[Cup.ItemId].DisplayName
	for _, station in CollectionService:GetTagged("LeanStation") do
		if not station:IsA("BasePart") then
			continue
		end
		table.insert(stations, station)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = Texts.DoubleCup.Serve
		prompt.ObjectText = displayName
		prompt.MaxActivationDistance = Cup.MaxStationDistance
		prompt.RequiresLineOfSight = false
		prompt.Parent = station
		prompt.Triggered:Connect(function(player: Player)
			local _, reason = SessionManager.startSession(player, TYPE)
			if reason then
				SessionManager.send(player, TYPE, MinigameRemotes.Events.Rejected, { reason = reason })
			end
		end)
	end
end

return DoubleCupMinigame
