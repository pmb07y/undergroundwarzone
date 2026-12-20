--!strict
-- Fusión de buffs temporales, pura (sin APIs de Roblox) para testearla con lune. Regla: no se
-- acumulan. Un buff mayor sustituye al activo; uno igual alarga el final; uno menor no cambia nada
-- (así un "Flojo" no puede alargar un "Perfecto").

export type Buff = { multiplier: number, expiresAt: number }

local BuffLogic = {}

function BuffLogic.merge(current: Buff?, multiplier: number, seconds: number, now: number): Buff
	local fresh = { multiplier = multiplier, expiresAt = now + seconds }
	if not current or current.expiresAt <= now or multiplier > current.multiplier then
		return fresh
	end
	if multiplier == current.multiplier then
		return { multiplier = multiplier, expiresAt = math.max(current.expiresAt, fresh.expiresAt) }
	end
	return current
end

function BuffLogic.active(buff: Buff?, now: number): boolean
	return buff ~= nil and buff.expiresAt > now
end

return BuffLogic
