--!strict
-- Decisión pura de cada tick del estudio: el mantenimiento se paga primero con los pasivos y después
-- con el saldo; si el saldo no llega, las GPUs se pausan (no se pierden) y solo se cobra lo fijo.

export type Breakdown = { net: number }
export type Mode = "Active" | "Paused"

local UpkeepTick = {}

-- `scale` = duración del tick en minutos. Devuelve el modo y el cambio de saldo (con signo).
function UpkeepTick.decide(money: number, full: Breakdown, paused: Breakdown, scale: number): (Mode, number)
	local net = full.net * scale
	if net >= 0 or money >= -net then
		return "Active", net
	end
	return "Paused", paused.net * scale
end

-- Acumula los decimales entre ticks para no perder fracciones: devuelve la parte entera y el resto.
function UpkeepTick.whole(amount: number, carry: number): (number, number)
	local value = amount + carry
	-- Margen para errores de coma flotante (0,3 × 10 = 2,9999…).
	local epsilon = 1e-9
	local whole = if value >= 0 then math.floor(value + epsilon) else -math.floor(-value + epsilon)
	return whole, value - whole
end

return UpkeepTick
