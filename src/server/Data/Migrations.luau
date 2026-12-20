--!strict
-- Migraciones del esquema de datos. Módulo puro para testearlo con lune.
-- LIST[n] convierte datos de la versión n a la n + 1. Para cambiar el esquema:
--   1. Sube PlayerDataSchema.CURRENT_VERSION.
--   2. Añade aquí LIST[versión anterior] con la conversión (sin yields ni APIs de Roblox).
--   3. Añade un test en tests/Migrations.spec.luau con datos reales de la versión anterior.
-- Nunca se edita una migración ya publicada: los datos guardados dependen de ella.

export type RawData = { [string]: unknown }
export type Migration = (data: RawData) -> RawData

export type MigrateError = "FutureVersion" | "MissingMigration" | "MigrationFailed"

local Migrations = {}

-- Versión 1 es la primera publicada: aún no hay migraciones.
Migrations.LIST = {} :: { [number]: Migration }

-- Versión guardada en los datos. Sin campo válido se asume la 1 (la primera que existió).
function Migrations.versionOf(raw: RawData): number
	local version = raw.version
	if type(version) == "number" and version == version and version >= 1 and version % 1 == 0 then
		return version
	end
	return 1
end

-- Lleva `raw` a `currentVersion`. Devuelve los datos migrados (aún sin sanear) o un error.
-- Datos de una versión futura no se tocan: los escribió un servidor más nuevo y guardarlos aquí
-- con el esquema viejo los rompería.
function Migrations.migrate(
	raw: RawData,
	list: { [number]: Migration },
	currentVersion: number
): (RawData?, MigrateError?)
	local version = Migrations.versionOf(raw)
	if version > currentVersion then
		return nil, "FutureVersion"
	end
	local data = raw
	for step = version, currentVersion - 1 do
		local migration = list[step]
		if not migration then
			return nil, "MissingMigration"
		end
		local ok, result = pcall(migration, data)
		if not ok or type(result) ~= "table" then
			return nil, "MigrationFailed"
		end
		data = result
		data.version = step + 1
	end
	data.version = currentVersion
	return data, nil
end

-- Comprueba que no falta ningún paso entre la versión 1 y la actual (lo usa un test).
function Migrations.isComplete(list: { [number]: Migration }, currentVersion: number): boolean
	for step = 1, currentVersion - 1 do
		if not list[step] then
			return false
		end
	end
	return true
end

return Migrations
