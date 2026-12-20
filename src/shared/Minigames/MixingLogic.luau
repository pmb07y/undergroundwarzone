--!strict
-- Lógica pura de la mezcla con EQ (Fase 7): objetivos secretos por banda, calidad, feedback agrupado
-- en niveles y recompensa. Sin APIs de Roblox (tests con lune). Los objetivos nunca salen del servidor.

export type MixingConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Minigames).Mixing)
export type Heat = "Cold" | "Warm" | "Hot"
export type Feedback = { quality: number, heat: { Heat } }
export type Reward = { fame: number, passiveBonus: boolean }

local MixingLogic = {
	Type = "Mixing",
	Bands = { "Sub", "Bass", "Mid", "HighMid", "Air" },
	Actions = {
		Move = "Move",
		Finish = "Finish",
	},
	Events = {
		Feedback = "Feedback",
		Result = "Result",
	},
}

-- Objetivos aleatorios (uno por banda) en [TargetMin, TargetMax]. `random` devuelve [0, 1).
function MixingLogic.targets(config: MixingConfig, random: () -> number): { number }
	local targets = {}
	for index = 1, #MixingLogic.Bands do
		targets[index] = config.TargetMin + (config.TargetMax - config.TargetMin) * random()
	end
	return targets
end

-- Posiciones del cliente validadas: exactamente una por banda, números finitos en [0, 1].
function MixingLogic.parsePositions(raw: unknown): { number }?
	if type(raw) ~= "table" then
		return nil
	end
	local list = raw :: { [unknown]: unknown }
	local positions = {}
	local count = 0
	for _ in list do
		count += 1
	end
	if count ~= #MixingLogic.Bands then
		return nil
	end
	for index = 1, #MixingLogic.Bands do
		local value = list[index]
		if type(value) ~= "number" or value ~= value or value < 0 or value > 1 then
			return nil
		end
		positions[index] = value
	end
	return positions
end

local function bandScore(distance: number, config: MixingConfig): number
	return math.clamp(1 - distance / config.ZeroScoreDistance, 0, 1)
end

-- Calidad exacta 0–100: media de la puntuación de cada banda.
function MixingLogic.rawQuality(positions: { number }, targets: { number }, config: MixingConfig): number
	local total = 0
	for index, target in targets do
		total += bandScore(math.abs(positions[index] - target), config)
	end
	return 100 * total / #targets
end

-- Calidad redondeada a múltiplos de QualityStep (lo único que ve el cliente).
function MixingLogic.quality(positions: { number }, targets: { number }, config: MixingConfig): number
	local raw = MixingLogic.rawQuality(positions, targets, config)
	return math.clamp(math.floor(raw / config.QualityStep + 0.5) * config.QualityStep, 0, 100)
end

function MixingLogic.heat(distance: number, config: MixingConfig): Heat
	if distance <= config.HotDistance then
		return "Hot"
	elseif distance <= config.WarmDistance then
		return "Warm"
	end
	return "Cold"
end

-- Feedback para el cliente: calidad redondeada y un nivel de cercanía por banda (sin distancias).
function MixingLogic.feedback(positions: { number }, targets: { number }, config: MixingConfig): Feedback
	local heat: { Heat } = {}
	for index, target in targets do
		heat[index] = MixingLogic.heat(math.abs(positions[index] - target), config)
	end
	return { quality = MixingLogic.quality(positions, targets, config), heat = heat }
end

-- Recompensa: fama = BaseFame × quality / 100 × buff de bebida; bonificación pasiva si llega al umbral.
function MixingLogic.reward(quality: number, config: MixingConfig, buffMultiplier: number): Reward
	return {
		fame = math.floor(config.BaseFame * quality / 100 * buffMultiplier),
		passiveBonus = quality >= config.PassiveBonusQuality,
	}
end

-- Tope por hora: quita de `history` (instantes de mezclas recompensadas) lo que salió de la ventana y
-- dice si cabe otra.
function MixingLogic.underHourlyCap(history: { number }, now: number, config: MixingConfig): boolean
	for index = #history, 1, -1 do
		if now - history[index] >= config.RewardWindowSeconds then
			table.remove(history, index)
		end
	end
	return #history < config.MaxRewardedPerHour
end

-- Segundos que faltan para poder mandar otro feedback (0 = ya). Como mucho MaxUpdatesPerSecond.
function MixingLogic.feedbackWait(lastAt: number?, now: number, config: MixingConfig): number
	if lastAt == nil then
		return 0
	end
	return math.max(0, 1 / config.MaxUpdatesPerSecond - (now - lastAt))
end

-- ¿Se han movido todas las bandas desde la posición inicial? (si no, no se puede terminar)
function MixingLogic.allMoved(positions: { number }, start: number): boolean
	for _, value in positions do
		if value == start then
			return false
		end
	end
	return true
end

return MixingLogic
