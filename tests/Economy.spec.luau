--!strict
local TestUtil = require("./TestUtil")
local Ranks = require("../src/shared/Config/Ranks")
local Gpus = require("../src/shared/Config/Gpus")
local Data = require("../src/shared/Config/Data")
local Economy = require("../src/shared/Config/Economy")
local Jobs = require("../src/shared/Config/Jobs")
local Minigames = require("../src/shared/Config/Minigames")
local RankRules = require("../src/shared/Economy/RankRules")
local PassiveMath = require("../src/shared/Economy/PassiveMath")
local IncomeLedger = require("../src/shared/Economy/IncomeLedger")
local BalanceSim = require("../tools/BalanceSim")
local Targets = require("../tools/BalanceTargets")

local test, equal, truthy, falsy = TestUtil.test, TestUtil.equal, TestUtil.truthy, TestUtil.falsy

TestUtil.describe("RankRules", function()
	test("rango por fama", function()
		equal(RankRules.derive(0, 0, Ranks), 1)
		equal(RankRules.derive(Ranks.List[2].fameRequired, 0, Ranks), 2)
		equal(RankRules.derive(Ranks.List[2].fameRequired - 1, 0, Ranks), 1)
	end)

	test("los requisitos de GPUs frenan la subida", function()
		local fame = Ranks.List[5].fameRequired
		equal(RankRules.derive(fame, Ranks.List[5].gpusRequired - 1, Ranks), 4)
		equal(RankRules.derive(fame, Ranks.List[5].gpusRequired, Ranks), 5)
		equal(RankRules.derive(fame, 0, Ranks), 2, "sin GPUs no pasa del 2 (el 3 exige una)")
	end)

	test("no se saltan rangos", function()
		-- Fama de sobra pero sin cumplir el 3: se queda en el 2 aunque cumpla el 4 en fama.
		equal(RankRules.derive(1e9, 0, Ranks), 2)
	end)

	test("el rango no baja al perder requisitos", function()
		equal(RankRules.next(5, Ranks.List[5].fameRequired, 0, Ranks), 5)
		equal(RankRules.next(1, Ranks.List[3].fameRequired, 1, Ranks), 3)
	end)

	test("progreso hacia el siguiente rango", function()
		local progress = RankRules.progress(1, 100, 0, Ranks)
		equal(progress.nextRank, 2)
		equal(progress.fameNeeded, Ranks.List[2].fameRequired - 100)
		equal(RankRules.progress(5, 0, 0, Ranks).nextRank, nil)
	end)

	test("umbrales crecientes y rango de reseteo coherente", function()
		for index = 2, #Ranks.List do
			truthy(Ranks.List[index].fameRequired > Ranks.List[index - 1].fameRequired)
			truthy(Ranks.List[index].gpuSlots >= Ranks.List[index - 1].gpuSlots)
		end
		equal(#Ranks.List, Data.MaxRank)
		equal(Ranks.ResetFromRank, 4)
	end)
end)

TestUtil.describe("PassiveMath", function()
	test("sin GPUs: regalías menos mantenimiento del rango", function()
		local breakdown = PassiveMath.perMinute({}, 5, Ranks, Gpus)
		equal(breakdown.income, Ranks.List[5].royaltiesPerMinute)
		equal(breakdown.maintenance, Ranks.List[5].studioMaintenancePerMinute)
	end)

	test("solo cuentan las GPUs en slots del rango", function()
		local entries = { { gpuType = "Basic", slot = 1 }, { gpuType = "Basic", slot = 2 } }
		equal(PassiveMath.perMinute(entries, 1, Ranks, Gpus).activeGpus, 1)
		equal(PassiveMath.perMinute(entries, 2, Ranks, Gpus).activeGpus, 2)
	end)

	test("multiplicador del rango y bonificación sobre el ingreso", function()
		local entries = { { gpuType = "Basic", slot = 1 } }
		local basic = Gpus.get("Basic") :: Gpus.GpuType
		local breakdown = PassiveMath.perMinute(entries, 1, Ranks, Gpus, 0.5)
		equal(breakdown.gpuIncome, basic.incomePerMinute * Ranks.List[1].gpuOutputMultiplier)
		equal(breakdown.income, breakdown.gpuIncome * 1.5)
	end)

	test("GPUs en pausa no producen ni cuestan", function()
		local entries = { { gpuType = "Basic", slot = 1 } }
		local breakdown = PassiveMath.perMinute(entries, 1, Ranks, Gpus, 0, true)
		equal(breakdown.gpuIncome, 0)
		equal(breakdown.maintenance, Ranks.List[1].studioMaintenancePerMinute)
	end)

	test("tipos desconocidos se ignoran", function()
		equal(PassiveMath.perMinute({ { gpuType = "Fake", slot = 1 } }, 5, Ranks, Gpus).activeGpus, 0)
	end)
end)

TestUtil.describe("IncomeLedger", function()
	test("concede hasta el tope y luego nada", function()
		local ledger = IncomeLedger.new(3600, 60)
		equal(IncomeLedger.grant(ledger, "Job", 60, 100, 0), 60)
		equal(IncomeLedger.grant(ledger, "Job", 60, 100, 10), 40)
		equal(IncomeLedger.grant(ledger, "Job", 60, 100, 20), 0)
		equal(IncomeLedger.grant(ledger, "Minigame", 60, 100, 20), 60, "el tope es por fuente")
	end)

	test("la ventana es deslizante de una hora", function()
		local ledger = IncomeLedger.new(3600, 60)
		IncomeLedger.grant(ledger, "Job", 100, 100, 0)
		equal(IncomeLedger.grant(ledger, "Job", 10, 100, 3599), 0)
		equal(IncomeLedger.grant(ledger, "Job", 10, 100, 3600), 10)
	end)

	test("cantidades no positivas no cuentan", function()
		local ledger = IncomeLedger.new(3600, 60)
		equal(IncomeLedger.grant(ledger, "Job", -5, 100, 0), 0)
		equal(IncomeLedger.total(ledger, "Job", 0), 0)
	end)

	test("fuente del reason", function()
		equal(IncomeLedger.sourceOf("Job:FastFood"), "Job")
		equal(IncomeLedger.sourceOf("Admin"), "Admin")
	end)
end)

TestUtil.describe("Balance", function()
	test("la simulación cumple todos los objetivos", function()
		local configs =
			{ economy = Economy, data = Data, ranks = Ranks, gpus = Gpus, jobs = Jobs, minigames = Minigames }
		local result = BalanceSim.run(configs, Targets.SimulatedMinutes)
		for _, check in BalanceSim.checks(configs, result, Targets) do
			truthy(check.ok, `{check.name}: {check.detail}`)
		end
	end)

	test("los trabajos no superan su tope por hora al ritmo esperado", function()
		for _, id in Jobs.Ids do
			local job = Jobs.Balance[id]
			local perHour = job.payPerTask * job.expectedEfficiency * 3600 / job.estimatedTaskSeconds
			falsy(perHour > job.hourlyCap, id)
		end
	end)
end)

return nil
