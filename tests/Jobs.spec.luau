--!strict
local TestUtil = require("./TestUtil")
local MapConfig = require("../src/shared/Config/MapLayoutConfig")
local Jobs = require("../src/shared/Config/Jobs")
local Minigames = require("../src/shared/Config/Minigames")
local Economy = require("../src/shared/Config/Economy")
local FriesLogic = require("../src/shared/Jobs/FriesLogic")
local JobRules = require("../src/shared/Jobs/JobRules")
local JobSiteLayout = require("../src/server/MapBuilder/JobSiteLayout")
local LayoutMath = require("../src/server/MapBuilder/LayoutMath")
local PlotLayout = require("../src/server/MapBuilder/PlotLayout")

local test, equal, truthy, falsy = TestUtil.test, TestUtil.equal, TestUtil.truthy, TestUtil.falsy

local Fries = Jobs.FastFood
local LATENCY = Minigames.Session.LatencyTolerance

-- Generador determinista (LCG) para los tests.
local function seeded(seed: number): () -> number
	local state = seed
	return function()
		state = (state * 1103515245 + 12345) % 2147483648
		return state / 2147483648
	end
end

local function constant(value: number): () -> number
	return function()
		return value
	end
end

TestUtil.describe("FriesLogic", function()
	test("genera el número de papas configurado, en carriles válidos y en orden", function()
		local fries = FriesLogic.generate(Fries, seeded(7))
		equal(#fries, Fries.Fries)
		local last = 0
		for _, fry in fries do
			truthy(fry.lane >= 1 and fry.lane <= Fries.Lanes, `carril {fry.lane}`)
			truthy(fry.appearAt > last, "las papas aparecen en orden")
			last = fry.appearAt
		end
	end)

	test("siempre hay al menos una papa buena", function()
		-- random() = 0 → todas quemadas (0 < BurntChance); generate debe salvar la primera.
		local fries = FriesLogic.generate(Fries, constant(0))
		falsy(fries[1].burnt)
	end)

	test("acepta una atrapada a tiempo y rechaza fuera de ventana", function()
		local fry = { lane = 1, appearAt = 1, burnt = false }
		local arrival = FriesLogic.arrival(fry, Fries)
		truthy(FriesLogic.validCatch(fry, arrival, arrival + 0.1, Fries, LATENCY))
		truthy(FriesLogic.validCatch(fry, arrival + Fries.CatchWindow, arrival + 0.4, Fries, LATENCY))
		falsy(FriesLogic.validCatch(fry, arrival + Fries.CatchWindow + LATENCY + 0.01, arrival + 1, Fries, LATENCY))
		falsy(FriesLogic.validCatch(fry, arrival - 1, arrival, Fries, LATENCY))
	end)

	test("rechaza atrapadas del futuro aunque el cliente mienta con t", function()
		local fry = { lane = 1, appearAt = 5, burnt = false }
		local arrival = FriesLogic.arrival(fry, Fries)
		-- El cliente dice t = llegada, pero en el servidor apenas ha pasado 1 s.
		falsy(FriesLogic.validCatch(fry, arrival, 1, Fries, LATENCY))
	end)

	test("rechaza atrapadas que llegan tarde al servidor (no se pueden mandar todas al final)", function()
		local fry = { lane = 1, appearAt = 1, burnt = false }
		local arrival = FriesLogic.arrival(fry, Fries)
		-- t correcto pero recibido 10 s después.
		falsy(FriesLogic.validCatch(fry, arrival, arrival + 10, Fries, LATENCY))
		-- Recibido a tiempo, pero el t del cliente se aleja del reloj del servidor más de MaxReportLag.
		local tolerant = table.clone(Fries)
		tolerant.CatchWindow = 5
		falsy(FriesLogic.validCatch(fry, arrival - 2, arrival, tolerant, LATENCY))
	end)

	test("precisión: las quemadas restan y se limita a [0, 1]", function()
		local fries = {
			{ lane = 1, appearAt = 1, burnt = false },
			{ lane = 2, appearAt = 2, burnt = false },
			{ lane = 3, appearAt = 3, burnt = true },
			{ lane = 1, appearAt = 4, burnt = false },
		}
		local perfect = FriesLogic.score(fries, { [1] = true, [2] = true, [4] = true })
		equal(perfect.accuracy, 1)
		local withBurnt = FriesLogic.score(fries, { [1] = true, [2] = true, [3] = true })
		equal(withBurnt.good, 2)
		equal(withBurnt.burnt, 1)
		truthy(math.abs(withBurnt.accuracy - 1 / 3) < 1e-9)
		equal(FriesLogic.score(fries, { [3] = true }).accuracy, 0)
	end)

	test("pago = base × precisión y 0 por debajo del mínimo", function()
		equal(FriesLogic.pay(60, 1, Fries.MinAccuracy), 60)
		equal(FriesLogic.pay(60, 0.85, Fries.MinAccuracy), 51)
		equal(FriesLogic.pay(60, Fries.MinAccuracy - 0.01, Fries.MinAccuracy), 0)
	end)

	test("la duración cubre la última papa más el margen", function()
		local fries = FriesLogic.generate(Fries, seeded(3))
		local last = fries[#fries]
		equal(FriesLogic.duration(fries, Fries), FriesLogic.arrival(last, Fries) + Fries.EndGrace)
	end)
end)

TestUtil.describe("JobRules", function()
	test("tiempo mínimo de trayecto", function()
		equal(JobRules.minTravelTime(96, 16, 1.2), 5)
		equal(JobRules.minTravelTime(10, 0, 1.2), math.huge)
	end)

	test("pulsación mantenida: sin inicio o demasiado corta no vale", function()
		falsy(JobRules.validHold(nil, 10, 2, 0.3))
		falsy(JobRules.validHold(10, 11, 2, 0.3))
		truthy(JobRules.validHold(10, 11.8, 2, 0.3))
	end)

	test("pulsación: soltar y disparar Triggered mucho después no vale", function()
		-- Empieza en 10, suelta en 10.5 y el Triggered llega en 13 (fireproximityprompt).
		falsy(JobRules.validHold(10, 13, 2, 0.3, 10.5))
		-- Suelta justo al completar (orden de eventos de Roblox): vale.
		truthy(JobRules.validHold(10, 12.05, 2, 0.3, 12))
		-- Un HoldEnded de una pulsación anterior no cuenta.
		truthy(JobRules.validHold(10, 12, 2, 0.3, 9))
	end)

	test("pickDistinct devuelve índices distintos y válidos", function()
		local picked = JobRules.pickDistinct(8, 5, seeded(11))
		equal(#picked, 5)
		local seen: { [number]: boolean } = {}
		for _, index in picked do
			truthy(index >= 1 and index <= 8)
			falsy(seen[index], "repetido")
			seen[index] = true
		end
		equal(#JobRules.pickDistinct(3, 5, seeded(1)), 3)
	end)

	test("pago de casa: bonus solo completa y a tiempo", function()
		local rules = Jobs.HouseCleaning
		local full = JobRules.housePay(5, 5, true, rules.SpotPay, rules.CompletionBonus)
		equal(full, 5 * rules.SpotPay + rules.CompletionBonus)
		equal(JobRules.housePay(5, 5, false, rules.SpotPay, rules.CompletionBonus), 5 * rules.SpotPay)
		equal(JobRules.housePay(3, 5, true, rules.SpotPay, rules.CompletionBonus), 3 * rules.SpotPay)
	end)
end)

TestUtil.describe("Jobs config", function()
	test("una casa completa paga lo que asume el balance", function()
		local rules = Jobs.HouseCleaning
		equal(rules.SpotsPerHouse * rules.SpotPay + rules.CompletionBonus, Jobs.Balance.HouseCleaning.payPerTask)
	end)

	test("cada casa tiene manchas suficientes para asignar", function()
		truthy(#JobSiteLayout.spotOffsets(MapConfig) >= Jobs.HouseCleaning.SpotsPerHouse)
	end)

	test("las tareas duran al menos lo que tarda la pulsación", function()
		truthy(Jobs.Balance.Gardening.estimatedTaskSeconds >= Jobs.Gardening.HoldSeconds)
		local houseHold = Jobs.HouseCleaning.SpotsPerHouse * Jobs.HouseCleaning.HoldSeconds
		truthy(Jobs.Balance.HouseCleaning.estimatedTaskSeconds >= houseHold)
		truthy(Jobs.HouseCleaning.TimeLimit >= houseHold)
	end)

	test("el tope de cada trabajo cabe en el tope global de la fuente Job", function()
		local total = 0
		for jobId, balance in Jobs.Balance do
			truthy(balance.hourlyCap > 0 and balance.hourlyCap <= Economy.HourlyCaps.Job, jobId)
			total += balance.hourlyCap
		end
		-- Con los 4 trabajos a tope no se supera el global (el global no recorta a ninguno).
		truthy(total <= Economy.HourlyCaps.Job, `{total} > {Economy.HourlyCaps.Job}`)
	end)

	test("el tiempo estimado de las papas cubre turno + cooldown", function()
		local fries = FriesLogic.generate(Fries, seeded(5))
		local minimum = FriesLogic.duration(fries, Fries) + Minigames.Session.Cooldowns.Fries
		truthy(Jobs.Balance.FastFood.estimatedTaskSeconds >= minimum, `{minimum}`)
	end)
end)

TestUtil.describe("JobSiteLayout", function()
	test("el layout de los locales es válido", function()
		local errors = JobSiteLayout.validate(MapConfig)
		equal(#errors, 0, table.concat(errors, "; "))
	end)

	test("detecta puntos de obra demasiado cerca", function()
		local copy = table.clone(MapConfig) :: any
		copy.Construction = table.clone(MapConfig.Construction)
		copy.Construction.dropoffs = { { x = -45, z = -35 } }
		truthy(#JobSiteLayout.validate(copy) > 0)
	end)

	test("detecta casas solapadas", function()
		local copy = table.clone(MapConfig) :: any
		copy.HouseCleaning = table.clone(MapConfig.HouseCleaning)
		copy.HouseCleaning.houses = { { x = -50, z = -12 }, { x = -30, z = -12 }, { x = 50, z = -12 } }
		truthy(#JobSiteLayout.validate(copy) > 0)
	end)

	test("detecta un parche que se sale del parque", function()
		local copy = table.clone(MapConfig) :: any
		copy.Gardening = table.clone(MapConfig.Gardening)
		copy.Gardening.patchGrid = table.clone(MapConfig.Gardening.patchGrid)
		copy.Gardening.patchGrid.spacing = { x = 40, z = 18 }
		truthy(#JobSiteLayout.validate(copy) > 0)
	end)

	test("hay parches y puntos suficientes para el contrato", function()
		truthy(#JobSiteLayout.patchOffsets(MapConfig) >= MapConfig.Contract.RequiredTags.GrassPatch)
		truthy(#MapConfig.Construction.pickups >= MapConfig.Contract.RequiredTags.MaterialPickup)
		truthy(#MapConfig.Construction.dropoffs >= MapConfig.Contract.RequiredTags.MaterialDropoff)
	end)

	test("el mapa completo cabe en el presupuesto de Parts", function()
		local total = LayoutMath.estimateParts(MapConfig)
			+ MapConfig.Contract.PlotCount * PlotLayout.partsPerPlot(MapConfig)
			+ JobSiteLayout.partsEstimate(MapConfig)
		truthy(total <= MapConfig.PartBudget, `{total} > {MapConfig.PartBudget}`)
	end)
end)
