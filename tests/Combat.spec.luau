--!strict
local TestUtil = require("./TestUtil")
local CombatConfig = require("../src/shared/Config/Combat")
local DataConfig = require("../src/shared/Config/Data")
local Ranks = require("../src/shared/Config/Ranks")
local Zones = require("../src/shared/Config/Zones")
local MapConfig = require("../src/shared/Config/MapLayoutConfig")
local ResetRules = require("../src/shared/Combat/ResetRules")
local PlayerDataSchema = require("../src/shared/Data/PlayerDataSchema")
local ShopLayout = require("../src/server/MapBuilder/ShopLayout")
local JobSiteLayout = require("../src/server/MapBuilder/JobSiteLayout")
local LayoutMath = require("../src/server/MapBuilder/LayoutMath")
local PlotLayout = require("../src/server/MapBuilder/PlotLayout")

local test, equal, truthy, falsy = TestUtil.test, TestUtil.equal, TestUtil.truthy, TestUtil.falsy

local FROM = Ranks.ResetFromRank

TestUtil.describe("ResetRules (sección 2.2)", function()
	test("tabla completa zona × rango", function()
		for rank = 1, #Ranks.List do
			local safeOutcome, safeWhy = ResetRules.decide(true, rank, FROM, nil, 0, CombatConfig)
			equal(safeOutcome, "Keep")
			equal(safeWhy, "SafeZone")
			local streetOutcome, streetWhy = ResetRules.decide(false, rank, FROM, nil, 0, CombatConfig)
			if rank >= FROM then
				equal(streetOutcome, "FullReset")
				equal(streetWhy, "StreetDeath")
			else
				equal(streetOutcome, "Keep")
				equal(streetWhy, "LowRank")
			end
		end
	end)

	test("el diseño fija el reseteo desde el rango 4", function()
		equal(FROM, 4)
	end)

	test("anti-abuso: el mismo atacante no resetea dos veces dentro del plazo", function()
		local window = CombatConfig.SameAttackerResetCooldown
		equal((ResetRules.decide(false, 5, FROM, 100, 100 + window - 1, CombatConfig)), "Keep")
		equal(select(2, ResetRules.decide(false, 5, FROM, 100, 100 + window - 1, CombatConfig)), "AbuseCooldown")
		equal((ResetRules.decide(false, 5, FROM, 100, 100 + window, CombatConfig)), "FullReset")
		-- En zona segura sigue sin perder nada aunque haya anti-abuso.
		equal(select(2, ResetRules.decide(true, 5, FROM, 100, 101, CombatConfig)), "SafeZone")
	end)

	test("el reseteo total deja dinero, fama y rango iniciales, sin ropa, GPUs ni mejoras", function()
		local defaults = PlayerDataSchema.defaults(DataConfig)
		local data = PlayerDataSchema.defaults(DataConfig)
		data.money, data.fame, data.rank = 123456, 9999, 5
		data.ownedClothes.Dominus = true
		data.equippedClothes.Hat = "Dominus"
		data.gpus = { { gpuType = "Basic", slot = 1 } }
		data.studioUpgrades.Speakers = 2
		data.inventory.DoubleCup = 3
		data.stats.kills = 7
		ResetRules.wipe(data, defaults)
		equal(data.money, defaults.money)
		equal(data.fame, defaults.fame)
		equal(data.rank, 1)
		equal(next(data.ownedClothes), nil)
		equal(next(data.equippedClothes), nil)
		equal(#data.gpus, 0)
		equal(next(data.studioUpgrades), nil)
		equal(data.stats.resets, 1)
		-- Ni consumibles ni estadísticas forman parte del reseteo (tabla 2.2).
		equal(data.inventory.DoubleCup, 3)
		equal(data.stats.kills, 7)
		-- Los datos reseteados siguen siendo válidos para el esquema.
		equal(PlayerDataSchema.sanitize(data, DataConfig).rank, 1)
	end)
end)

TestUtil.describe("ResetRules (sección 2.1, daño)", function()
	test("solo hay daño si los dos están en la calle y la víctima no tiene escudo", function()
		truthy(ResetRules.canDamage(false, false, false))
		falsy(ResetRules.canDamage(true, false, false))
		falsy(ResetRules.canDamage(false, true, false))
		falsy(ResetRules.canDamage(true, true, false))
		falsy(ResetRules.canDamage(false, false, true))
	end)

	test("asesino: último golpe dentro de la ventana", function()
		local hit = { attackerId = 42, at = 10 }
		equal(ResetRules.killer(hit, 10 + CombatConfig.AttributionSeconds, CombatConfig.AttributionSeconds), 42)
		equal(ResetRules.killer(hit, 10.1 + CombatConfig.AttributionSeconds, CombatConfig.AttributionSeconds), nil)
		equal(ResetRules.killer(nil, 10, CombatConfig.AttributionSeconds), nil)
	end)

	test("combat log: salir en la calle con daño reciente cuenta como muerte", function()
		local hit = { attackerId = 1, at = 0 }
		local window = CombatConfig.CombatLogSeconds
		truthy(ResetRules.combatLogged(false, hit, window, window))
		falsy(ResetRules.combatLogged(false, hit, window + 1, window))
		falsy(ResetRules.combatLogged(true, hit, 1, window))
		falsy(ResetRules.combatLogged(false, nil, 1, window))
	end)

	test("las zonas seguras son exactamente Bounds de parcela, JobZone y SafeZone", function()
		equal(table.concat(Zones.SafeTags, ","), "PlotBounds,JobZone,SafeZone")
	end)

	test("el escudo de reaparición y el combat log son positivos y razonables", function()
		truthy(CombatConfig.RespawnShieldSeconds > 0 and CombatConfig.RespawnShieldSeconds <= 30)
		truthy(CombatConfig.CombatLogSeconds >= CombatConfig.AttributionSeconds)
		truthy(CombatConfig.Cooldown > 0 and CombatConfig.Range > 0)
	end)
end)

TestUtil.describe("Rescate (Fase 9)", function()
	local Studio = require("../src/shared/Config/Studio")

	test("la altura de rescate está por debajo del suelo y por encima del límite de Roblox", function()
		truthy(Studio.RescueHeight < MapConfig.Heights.groundTop - MapConfig.Ground.thickness)
		-- Workspace.FallenPartsDestroyHeight por defecto es −500: se rescata antes.
		truthy(Studio.RescueHeight > -500)
	end)

	test("volver al estudio no sirve para huir: espera, cooldown y ventana de combate", function()
		truthy(Studio.HomeDelaySeconds > 0)
		truthy(Studio.HomeCooldownSeconds > Studio.HomeDelaySeconds)
		truthy(CombatConfig.CombatLogSeconds > 0)
	end)
end)

TestUtil.describe("Zonas seguras del mapa", function()
	test("el mapa con las marcas de zona segura cabe en el presupuesto", function()
		local marks = 0
		for _, lot in MapConfig.Lots do
			if lot.lotType == "Plot" or lot.lotType == "Job" then
				marks += 1
			end
		end
		local total = LayoutMath.estimateParts(MapConfig)
			+ MapConfig.Contract.PlotCount * PlotLayout.partsPerPlot(MapConfig)
			+ JobSiteLayout.partsEstimate(MapConfig)
			+ ShopLayout.partsEstimate(MapConfig)
			+ marks
		truthy(total <= MapConfig.PartBudget, `{total} > {MapConfig.PartBudget}`)
	end)

	test("la tienda está en la plaza, que es calle (solo parcelas y trabajos son seguros)", function()
		local shops = 0
		for _, lot in MapConfig.Lots do
			if lot.lotType == "Shop" then
				shops += 1
				truthy(lot.onPlaza == true)
			end
			truthy(lot.lotType == "Plot" or lot.lotType == "Job" or lot.lotType == "Shop")
		end
		truthy(shops >= 1)
	end)
end)
