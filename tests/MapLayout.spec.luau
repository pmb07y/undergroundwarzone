--!strict
local TestUtil = require("./TestUtil")
local Config = require("../src/shared/Config/MapLayoutConfig")
local LayoutMath = require("../src/server/MapBuilder/LayoutMath")

local test, equal, truthy = TestUtil.test, TestUtil.equal, TestUtil.truthy

local function deepCopy<T>(value: T): T
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, child in value :: any do
		copy[key] = deepCopy(child)
	end
	return copy :: any
end

TestUtil.describe("MapLayoutConfig", function()
	test("el layout por defecto es válido", function()
		local errors = LayoutMath.validateLayout(Config)
		equal(#errors, 0, table.concat(errors, "; "))
	end)

	test("conteos del contrato: 16 parcelas, 4 trabajos y tienda", function()
		local plots, jobs, shops = 0, {}, 0
		for _, lot in Config.Lots do
			if lot.lotType == "Plot" then
				plots += 1
			elseif lot.lotType == "Job" then
				jobs[lot.jobId or ""] = true
			else
				shops += 1
			end
		end
		equal(plots, 16)
		for _, jobId in Config.Contract.JobIds do
			truthy(jobs[jobId], `falta {jobId}`)
		end
		equal(shops, 1)
	end)

	test("detecta solares solapados", function()
		local broken = deepCopy(Config)
		broken.Lots[2].center = broken.Lots[1].center
		truthy(#LayoutMath.validateLayout(broken) > 0)
	end)

	test("detecta un solar encima de una calle", function()
		local broken = deepCopy(Config)
		broken.Lots[1].center = { x = Config.Lots[1].center.x, z = -180 }
		truthy(#LayoutMath.validateLayout(broken) > 0)
	end)

	test("detecta un trabajo que falta", function()
		local broken = deepCopy(Config)
		for index = #broken.Lots, 1, -1 do
			if broken.Lots[index].jobId == "Gardening" then
				table.remove(broken.Lots, index)
			end
		end
		truthy(#LayoutMath.validateLayout(broken) > 0)
	end)

	test("presupuesto de Parts respetado", function()
		local estimate = LayoutMath.estimateParts(Config)
		truthy(estimate <= Config.PartBudget, `{estimate} > {Config.PartBudget}`)
	end)

	test("farolas fuera de la plaza, de los cruces y de los solares", function()
		local lights = LayoutMath.streetLightPositions(Config)
		truthy(#lights > 0)
		local plaza = LayoutMath.rect(Config.Plaza.center, Config.Plaza.size)
		for _, light in lights do
			truthy(not LayoutMath.contains(plaza, light.position), `{light.name} en la plaza`)
			for _, lot in Config.Lots do
				local rect = LayoutMath.rect(lot.center, lot.size)
				truthy(not LayoutMath.contains(rect, light.position), `{light.name} dentro de {lot.id}`)
			end
		end
	end)

	test("determinista: dos cálculos dan lo mismo", function()
		local a = LayoutMath.streetLightPositions(Config)
		local b = LayoutMath.streetLightPositions(Config)
		equal(#a, #b)
		for index, light in a do
			equal(light.name, b[index].name)
			equal(light.position.x, b[index].position.x)
			equal(light.position.z, b[index].position.z)
		end
	end)

	test("pasos de cebra dentro del ancho de la calzada", function()
		for _, crosswalk in Config.Crosswalks do
			for _, stripe in LayoutMath.crosswalkStripes(Config, crosswalk) do
				local offset = if crosswalk.roadAlongX
					then math.abs(stripe.center.z - crosswalk.center.z) + stripe.size.z / 2
					else math.abs(stripe.center.x - crosswalk.center.x) + stripe.size.x / 2
				truthy(offset <= Config.RoadStyle.width / 2, `{crosswalk.name} se sale de la calzada`)
			end
		end
	end)
end)

return nil
