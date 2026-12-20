--!strict
local TestUtil = require("./TestUtil")
local DataConfig = require("../src/shared/Config/Data")
local PlayerDataSchema = require("../src/shared/Data/PlayerDataSchema")
local Migrations = require("../src/server/Data/Migrations")

local test, equal, truthy, falsy = TestUtil.test, TestUtil.equal, TestUtil.truthy, TestUtil.falsy

-- Cadena de ejemplo para probar el mecanismo: v1 → v2 renombra un campo, v2 → v3 añade otro.
local FAKE: { [number]: Migrations.Migration } = {
	[1] = function(data)
		data.cash = nil
		data.money = (data :: any).cash_old or data.money
		return data
	end,
	[2] = function(data)
		data.inventory = data.inventory or { Starter = 1 }
		return data
	end,
}

TestUtil.describe("Migrations", function()
	test("la lista real no tiene huecos hasta la versión actual", function()
		truthy(Migrations.isComplete(Migrations.LIST, PlayerDataSchema.CURRENT_VERSION))
	end)

	test("datos en la versión actual no cambian", function()
		local raw = { version = PlayerDataSchema.CURRENT_VERSION, money = 99 }
		local data, err = Migrations.migrate(raw, Migrations.LIST, PlayerDataSchema.CURRENT_VERSION)
		equal(err, nil)
		equal((data :: any).money, 99)
		equal((data :: any).version, PlayerDataSchema.CURRENT_VERSION)
	end)

	test("sin versión se asume la 1", function()
		equal(Migrations.versionOf({}), 1)
		equal(Migrations.versionOf({ version = "2" }), 1)
		equal(Migrations.versionOf({ version = 2.5 }), 1)
		equal(Migrations.versionOf({ version = 3 }), 3)
	end)

	test("aplica la cadena en orden hasta la versión objetivo", function()
		local data, err = Migrations.migrate({ version = 1, cash_old = 40 }, FAKE, 3)
		equal(err, nil)
		local migrated = data :: any
		equal(migrated.version, 3)
		equal(migrated.money, 40)
		equal(migrated.inventory.Starter, 1)
	end)

	test("empieza desde la versión guardada", function()
		local data = Migrations.migrate({ version = 2, money = 7, inventory = { X = 2 } }, FAKE, 3) :: any
		equal(data.money, 7, "no se reaplica la migración 1")
		equal(data.inventory.X, 2)
	end)

	test("rechaza datos de una versión futura", function()
		local data, err = Migrations.migrate({ version = 4 }, FAKE, 3)
		equal(data, nil)
		equal(err, "FutureVersion")
	end)

	test("falla si falta un paso", function()
		local data, err = Migrations.migrate({ version = 1 }, { [2] = FAKE[2] }, 3)
		equal(data, nil)
		equal(err, "MissingMigration")
		falsy(Migrations.isComplete({ [2] = FAKE[2] }, 3))
	end)

	test("una migración que lanza error no rompe la carga", function()
		local broken: { [number]: Migrations.Migration } = {
			[1] = function(_data)
				error("bug")
			end,
		}
		local data, err = Migrations.migrate({ version = 1 }, broken, 2)
		equal(data, nil)
		equal(err, "MigrationFailed")
	end)

	test("migrar y sanear deja datos válidos del esquema actual", function()
		local migrated = Migrations.migrate({ money = 25, rank = 2 }, Migrations.LIST, PlayerDataSchema.CURRENT_VERSION)
		local data = PlayerDataSchema.sanitize(migrated, DataConfig)
		equal(data.version, PlayerDataSchema.CURRENT_VERSION)
		equal(data.money, 25)
		equal(data.rank, 2)
	end)
end)

return nil
