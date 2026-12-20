--!strict
-- Núcleo puro del framework de minijuegos: una sesión por jugador y cooldown por tipo.
-- Sin APIs de Roblox (reloj inyectado) para poder testearlo con lune.

export type Session = {
	id: string,
	ownerId: number,
	minigameType: string,
	startedAt: number,
}

export type Registry = {
	defaultCooldown: number,
	cooldownByType: { [string]: number },
	sessions: { [number]: Session },
	-- ownerId -> minigameType -> instante en que termina el cooldown.
	cooldownUntil: { [number]: { [string]: number } },
	nextId: number,
}

export type StartError = "Busy" | "Cooldown"

local SessionRegistry = {}

function SessionRegistry.new(defaultCooldown: number, cooldownByType: { [string]: number }): Registry
	return {
		defaultCooldown = defaultCooldown,
		cooldownByType = cooldownByType,
		sessions = {},
		cooldownUntil = {},
		nextId = 0,
	}
end

function SessionRegistry.get(registry: Registry, ownerId: number): Session?
	return registry.sessions[ownerId]
end

function SessionRegistry.cooldownRemaining(
	registry: Registry,
	ownerId: number,
	minigameType: string,
	now: number
): number
	local byType = registry.cooldownUntil[ownerId]
	local untilTime = if byType then byType[minigameType] else nil
	if not untilTime then
		return 0
	end
	return math.max(0, untilTime - now)
end

function SessionRegistry.canStart(
	registry: Registry,
	ownerId: number,
	minigameType: string,
	now: number
): (boolean, StartError?)
	if registry.sessions[ownerId] then
		return false, "Busy"
	end
	if SessionRegistry.cooldownRemaining(registry, ownerId, minigameType, now) > 0 then
		return false, "Cooldown"
	end
	return true, nil
end

-- Crea la sesión. Quien llama debe haber comprobado canStart (lanza error si no se cumple).
function SessionRegistry.start(registry: Registry, ownerId: number, minigameType: string, now: number): Session
	local ok, reason = SessionRegistry.canStart(registry, ownerId, minigameType, now)
	if not ok then
		error(`[SessionRegistry] no se puede iniciar {minigameType}: {reason}`)
	end
	registry.nextId += 1
	local session: Session = {
		id = `S{registry.nextId}`,
		ownerId = ownerId,
		minigameType = minigameType,
		startedAt = now,
	}
	registry.sessions[ownerId] = session
	return session
end

-- Cierra la sesión activa y aplica el cooldown de su tipo. Devuelve la sesión cerrada.
function SessionRegistry.finish(registry: Registry, ownerId: number, now: number): Session?
	local session = registry.sessions[ownerId]
	if not session then
		return nil
	end
	registry.sessions[ownerId] = nil
	local cooldown = registry.cooldownByType[session.minigameType] or registry.defaultCooldown
	local byType = registry.cooldownUntil[ownerId]
	if not byType then
		byType = {}
		registry.cooldownUntil[ownerId] = byType
	end
	byType[session.minigameType] = now + cooldown
	return session
end

-- Olvida todo lo del jugador (al salir del servidor).
function SessionRegistry.forget(registry: Registry, ownerId: number)
	registry.sessions[ownerId] = nil
	registry.cooldownUntil[ownerId] = nil
end

-- Dueños de sesiones que superan la duración máxima, ordenados para que el cierre sea determinista.
function SessionRegistry.expired(registry: Registry, now: number, maxDuration: number): { number }
	local owners = {}
	for ownerId, session in registry.sessions do
		if now - session.startedAt > maxDuration then
			table.insert(owners, ownerId)
		end
	end
	table.sort(owners)
	return owners
end

-- Comprueba un tiempo reportado contra la ventana esperada, con tolerancia de latencia.
function SessionRegistry.withinWindow(
	reported: number,
	windowStart: number,
	windowEnd: number,
	tolerance: number
): boolean
	return reported >= windowStart - tolerance and reported <= windowEnd + tolerance
end

return SessionRegistry
