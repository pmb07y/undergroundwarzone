--!strict
-- Mezcla con EQ en la MixingDesk del propio estudio (Fase 7). El servidor crea los objetivos secretos de
-- 5 bandas y nunca los envía; el cliente manda posiciones (≤ 5/s) y recibe solo calidad redondeada y
-- un nivel de cercanía por banda. "Terminar" exige un tiempo mínimo; pasado el máximo se cierra sin
-- recompensa. Fama = base × calidad × buff de bebida, con cooldown y tope de mezclas por hora.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MinigamesConfig = require(Shared.Config.Minigames)
local Texts = require(Shared.Config.Texts)
local MinigameRemotes = require(Shared.Minigames.MinigameRemotes)
local MixingLogic = require(Shared.Minigames.MixingLogic)
local CharacterUtil = require(script.Parent.Parent.Util.CharacterUtil)
local BuffService = require(script.Parent.Parent.Services.BuffService)
local FameService = require(script.Parent.Parent.Services.FameService)
local NotifyService = require(script.Parent.Parent.Services.NotifyService)
local PassiveIncomeService = require(script.Parent.Parent.Services.PassiveIncomeService)
local PlotService = require(script.Parent.Parent.Services.PlotService)
local SessionManager = require(script.Parent.SessionManager)

local MixingMinigame = {}

local TYPE = MixingLogic.Type
local Mix = MinigamesConfig.Mixing
local BUFF_ID = MinigamesConfig.DoubleCup.BuffId

type State = {
	desk: BasePart,
	targets: { number },
	positions: { number },
	lastFeedbackAt: number?,
	-- Hay un feedback diferido programado (llegaron posiciones antes de tiempo).
	feedbackPending: boolean,
	finished: boolean,
}

local states: { [string]: State } = {}
-- Por UserId (sobrevive a salir y volver a entrar): fin de la última mezcla terminada (cooldown) e
-- instantes de mezclas recompensadas en la última hora (se podan al consultarlos).
local lastFinishedAt: { [number]: number } = {}
local rewardHistory: { [number]: { number } } = {}
local random = Random.new()
-- Mesa del prompt que se acaba de pulsar (para distinguir "es de otro estudio" de "estás lejos").
local promptDesk: { [Player]: BasePart } = {}

-- Olvida cooldowns y tandas que ya no cuentan (las tablas son por UserId y no se vacían al salir).
local function prune(now: number)
	for userId, at in lastFinishedAt do
		if now - at >= Mix.Cooldown then
			lastFinishedAt[userId] = nil
		end
	end
	for userId, history in rewardHistory do
		-- underHourlyCap quita de la lista lo que salió de la ventana.
		MixingLogic.underHourlyCap(history, now, Mix)
		if #history == 0 then
			rewardHistory[userId] = nil
		end
	end
end

-- Mesa del estudio del jugador, si la tiene cerca.
local function ownDesk(player: Player): (BasePart?, string?)
	local plotIndex = PlotService.getPlotIndex(player)
	if not plotIndex then
		return nil, "NoPlot"
	end
	local pressed = promptDesk[player]
	if pressed and pressed:GetAttribute("PlotIndex") ~= plotIndex then
		return nil, "NotYourDesk"
	end
	for _, desk in CollectionService:GetTagged("MixingDesk") do
		if desk:IsA("BasePart") and desk:GetAttribute("PlotIndex") == plotIndex then
			if CharacterUtil.distanceTo(player, desk) > Mix.MaxDeskDistance then
				return nil, "TooFar"
			end
			return desk, nil
		end
	end
	return nil, "NotAllowed"
end

local function finish(player: Player, session: SessionManager.Session, state: State)
	state.finished = true
	local current = SessionManager.getSession(player)
	if current and current.id == session.id then
		SessionManager.endSession(player, "Completed")
	end
end

local function sendFeedback(player: Player, state: State)
	state.lastFeedbackAt = os.clock()
	SessionManager.send(
		player,
		TYPE,
		MixingLogic.Events.Feedback,
		MixingLogic.feedback(state.positions, state.targets, Mix)
	)
end

local function onAction(player: Player, session: SessionManager.Session, action: string, payload: unknown)
	local state = states[session.id]
	if not state or state.finished then
		return
	end
	-- Hay que seguir junto a la mesa.
	if CharacterUtil.distanceTo(player, state.desk) > Mix.MaxDeskDistance then
		SessionManager.endSession(player, "Cancelled")
		return
	end
	if action == MixingLogic.Actions.Move then
		local positions = MixingLogic.parsePositions(payload)
		if not positions then
			return
		end
		-- Se guarda siempre la última posición válida (la calidad final usa estas); solo el feedback
		-- va limitado. Si llega antes de tiempo, se manda uno diferido con lo último recibido.
		state.positions = positions
		if state.feedbackPending then
			return
		end
		local wait = MixingLogic.feedbackWait(state.lastFeedbackAt, os.clock(), Mix)
		if wait <= 0 then
			sendFeedback(player, state)
		else
			state.feedbackPending = true
			task.delay(wait, function()
				state.feedbackPending = false
				if states[session.id] == state and not state.finished then
					sendFeedback(player, state)
				end
			end)
		end
	elseif action == MixingLogic.Actions.Finish then
		local elapsed = SessionManager.elapsed(session)
		if elapsed < Mix.MinSeconds then
			NotifyService.send(player, "Info", string.format(Texts.Mixing.TooSoon, math.ceil(Mix.MinSeconds - elapsed)))
			return
		end
		-- Sin tocar todas las bandas no se puede terminar (evita cobrar sin mezclar).
		if not MixingLogic.allMoved(state.positions, Mix.StartPosition) then
			NotifyService.send(player, "Info", Texts.Mixing.MoveAll)
			return
		end
		finish(player, session, state)
	end
end

local function grant(player: Player, quality: number)
	local now = os.clock()
	local history = rewardHistory[player.UserId] or {}
	rewardHistory[player.UserId] = history
	if not MixingLogic.underHourlyCap(history, now, Mix) then
		NotifyService.send(player, "Warning", Texts.Mixing.CapReached)
		return 0
	end
	table.insert(history, now)
	local buff = BuffService.multiplier(player, BUFF_ID)
	local reward = MixingLogic.reward(quality, Mix, buff)
	local granted = FameService.addFame(player, reward.fame, "Minigame:Mixing")
	local text = if buff > 1
		then string.format(Texts.Mixing.ResultBuffed, quality, granted, buff)
		else string.format(Texts.Mixing.Result, quality, granted)
	NotifyService.send(player, "Success", text)
	if reward.passiveBonus then
		PassiveIncomeService.setBonus(player, Mix.PassiveBonus, Mix.PassiveBonusMinutes * 60)
		NotifyService.send(
			player,
			"Success",
			string.format(Texts.Mixing.PassiveBonus, math.round(Mix.PassiveBonus * 100), Mix.PassiveBonusMinutes)
		)
	end
	return granted
end

local function onEnd(player: Player, session: SessionManager.Session, reason: SessionManager.EndReason)
	local state = states[session.id]
	states[session.id] = nil
	if not state then
		return
	end
	if reason == "Timeout" then
		NotifyService.send(player, "Warning", Texts.Mixing.TimedOut)
	end
	if not state.finished or player.Parent == nil then
		return
	end
	lastFinishedAt[player.UserId] = os.clock()
	-- La calidad final la calcula el servidor con las últimas posiciones recibidas.
	local quality = MixingLogic.quality(state.positions, state.targets, Mix)
	local fame = grant(player, quality)
	SessionManager.send(player, TYPE, MixingLogic.Events.Result, { quality = quality, fame = fame })
end

function MixingMinigame.init()
	SessionManager.register(TYPE, {
		canStart = function(player: Player): (boolean, string?)
			local now = os.clock()
			prune(now)
			local last = lastFinishedAt[player.UserId]
			if last and now - last < Mix.Cooldown then
				return false, "MixCooldown"
			end
			local desk, why = ownDesk(player)
			return desk ~= nil, why
		end,
		onStart = function(player: Player, session: SessionManager.Session): unknown
			local desk = ownDesk(player) :: BasePart
			local positions = {}
			for index = 1, #MixingLogic.Bands do
				positions[index] = Mix.StartPosition
			end
			local state: State = {
				desk = desk,
				targets = MixingLogic.targets(Mix, function()
					return random:NextNumber()
				end),
				positions = positions,
				feedbackPending = false,
				finished = false,
			}
			states[session.id] = state
			task.delay(Mix.MaxSeconds, function()
				local current = SessionManager.getSession(player)
				if states[session.id] == state and current and current.id == session.id then
					SessionManager.endSession(player, "Timeout")
				end
			end)
			-- Solo datos públicos: nunca los objetivos.
			return {
				bands = #MixingLogic.Bands,
				start = Mix.StartPosition,
				minSeconds = Mix.MinSeconds,
				maxSeconds = Mix.MaxSeconds,
				updatesPerSecond = Mix.MaxUpdatesPerSecond,
			}
		end,
		onAction = onAction,
		onEnd = onEnd,
	})
end

function MixingMinigame.start()
	for _, desk in CollectionService:GetTagged("MixingDesk") do
		if not desk:IsA("BasePart") then
			continue
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = Texts.Mixing.Prompt
		prompt.ObjectText = Texts.Mixing.Object
		prompt.MaxActivationDistance = Mix.MaxDeskDistance
		prompt.RequiresLineOfSight = false
		prompt.Parent = desk
		prompt.Triggered:Connect(function(player: Player)
			promptDesk[player] = desk
			local _, reason = SessionManager.startSession(player, TYPE)
			promptDesk[player] = nil
			if reason then
				SessionManager.send(player, TYPE, MinigameRemotes.Events.Rejected, { reason = reason })
			end
		end)
	end
end

return MixingMinigame
