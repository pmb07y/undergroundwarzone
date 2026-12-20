--!strict
-- Esquema de los datos del jugador: tipos, valores por defecto y saneado. Módulo puro (sin APIs de
-- Roblox): lo usan DataService, el cliente para leer el snapshot y los tests de lune.
-- Si cambia la forma de los datos: sube CURRENT_VERSION aquí y añade la migración en Data/Migrations.

-- Solo se usa en anotaciones de tipo (se borran al compilar): lune recibe el config por parámetro.
export type DataConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Data))

export type GpuEntry = {
	gpuType: string,
	slot: number,
}

export type Stats = {
	deaths: number,
	resets: number,
	kills: number,
	-- Segundos jugados en total.
	timePlayed: number,
}

export type PlayerData = {
	version: number,
	money: number,
	fame: number,
	rank: number,
	-- Conjunto de IDs de ropa comprada.
	ownedClothes: { [string]: boolean },
	-- Hueco (p. ej. "Shirt") → ID de ropa equipada. Solo ropa que se posee.
	equippedClothes: { [string]: string },
	-- ID de ítem → cantidad (p. ej. cargas de DoubleCup).
	inventory: { [string]: number },
	-- GPUs colocadas en el rack del estudio, una por slot.
	gpus: { GpuEntry },
	-- ID de mejora → nivel.
	studioUpgrades: { [string]: number },
	stats: Stats,
}

local PlayerDataSchema = {}

PlayerDataSchema.CURRENT_VERSION = 1

local MAX_KEY_LENGTH = 64

function PlayerDataSchema.defaults(config: DataConfig): PlayerData
	-- Tablas nuevas en cada llamada: dos jugadores nunca comparten referencias.
	return {
		version = PlayerDataSchema.CURRENT_VERSION,
		money = config.Defaults.money,
		fame = config.Defaults.fame,
		rank = config.Defaults.rank,
		ownedClothes = {},
		equippedClothes = {},
		inventory = {},
		gpus = {},
		studioUpgrades = {},
		stats = { deaths = 0, resets = 0, kills = 0, timePlayed = 0 },
	}
end

local function isFinite(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Entero ≥ 0; cualquier otra cosa vuelve al valor por defecto.
local function count(value: unknown, fallback: number): number
	if not isFinite(value) then
		return fallback
	end
	return math.max(0, math.floor(value :: number))
end

local function isKey(value: unknown): boolean
	return type(value) == "string" and #value > 0 and #value <= MAX_KEY_LENGTH
end

-- Copia solo las entradas con clave válida y valor aceptado por `accept`, hasta `limit` entradas.
-- Las claves se ordenan para que el resultado no dependa del orden de iteración.
local function sanitizeMap<V>(raw: unknown, limit: number, accept: (value: unknown) -> V?): { [string]: V }
	local result: { [string]: V } = {}
	if type(raw) ~= "table" then
		return result
	end
	local keys: { string } = {}
	for key in raw :: { [unknown]: unknown } do
		if isKey(key) then
			table.insert(keys, key :: string)
		end
	end
	table.sort(keys)
	local total = 0
	for _, key in keys do
		if total >= limit then
			break
		end
		local value = accept((raw :: { [string]: unknown })[key])
		if value ~= nil then
			result[key] = value
			total += 1
		end
	end
	return result
end

local function sanitizeGpus(raw: unknown, limit: number): { GpuEntry }
	local result: { GpuEntry } = {}
	if type(raw) ~= "table" then
		return result
	end
	local usedSlots: { [number]: boolean } = {}
	for _, entry in ipairs(raw :: { unknown }) do
		if #result >= limit then
			break
		end
		if type(entry) ~= "table" then
			continue
		end
		local gpuType = (entry :: { [string]: unknown }).gpuType
		local slot = (entry :: { [string]: unknown }).slot
		-- Un slot ocupado dos veces haría desaparecer una GPU al colocarlas: se queda la primera.
		if isKey(gpuType) and isFinite(slot) and slot :: number >= 1 and slot :: number % 1 == 0 then
			local slotNumber = slot :: number
			if not usedSlots[slotNumber] then
				usedSlots[slotNumber] = true
				table.insert(result, { gpuType = gpuType :: string, slot = slotNumber })
			end
		end
	end
	return result
end

-- Construye datos válidos a partir de cualquier valor: descarta claves desconocidas, tipos erróneos,
-- números no finitos o negativos y referencias rotas (ropa equipada que no se posee).
function PlayerDataSchema.sanitize(raw: unknown, config: DataConfig): PlayerData
	local data = PlayerDataSchema.defaults(config)
	if type(raw) ~= "table" then
		return data
	end
	local source = raw :: { [string]: unknown }
	local limit = config.MaxCollectionEntries

	data.money = count(source.money, data.money)
	data.fame = count(source.fame, data.fame)
	data.rank = math.clamp(count(source.rank, data.rank), config.MinRank, config.MaxRank)

	data.ownedClothes = sanitizeMap(source.ownedClothes, limit, function(value: unknown): boolean?
		return if value == true then true else nil
	end)
	data.equippedClothes = sanitizeMap(source.equippedClothes, limit, function(value: unknown): string?
		return if isKey(value) and data.ownedClothes[value :: string] then value :: string else nil
	end)
	data.inventory = sanitizeMap(source.inventory, limit, function(value: unknown): number?
		local amount = count(value, 0)
		return if amount > 0 then amount else nil
	end)
	data.studioUpgrades = sanitizeMap(source.studioUpgrades, limit, function(value: unknown): number?
		local level = count(value, 0)
		return if level > 0 then level else nil
	end)
	data.gpus = sanitizeGpus(source.gpus, limit)

	local stats: { [string]: unknown } = if type(source.stats) == "table"
		then source.stats :: { [string]: unknown }
		else {}
	data.stats = {
		deaths = count(stats.deaths, 0),
		resets = count(stats.resets, 0),
		kills = count(stats.kills, 0),
		timePlayed = count(stats.timePlayed, 0),
	}
	return data
end

return PlayerDataSchema
