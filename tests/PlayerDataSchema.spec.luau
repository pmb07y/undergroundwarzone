--!strict
local TestUtil = require("./TestUtil")
local DataConfig = require("../src/shared/Config/Data")
local PlayerDataSchema = require("../src/shared/Data/PlayerDataSchema")
local TableUtil = require("../src/shared/Util/TableUtil")

local test, equal, truthy, falsy = TestUtil.test, TestUtil.equal, TestUtil.truthy, TestUtil.falsy

TestUtil.describe("PlayerDataSchema", function()
	test("valores por defecto del config y versión actual", function()
		local data = PlayerDataSchema.defaults(DataConfig)
		equal(data.version, PlayerDataSchema.CURRENT_VERSION)
		equal(data.money, DataConfig.Defaults.money)
		equal(data.fame, DataConfig.Defaults.fame)
		equal(data.rank, DataConfig.Defaults.rank)
		equal(#data.gpus, 0)
		equal(TableUtil.count(data.ownedClothes), 0)
		equal(TableUtil.count(data.equippedClothes), 0)
		equal(TableUtil.count(data.inventory), 0)
		equal(TableUtil.count(data.studioUpgrades), 0)
		equal(data.stats.deaths, 0)
		equal(data.stats.resets, 0)
		equal(data.stats.kills, 0)
		equal(data.stats.timePlayed, 0)
	end)

	test("cada llamada devuelve tablas nuevas", function()
		local a = PlayerDataSchema.defaults(DataConfig)
		local b = PlayerDataSchema.defaults(DataConfig)
		a.inventory.DoubleCup = 3
		a.stats.deaths = 2
		equal(b.inventory.DoubleCup, nil)
		equal(b.stats.deaths, 0)
	end)

	test("un valor que no es tabla da los valores por defecto", function()
		for _, raw in { nil, 5, "x", true } :: { unknown } do
			local data = PlayerDataSchema.sanitize(raw, DataConfig)
			equal(data.money, DataConfig.Defaults.money)
			equal(data.rank, DataConfig.Defaults.rank)
		end
	end)

	test("conserva datos válidos", function()
		local raw = {
			version = 1,
			money = 1500,
			fame = 320,
			rank = 3,
			ownedClothes = { Hoodie = true, Chain = true },
			equippedClothes = { Shirt = "Hoodie" },
			inventory = { DoubleCup = 4 },
			gpus = { { gpuType = "Basic", slot = 1 }, { gpuType = "Pro", slot = 2 } },
			studioUpgrades = { Acoustic = 2 },
			stats = { deaths = 3, resets = 1, kills = 5, timePlayed = 3600 },
		}
		local data = PlayerDataSchema.sanitize(raw, DataConfig)
		equal(data.money, 1500)
		equal(data.fame, 320)
		equal(data.rank, 3)
		truthy(data.ownedClothes.Hoodie)
		equal(data.equippedClothes.Shirt, "Hoodie")
		equal(data.inventory.DoubleCup, 4)
		equal(#data.gpus, 2)
		equal(data.gpus[2].gpuType, "Pro")
		equal(data.studioUpgrades.Acoustic, 2)
		equal(data.stats.timePlayed, 3600)
		equal(data.stats.kills, 5)
	end)

	test("números inválidos vuelven a un valor seguro", function()
		local data = PlayerDataSchema.sanitize({
			money = -50,
			fame = 0 / 0,
			rank = math.huge,
			stats = { deaths = "muchas", timePlayed = 12.7 },
		}, DataConfig)
		equal(data.money, 0, "dinero negativo")
		equal(data.fame, DataConfig.Defaults.fame, "NaN")
		equal(data.rank, DataConfig.Defaults.rank, "infinito")
		equal(data.stats.deaths, 0)
		equal(data.stats.timePlayed, 12, "se redondea hacia abajo")
	end)

	test("el rango se limita a [MinRank, MaxRank]", function()
		equal(PlayerDataSchema.sanitize({ rank = 9 }, DataConfig).rank, DataConfig.MaxRank)
		equal(PlayerDataSchema.sanitize({ rank = 0 }, DataConfig).rank, DataConfig.MinRank)
		equal(PlayerDataSchema.sanitize({ rank = 4.9 }, DataConfig).rank, 4)
	end)

	test("descarta claves desconocidas y entradas inválidas de colecciones", function()
		local data = PlayerDataSchema.sanitize({
			hacked = true,
			ownedClothes = { Hoodie = true, Cap = false, [5] = true },
			inventory = { DoubleCup = 0, Gpu = -1, Ok = 2, Bad = "3" },
			studioUpgrades = { Acoustic = 0 },
		}, DataConfig)
		equal((data :: any).hacked, nil)
		equal(TableUtil.count(data.ownedClothes), 1)
		falsy(data.ownedClothes.Cap)
		equal(TableUtil.count(data.inventory), 1)
		equal(data.inventory.Ok, 2)
		equal(TableUtil.count(data.studioUpgrades), 0)
	end)

	test("la ropa equipada que no se posee se quita", function()
		local data = PlayerDataSchema.sanitize({
			ownedClothes = { Hoodie = true },
			equippedClothes = { Shirt = "Hoodie", Hat = "Crown" },
		}, DataConfig)
		equal(data.equippedClothes.Shirt, "Hoodie")
		equal(data.equippedClothes.Hat, nil)
	end)

	test("GPUs: slots enteros positivos y sin repetir", function()
		local data = PlayerDataSchema.sanitize({
			gpus = {
				{ gpuType = "Basic", slot = 1 },
				{ gpuType = "Pro", slot = 1 },
				{ gpuType = "Pro", slot = 0 },
				{ gpuType = "Pro", slot = 2.5 },
				{ gpuType = 7, slot = 3 },
				"basura",
				{ gpuType = "Pro", slot = 4 },
			},
		}, DataConfig)
		equal(#data.gpus, 2)
		equal(data.gpus[1].gpuType, "Basic")
		equal(data.gpus[2].slot, 4)
	end)

	test("las colecciones se limitan a MaxCollectionEntries", function()
		local inventory = {}
		for index = 1, DataConfig.MaxCollectionEntries + 50 do
			inventory[`Item{index}`] = 1
		end
		local data = PlayerDataSchema.sanitize({ inventory = inventory }, DataConfig)
		equal(TableUtil.count(data.inventory), DataConfig.MaxCollectionEntries)
	end)

	test("sanear es idempotente", function()
		local once = PlayerDataSchema.sanitize({ money = 10, ownedClothes = { A = true } }, DataConfig)
		local twice = PlayerDataSchema.sanitize(TableUtil.deepCopy(once), DataConfig)
		equal(twice.money, once.money)
		truthy(twice.ownedClothes.A)
		equal(twice.version, once.version)
	end)
end)

TestUtil.describe("Config/Data", function()
	test("el autosave renueva el lock antes de que caduque", function()
		truthy(DataConfig.AutosaveInterval * 2 <= DataConfig.LockTimeout)
	end)

	test("los valores iniciales son válidos", function()
		local defaults = PlayerDataSchema.defaults(DataConfig)
		local sanitized = PlayerDataSchema.sanitize(TableUtil.deepCopy(defaults), DataConfig)
		equal(sanitized.money, defaults.money)
		equal(sanitized.rank, defaults.rank)
		truthy(DataConfig.MinRank <= DataConfig.Defaults.rank and DataConfig.Defaults.rank <= DataConfig.MaxRank)
	end)
end)

return nil
