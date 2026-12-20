--!strict
-- Decisión pura de cada tick del estudio: el mantenimiento se paga primero con los pasivos y después
-- con el saldo; si el saldo no llega, las GPUs se pausan (no se pierden) y solo se cobra lo fijo.

export type Breakdown = { net: number }
export type Mode = "Active" | "Paused"

local UpkeepTick = {}

-- Margen para errores de coma flotante al redondear (0,3 × 10 = 2,9999…).
local EPSILON = 1e-9

-- Acumula los decimales entre ticks para no perder fracciones: devuelve la parte entera y el resto.
function UpkeepTick.whole(amount: number, carry: number): (number, number)
	local value = amount + carry
	local whole = if value >= 0 then math.floor(value + EPSILON) else -math.floor(-value + EPSILON)
	return whole, value - whole
end

export type Decision = { mode: Mode, whole: number, carry: number }

-- `scale` = duración del tick en minutos; `carry` = decimales acumulados. Decide con la cantidad
-- entera que de verdad se cobraría, así el redondeo nunca pausa GPUs que el saldo sí cubría.
function UpkeepTick.decide(money: number, full: Breakdown, paused: Breakdown, scale: number, carry: number): Decision
	local whole, rest = UpkeepTick.whole(full.net * scale, carry)
	if whole >= 0 or money >= -whole then
		return { mode = "Active", whole = whole, carry = rest }
	end
	local pausedWhole, pausedRest = UpkeepTick.whole(paused.net * scale, carry)
	return { mode = "Paused", whole = pausedWhole, carry = pausedRest }
end

return UpkeepTick
