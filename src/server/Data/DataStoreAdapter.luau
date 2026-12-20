--!strict
-- Acceso al DataStore con reintentos. Todo pasa por UpdateAsync (lectura + escritura atómica por clave),
-- que es lo que necesita el session locking. En Studio sin acceso a API se usa un store en memoria.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataConfig = require(ReplicatedStorage.Shared.Config.Data)

-- Recibe lo guardado (o nil) y devuelve lo que se escribe; nil cancela la escritura.
export type Transform = (stored: unknown) -> unknown?

export type Store = {
	kind: string,
	update: (key: string, userId: number, transform: Transform) -> (boolean, string?),
}

local DataStoreAdapter = {}

local PROBE_KEY = "__probe"
-- Espera máxima (s) a que haya presupuesto de peticiones antes de intentarlo igualmente.
local BUDGET_WAIT = 5

local function waitForBudget()
	local deadline = os.clock() + BUDGET_WAIT
	while
		DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync) <= 0
		and os.clock() < deadline
	do
		task.wait(0.5)
	end
end

local function realStore(dataStore: DataStore): Store
	local function update(key: string, userId: number, transform: Transform): (boolean, string?)
		local lastError = ""
		for attempt = 1, DataConfig.RequestRetries do
			waitForBudget()
			local ok, err = pcall(function()
				dataStore:UpdateAsync(key, function(stored: any)
					local newValue = transform(stored)
					if newValue == nil then
						return nil
					end
					-- La lista de UserIds asocia la clave al jugador (peticiones de borrado de datos).
					return newValue, { userId }
				end)
			end)
			if ok then
				return true, nil
			end
			lastError = tostring(err)
			warn(`[DataStore] fallo {attempt}/{DataConfig.RequestRetries} en {key}: {lastError}`)
			if attempt < DataConfig.RequestRetries then
				task.wait(DataConfig.RequestRetryDelay * attempt)
			end
		end
		return false, lastError
	end
	return { kind = "DataStore", update = update }
end

local function memoryStore(): Store
	local values: { [string]: string } = {}
	local function update(key: string, _userId: number, transform: Transform): (boolean, string?)
		-- Pasa por JSON igual que el DataStore real: detecta datos que no se pueden guardar.
		local stored = values[key]
		local ok, err = pcall(function()
			local newValue = transform(if stored then HttpService:JSONDecode(stored) else nil)
			if newValue ~= nil then
				values[key] = HttpService:JSONEncode(newValue)
			end
		end)
		return ok, if ok then nil else tostring(err)
	end
	return { kind = "Memory", update = update }
end

-- Abre el store de datos de jugador. Puede hacer yield (comprueba el acceso en Studio).
function DataStoreAdapter.open(): Store
	local ok, result = pcall(function()
		local dataStore = DataStoreService:GetDataStore(DataConfig.StoreName)
		if RunService:IsStudio() then
			-- Sin "Enable Studio Access to API Services" o con un place sin publicar, esto falla.
			dataStore:GetAsync(PROBE_KEY)
		end
		return dataStore
	end)
	if ok then
		return realStore(result)
	end
	if RunService:IsStudio() and DataConfig.UseMemoryStoreInStudio then
		warn(`[DataStore] sin acceso a DataStore en Studio ({result}); se usa un store en memoria que no persiste`)
		return memoryStore()
	end
	error(`[DataStore] no se pudo abrir {DataConfig.StoreName}: {result}`)
end

return DataStoreAdapter
