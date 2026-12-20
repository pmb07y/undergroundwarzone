--!strict
local TestUtil = require("./TestUtil")
local MapConfig = require("../src/shared/Config/MapLayoutConfig")
local ShopConfig = require("../src/shared/Config/Shop")
local Items = require("../src/shared/Config/Items")
local Gpus = require("../src/shared/Config/Gpus")
local Minigames = require("../src/shared/Config/Minigames")
local ShopRules = require("../src/shared/Shop/ShopRules")
local Wardrobe = require("../src/shared/Shop/Wardrobe")
local DoubleCupLogic = require("../src/shared/Minigames/DoubleCupLogic")
local BuffLogic = require("../src/shared/Minigames/BuffLogic")
local ShopLayout = require("../src/server/MapBuilder/ShopLayout")
local JobSiteLayout = require("../src/server/MapBuilder/JobSiteLayout")
local LayoutMath = require("../src/server/MapBuilder/LayoutMath")
local PlotLayout = require("../src/server/MapBuilder/PlotLayout")

local test, equal, truthy, falsy = TestUtil.test, TestUtil.equal, TestUtil.truthy, TestUtil.falsy

local Cup = Minigames.DoubleCup

local function buyer(money: number, rank: number): ShopRules.Buyer
	return { money = money, rank = rank, ownedClothes = {}, inventory = {} }
end

local function item(id: string): ShopRules.Item
	return ShopRules.find(ShopConfig, id) :: ShopRules.Item
end

TestUtil.describe("ShopRules", function()
	test("los IDs del catálogo son únicos y cada artículo está en un mostrador válido", function()
		local seen: { [string]: boolean } = {}
		local shops: { [string]: boolean } = {}
		for _, shopId in ShopConfig.ShopIds do
			shops[shopId] = true
		end
		for _, entry in ShopConfig.Items do
			falsy(seen[entry.id], entry.id)
			seen[entry.id] = true
			truthy(shops[entry.shopId], entry.id)
		end
	end)

	test("la tienda y el contrato del mapa usan los mismos ShopIds", function()
		equal(table.concat(ShopConfig.ShopIds, ","), table.concat(MapConfig.Contract.ShopIds, ","))
	end)

	test("nombres visibles: GPU, consumible (DisplayName × cantidad) y ropa desde Texts", function()
		local names = { Headphones = "Cascos", Unknown = "?" }
		local basic = Gpus.get("Basic")
		equal(ShopRules.displayName(item("Gpu_Basic"), Gpus, Items, names, "%s ×%d"), basic and basic.displayName)
		equal(
			ShopRules.displayName(item("DoubleCup_3"), Gpus, Items, names, "%s ×%d"),
			`{Items.DoubleCup.DisplayName} ×3`
		)
		equal(ShopRules.displayName(item("Headphones"), Gpus, Items, names, "%s ×%d"), "Cascos")
		equal(ShopRules.displayName(item("Dominus"), Gpus, Items, names, "%s ×%d"), "?")
	end)

	test("las GPUs toman precio y rango de Config/Gpus", function()
		local price, minRank = ShopRules.terms(item("Gpu_Pro"), Gpus)
		local pro = Gpus.get("Pro")
		equal(price, pro and pro.price)
		equal(minRank, pro and pro.minRank)
	end)

	test("rango, dinero y propiedad", function()
		local fedora = item("SparkleFedora")
		local price = ShopRules.terms(fedora, Gpus)
		equal(select(2, ShopRules.canBuy(buyer(price, 1), fedora, Gpus, Items)), "Rank")
		equal(select(2, ShopRules.canBuy(buyer(price - 1, 2), fedora, Gpus, Items)), "Money")
		truthy(ShopRules.canBuy(buyer(price, 2), fedora, Gpus, Items))
		local owner = buyer(price, 2)
		owner.ownedClothes[fedora.id] = true
		equal(select(2, ShopRules.canBuy(owner, fedora, Gpus, Items)), "Owned")
		equal(select(2, ShopRules.canBuy(owner, nil, Gpus, Items)), "UnknownItem")
	end)

	test("las cargas respetan el máximo del inventario", function()
		local pack = item("DoubleCup_3")
		local full = buyer(10000, 1)
		full.inventory.DoubleCup = Items.DoubleCup.MaxStack - 2
		equal(select(2, ShopRules.canBuy(full, pack, Gpus, Items)), "Full")
		full.inventory.DoubleCup = Items.DoubleCup.MaxStack - 3
		truthy(ShopRules.canBuy(full, pack, Gpus, Items))
	end)

	test("solo se equipa ropa que se posee", function()
		local hat = item("Headphones")
		local player = buyer(0, 1)
		falsy(ShopRules.canEquip(player, hat))
		player.ownedClothes[hat.id] = true
		truthy(ShopRules.canEquip(player, hat))
		falsy(ShopRules.canEquip(player, item("DoubleCup_1")))
	end)

	test("los consumibles tienen DisplayName en Config/Items", function()
		for _, entry in ShopConfig.Items do
			if entry.kind == "Consumable" then
				truthy(entry.itemId and Items[entry.itemId] and #Items[entry.itemId].DisplayName > 0, entry.id)
			end
		end
	end)
end)

TestUtil.describe("Wardrobe", function()
	test("traduce la ropa equipada a HumanoidDescription e ignora lo inválido", function()
		local overrides =
			Wardrobe.overrides({ Hat = "Headphones", Shirt = "Headphones", Face = "NoExiste" }, ShopConfig)
		equal(overrides.HatAccessory, tostring(item("Headphones").assetId))
		equal(overrides.Shirt, nil)
		equal(overrides.FaceAccessory, nil)
	end)

	test("toda la ropa del catálogo usa un hueco válido", function()
		for _, entry in ShopConfig.Items do
			if entry.kind == "Clothing" then
				truthy(entry.slot and Wardrobe.Slots[entry.slot] and entry.assetId, entry.id)
			end
		end
	end)
end)

TestUtil.describe("DoubleCupLogic", function()
	test("la zona verde y la velocidad quedan dentro de los límites", function()
		for _, value in { 0, 0.5, 0.999 } do
			local params = DoubleCupLogic.params(Cup, function()
				return value
			end)
			truthy(params.greenStart >= Cup.GreenStartMin and params.greenStart <= Cup.GreenStartMax)
			truthy(params.greenEnd > params.greenStart and params.greenEnd <= 100)
			truthy(params.speed >= Cup.SpeedMin and params.speed <= Cup.SpeedMax)
		end
	end)

	test("resultados: perfecto, bien, flojo y derrame", function()
		local params = { greenStart = 60, greenEnd = 75, speed = 40 }
		equal(DoubleCupLogic.grade(params, 70, Cup), "Perfect")
		equal(DoubleCupLogic.grade(params, 60 - Cup.GoodMargin, Cup), "Good")
		equal(DoubleCupLogic.grade(params, 80, Cup), "Good")
		equal(DoubleCupLogic.grade(params, 20, Cup), "Weak")
		equal(DoubleCupLogic.grade(params, 100.5, Cup), "Spill")
		equal(DoubleCupLogic.spillTime(params), 2.5)
	end)

	test("el nivel sale del tiempo del servidor; la latencia solo evita derrames injustos", function()
		local params = { greenStart = 60, greenEnd = 75, speed = 40 }
		equal(DoubleCupLogic.level(params, 1.75, 0.3), 70)
		-- 2.6 s × 40 = 104 %, pero 2.3 s × 40 = 92 %: se explica por la latencia → cuenta como 100 %.
		equal(DoubleCupLogic.level(params, 2.6, 0.3), 100)
		truthy(DoubleCupLogic.level(params, 3, 0.3) > 100)
	end)

	test("con la mejor zona y la velocidad máxima sigue siendo posible acertar", function()
		-- La ventana de tiempo verde más estrecha (s) no debe ser menor que la tolerancia de latencia.
		local window = Cup.GreenWidthMin / Cup.SpeedMax
		truthy(window >= Minigames.Session.LatencyTolerance, `{window}`)
	end)

	test("solo Derrame se queda sin buff", function()
		for _, grade in { "Perfect", "Good", "Weak" } do
			truthy(Cup.Results[grade] and Cup.Results[grade].multiplier > 1, grade)
		end
		equal(Cup.Results.Spill, nil)
	end)
end)

TestUtil.describe("BuffLogic", function()
	test("un buff menor no alarga uno mayor (no se encadena ×1,5)", function()
		local perfect = BuffLogic.merge(nil, 1.5, 600, 0)
		local after = BuffLogic.merge(perfect, 1.1, 180, 590)
		equal(after.multiplier, 1.5)
		equal(after.expiresAt, 600)
	end)

	test("uno mayor sustituye, uno igual alarga y uno caducado se reemplaza", function()
		local weak = BuffLogic.merge(nil, 1.1, 180, 0)
		local better = BuffLogic.merge(weak, 1.5, 600, 10)
		equal(better.multiplier, 1.5)
		equal(better.expiresAt, 610)
		equal(BuffLogic.merge(better, 1.5, 600, 100).expiresAt, 700)
		local expired = BuffLogic.merge(better, 1.1, 180, 1000)
		equal(expired.multiplier, 1.1)
		falsy(BuffLogic.active(expired, 2000))
	end)
end)

TestUtil.describe("ShopLayout", function()
	test("la tienda de la plaza es válida", function()
		local errors = ShopLayout.validate(MapConfig)
		equal(#errors, 0, table.concat(errors, "; "))
	end)

	test("detecta mostradores solapados", function()
		local copy = table.clone(MapConfig) :: any
		copy.Shops = table.clone(MapConfig.Shops)
		copy.Shops.counters = {
			{ shopId = "Clothes", offset = { x = 0, z = -6 }, color = { r = 0, g = 0, b = 0 } },
			{ shopId = "Tech", offset = { x = 4, z = -6 }, color = { r = 0, g = 0, b = 0 } },
		}
		truthy(#ShopLayout.validate(copy) >= 2)
	end)

	test("el mapa completo cabe en el presupuesto de Parts", function()
		local total = LayoutMath.estimateParts(MapConfig)
			+ MapConfig.Contract.PlotCount * PlotLayout.partsPerPlot(MapConfig)
			+ JobSiteLayout.partsEstimate(MapConfig)
			+ ShopLayout.partsEstimate(MapConfig)
		truthy(total <= MapConfig.PartBudget, `{total} > {MapConfig.PartBudget}`)
	end)
end)
