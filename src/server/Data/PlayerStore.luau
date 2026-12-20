--!strict
-- Lectura/escritura de un jugador en el DataStore aplicando el session locking (SessionLock).
-- DataService decide cuándo; este módulo solo sabe cómo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DataConfig = require(Shared.Config.Data)
local PlayerDataSchema = require(Shared.Data.PlayerDataSchema)
local DataStoreAdapter = require(script.Parent.DataStoreAdapter)
local SessionLock = require(script.Parent.SessionLock)

export type LoadResult = "Acquired" | "Locked" | "LoadFailed" | "FutureVersion" | "Left"

local PlayerStore = {}

local store: DataStoreAdapter.Store? = nil

local function keyFor(userId: number): string
	return `{DataConfig.KeyPrefix}{userId}`
end

local function now(): number
	-- Reloj de pared: el lock se compara entre servidores distintos.
	return os.time()
end

-- Abre el DataStore. Devuelve el tipo de store o nil si no se pudo (nadie podrá cargar). Puede hacer yield.
function PlayerStore.open(): string?
	local ok, result = pcall(DataStoreAdapter.open)
	if not ok then
		warn(`[PlayerStore] {result}`)
		return nil
	end
	store = result
	return result.kind
end

-- Toma el lock, reintentando mientras otro servidor lo tenga, y devuelve los datos guardados en bruto
-- (nil = jugador nuevo). `isPresent` corta los reintentos si el jugador ya se fue. Puede hacer yield.
function PlayerStore.acquire(
	userId: number,
	owner: SessionLock.Owner,
	isPresent: () -> boolean
): ({ [string]: unknown }?, LoadResult)
	local current = store
	if not current then
		return nil, "LoadFailed"
	end
	for attempt = 1, DataConfig.LockRetries do
		local status: SessionLock.AcquireStatus? = nil
		local rawData: { [string]: unknown }? = nil
		local ok = current.update(keyFor(userId), userId, function(stored: unknown): unknown?
			local record, result =
				SessionLock.acquire(stored, owner, now(), DataConfig.LockTimeout, PlayerDataSchema.CURRENT_VERSION)
			status = result
			rawData = if record then record.data else nil
			return record
		end)
		if not ok then
			return nil, "LoadFailed"
		elseif status == "FutureVersion" then
			return nil, "FutureVersion"
		elseif status ~= "Locked" then
			if status == "Stolen" then
				warn(`[PlayerStore] lock caducado de {userId} tomado (otro servidor no lo soltó)`)
			end
			return rawData, "Acquired"
		end
		if not isPresent() then
			return nil, "Left"
		end
		if attempt < DataConfig.LockRetries then
			task.wait(DataConfig.LockRetryDelay)
		end
	end
	return nil, "Locked"
end

-- Escribe si esta sesión tiene el lock. `data` nil conserva lo guardado; `release` suelta el lock.
-- Devuelve nil si el DataStore falló tras los reintentos. Puede hacer yield.
function PlayerStore.commit(
	userId: number,
	owner: SessionLock.Owner,
	data: { [string]: unknown }?,
	release: boolean
): SessionLock.CommitStatus?
	local current = store
	if not current then
		return nil
	end
	local status: SessionLock.CommitStatus? = nil
	local ok, err = current.update(keyFor(userId), userId, function(stored: unknown): unknown?
		local record, result = SessionLock.commit(stored, owner, now(), data, release)
		status = result
		return record
	end)
	if not ok then
		warn(`[PlayerStore] no se pudo guardar {userId}: {err}`)
		return nil
	end
	return status
end

return PlayerStore
