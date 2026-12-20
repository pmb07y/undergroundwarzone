--!strict
local TestUtil = require("./TestUtil")
local MapConfig = require("../src/shared/Config/MapLayoutConfig")
local Ranks = require("../src/shared/Config/Ranks")
local Gpus = require("../src/shared/Config/Gpus")
local LayoutMath = require("../src/server/MapBuilder/LayoutMath")
local PlotLayout = require("../src/server/MapBuilder/PlotLayout")
local GpuPlacement = require("../src/shared/Economy/GpuPlacement")
local UpkeepTick = require("../src/shared/Economy/UpkeepTick")

local test, equal, truthy = TestUtil.test, TestUtil.equal, TestUtil.truthy

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

TestUtil.describe("PlotLayout", function()
	test("detecta el respaldo del sofá dentro del muro", function()
		local copy = table.clone(MapConfig) :: any
		copy.PlotStudio = table.clone(MapConfig.PlotStudio)
		copy.PlotStudio.sofa = table.clone(MapConfig.PlotStudio.sofa)
		copy.PlotStudio.sofa.offset = { x = 21, z = 2 }
		truthy(#PlotLayout.validate(copy, 8) > 0)
	end)

	test("el estudio de la config es válido", function()
		local errors = PlotLayout.validate(MapConfig, Ranks.List[#Ranks.List].gpuSlots)
		equal(#errors, 0, table.concat(errors, "; "))
	end)

	test("el frente local apunta hacia la calle según facing", function()
		local north = PlotLayout.toWorld({ x = 10, z = 10 }, "N", { x = 0, z = 5 })
		truthy(near(north.x, 10) and near(north.z, 5))
		local south = PlotLayout.toWorld({ x = 10, z = 10 }, "S", { x = 0, z = 5 })
		truthy(near(south.z, 15))
		local east = PlotLayout.toWorld({ x = 0, z = 0 }, "E", { x = 0, z = 5 })
		truthy(near(east.x, 5))
	end)

	test("la derecha local es perpendicular al frente", function()
		for _, facing in { "N", "S", "E", "W" } do
			local forward, right = PlotLayout.axes(facing)
			truthy(near(forward.x * right.x + forward.z * right.z, 0), facing)
		end
	end)

	test("slots del rack: tantos como la config y centrados", function()
		local offsets = PlotLayout.slotOffsets(MapConfig)
		equal(#offsets, MapConfig.PlotStudio.gpuRack.slots)
		truthy(near(offsets[1].x + offsets[#offsets].x, 2 * MapConfig.PlotStudio.gpuRack.offset.x))
	end)

	test("detecta piezas fuera de los muros", function()
		local copy = table.clone(MapConfig) :: any
		copy.PlotStudio = table.clone(MapConfig.PlotStudio)
		copy.PlotStudio.leanStation = table.clone(MapConfig.PlotStudio.leanStation)
		copy.PlotStudio.leanStation.offset = { x = 40, z = 0 }
		truthy(#PlotLayout.validate(copy, 8) > 0)
	end)

	test("el mapa con parcelas cabe en el presupuesto de Parts", function()
		local total = LayoutMath.estimateParts(MapConfig)
			+ MapConfig.Contract.PlotCount * PlotLayout.partsPerPlot(MapConfig)
		truthy(total <= MapConfig.PartBudget, `{total} > {MapConfig.PartBudget}`)
	end)
end)

TestUtil.describe("GpuPlacement", function()
	test("coloca en el primer slot libre", function()
		equal(GpuPlacement.check({}, 1, "Basic", Ranks, Gpus), 1)
		equal(GpuPlacement.check({ { gpuType = "Basic", slot = 1 } }, 2, "Basic", Ranks, Gpus), 2)
	end)

	test("respeta los slots del rango", function()
		local slot, reason = GpuPlacement.check({ { gpuType = "Basic", slot = 1 } }, 1, "Basic", Ranks, Gpus)
		equal(slot, nil)
		equal(reason, "RackFull")
	end)

	test("rango mínimo y tipo desconocido", function()
		local _, low = GpuPlacement.check({}, 1, "Elite", Ranks, Gpus)
		equal(low, "RankTooLow")
		local _, unknown = GpuPlacement.check({}, 5, "Quantum", Ranks, Gpus)
		equal(unknown, "UnknownGpu")
	end)
end)

TestUtil.describe("UpkeepTick", function()
	test("neto positivo: se cobra el ingreso", function()
		local decision = UpkeepTick.decide(0, { net = 5 }, { net = -2 }, 1, 0)
		equal(decision.mode, "Active")
		equal(decision.whole, 5)
	end)

	test("neto negativo con saldo: se paga del saldo", function()
		local decision = UpkeepTick.decide(100, { net = -10 }, { net = -4 }, 1, 0)
		equal(decision.mode, "Active")
		equal(decision.whole, -10)
	end)

	test("sin saldo: GPUs en pausa y solo lo fijo", function()
		local decision = UpkeepTick.decide(3, { net = -10 }, { net = -4 }, 1, 0)
		equal(decision.mode, "Paused")
		equal(decision.whole, -4)
	end)

	test("decide con la cantidad redondeada (el resto no pausa de más)", function()
		-- −9,6 con −0,3 acumulado = −9,9 → se cobra −9 y el saldo 9 lo cubre.
		local decision = UpkeepTick.decide(9, { net = -9.6 }, { net = -4 }, 1, -0.3)
		equal(decision.mode, "Active")
		equal(decision.whole, -9)
	end)

	test("los decimales se acumulan entre ticks", function()
		local total, carry = 0, 0
		for _ = 1, 10 do
			local whole
			whole, carry = UpkeepTick.whole(0.3, carry)
			total += whole
		end
		equal(total, 3)
		local negative = UpkeepTick.whole(-1.5, 0)
		equal(negative, -1)
	end)
end)

return nil
