--!strict
-- Session locking sobre un registro de DataStore. Módulo puro: sus funciones son las transformaciones
-- que DataService pasa a UpdateAsync (no pueden hacer yield), y se testean con lune.
--
-- Registro guardado: { data = <datos del jugador>, lock = { jobId, sessionId, time } | nil }
-- Solo la sesión que tiene el lock puede escribir `data`. Así dos servidores nunca se pisan los datos
-- (p. ej. al cambiar de servidor rápido o si uno se cuelga sin guardar).

export type Owner = {
	jobId: string,
	-- Identificador único de esta carga del jugador en este servidor.
	sessionId: string,
}

export type Lock = {
	jobId: string,
	sessionId: string,
	-- Segundos (os.time) de la última renovación.
	time: number,
}

export type Record = {
	data: { [string]: unknown }?,
	lock: Lock?,
}

export type AcquireStatus = "Created" | "Acquired" | "Stolen" | "Locked" | "FutureVersion"
export type CommitStatus = "Saved" | "Released" | "LockLost"

local SessionLock = {}

local function readLock(raw: unknown): Lock?
	if type(raw) ~= "table" then
		return nil
	end
	local lock = raw :: { [string]: unknown }
	if type(lock.jobId) ~= "string" or type(lock.sessionId) ~= "string" or type(lock.time) ~= "number" then
		return nil
	end
	return { jobId = lock.jobId :: string, sessionId = lock.sessionId :: string, time = lock.time :: number }
end

-- Normaliza lo que haya en el DataStore. Un registro con otra forma se trata como vacío.
function SessionLock.read(stored: unknown): Record
	if type(stored) ~= "table" then
		return { data = nil, lock = nil }
	end
	local record = stored :: { [string]: unknown }
	local data = if type(record.data) == "table" then record.data :: { [string]: unknown } else nil
	return { data = data, lock = readLock(record.lock) }
end

local function newLock(owner: Owner, now: number): Lock
	return { jobId = owner.jobId, sessionId = owner.sessionId, time = now }
end

-- Intenta tomar el lock. Devuelve el registro a escribir, o nil para cancelar la escritura.
-- `maxVersion`: datos más nuevos que esto no se cargan (los escribió un servidor con código más nuevo).
function SessionLock.acquire(
	stored: unknown,
	owner: Owner,
	now: number,
	timeout: number,
	maxVersion: number
): (Record?, AcquireStatus)
	local record = SessionLock.read(stored)
	local data = record.data
	local lock = record.lock
	-- El lock se mira antes que los datos: un jugador nuevo aún sin datos guardados también está bloqueado
	-- mientras su primera sesión siga abierta en otro servidor.
	local stolen = false
	if lock and lock.jobId ~= owner.jobId then
		-- Otro servidor lo tiene. Solo se toma si lleva demasiado sin renovarse (servidor caído).
		-- Un reloj del otro servidor adelantado da una edad negativa: cuenta como lock vivo.
		if now - lock.time < timeout then
			return nil, "Locked"
		end
		stolen = true
	end
	if data ~= nil then
		local version = data.version
		if type(version) == "number" and version > maxVersion then
			return nil, "FutureVersion"
		end
	end
	-- Un lock de este mismo servidor es de una sesión anterior ya cerrada (DataService espera a que
	-- termine su guardado antes de cargar), así que se puede tomar.
	local status: AcquireStatus = if stolen then "Stolen" elseif data == nil then "Created" else "Acquired"
	return { data = data, lock = newLock(owner, now) }, status
end

-- Escribe `data` (o conserva la guardada si es nil) si esta sesión sigue teniendo el lock.
-- `release` suelta el lock (al salir el jugador o cerrar el servidor); si no, lo renueva.
function SessionLock.commit(
	stored: unknown,
	owner: Owner,
	now: number,
	data: { [string]: unknown }?,
	release: boolean
): (Record?, CommitStatus)
	local record = SessionLock.read(stored)
	local lock = record.lock
	if not lock or lock.sessionId ~= owner.sessionId then
		-- Otro servidor tomó el lock: escribir ahora machacaría datos más nuevos.
		return nil, "LockLost"
	end
	local newData = if data ~= nil then data else record.data
	if release then
		return { data = newData, lock = nil }, "Released"
	end
	return { data = newData, lock = newLock(owner, now) }, "Saved"
end

return SessionLock
