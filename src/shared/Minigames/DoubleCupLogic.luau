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

-- ¿Es creíble un t del cliente? Debe estar cerca del reloj del servidor al recibirlo.
function DoubleCupLogic.plausible(reported: number, serverElapsed: number, maxLag: number): boolean
	return reported >= 0 and math.abs(serverElapsed - reported) <= maxLag
end

-- Tiempo pulsado: el del cliente si difiere del medido en servidor como mucho `latency` (la
-- tolerancia de latencia del diseño); si no, el del servidor.
function DoubleCupLogic.heldTime(clientHeld: number?, serverHeld: number, latency: number): number
	if clientHeld and clientHeld >= 0 and math.abs(clientHeld - serverHeld) <= latency then
		return clientHeld
	end
	return serverHeld
end

function DoubleCupLogic.level(params: Params, held: number): number
	return math.max(0, held) * params.speed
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
