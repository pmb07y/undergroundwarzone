--!strict
-- Servir la bebida (Double Cup), lógica pura: parámetros aleatorios por sesión, nivel de llenado a
-- partir del tiempo pulsado (validado contra el reloj del servidor) y resultado.

export type CupConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Minigames).DoubleCup)
export type Grade = "Perfect" | "Good" | "Weak" | "Spill"
export type Params = { greenStart: number, greenEnd: number, speed: number }

local DoubleCupLogic = {}

DoubleCupLogic.Type = "DoubleCup"
DoubleCupLogic.Actions = { Press = "Press", Release = "Release" }
DoubleCupLogic.Events = { Result = "Result" }

local function between(random: () -> number, low: number, high: number): number
	return low + random() * (high - low)
end

function DoubleCupLogic.params(config: CupConfig, random: () -> number): Params
	local start = between(random, config.GreenStartMin, config.GreenStartMax)
	local width = between(random, config.GreenWidthMin, config.GreenWidthMax)
	return {
		greenStart = start,
		greenEnd = math.min(100, start + width),
		speed = between(random, config.SpeedMin, config.SpeedMax),
	}
end

-- Segundos de pulsación con los que se llega al 100 % (a partir de ahí se derrama).
function DoubleCupLogic.spillTime(params: Params): number
	return 100 / params.speed
end

-- Nivel de llenado (%) a partir del tiempo pulsado medido en el SERVIDOR (el cliente no puede elegir
-- su resultado). La tolerancia de latencia solo juega a favor de no derramar: si pasarse del 100 %
-- se explica por la latencia, cuenta como 100 %. Devuelve > 100 si se ha derramado.
function DoubleCupLogic.level(params: Params, serverHeld: number, latency: number): number
	local level = math.max(0, serverHeld) * params.speed
	if level > 100 and (serverHeld - latency) * params.speed <= 100 then
		return 100
	end
	return level
end

function DoubleCupLogic.grade(params: Params, level: number, config: CupConfig): Grade
	if level > 100 then
		return "Spill"
	end
	if level >= params.greenStart and level <= params.greenEnd then
		return "Perfect"
	end
	if level >= params.greenStart - config.GoodMargin and level <= params.greenEnd + config.GoodMargin then
		return "Good"
	end
	return "Weak"
end

return DoubleCupLogic
