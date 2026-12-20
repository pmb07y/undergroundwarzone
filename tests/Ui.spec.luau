--!strict
local TestUtil = require("./TestUtil")
local Gpus = require("../src/shared/Config/Gpus")
local Ranks = require("../src/shared/Config/Ranks")
local Theme = require("../src/shared/Config/Theme")
local Texts = require("../src/shared/Config/Texts")
local ShopConfig = require("../src/shared/Config/Shop")
local HudFormat = require("../src/shared/Ui/HudFormat")
local StudioSummary = require("../src/shared/Ui/StudioSummary")

local test, equal, truthy = TestUtil.test, TestUtil.equal, TestUtil.truthy

TestUtil.describe("HudFormat", function()
	test("números con separador de miles", function()
		equal(HudFormat.number(0), "0")
		equal(HudFormat.number(999), "999")
		equal(HudFormat.number(1000), "1.000")
		equal(HudFormat.number(1234567), "1.234.567")
		equal(HudFormat.number(-2500), "-2.500")
		equal(HudFormat.number(12.6), "13")
	end)

	test("valores con signo", function()
		equal(HudFormat.signed(12.34), "+12,3")
		equal(HudFormat.signed(-3), "-3,0")
		equal(HudFormat.signed(1500), "+1.500")
		equal(HudFormat.signed(-2500.4), "-2.500")
	end)

	test("progreso del rango entre umbrales y 1 en el máximo", function()
		local r2, r3 = Ranks.List[2].fameRequired, Ranks.List[3].fameRequired
		equal(HudFormat.rankFraction(2, r2, Ranks), 0)
		equal(HudFormat.rankFraction(2, (r2 + r3) / 2, Ranks), 0.5)
		equal(HudFormat.rankFraction(2, r3 * 10, Ranks), 1)
		equal(HudFormat.rankFraction(#Ranks.List, 0, Ranks), 1)
	end)

	test("posición del mundo al minimapa (norte arriba, centro en el medio)", function()
		local u, v = HudFormat.toMap(0, 0, 840, 480)
		equal(u, 0.5)
		equal(v, 0.5)
		u, v = HudFormat.toMap(-420, -240, 840, 480)
		equal(u, 0)
		equal(v, 0)
		u, v = HudFormat.toMap(9999, 9999, 840, 480)
		equal(u, 1)
		equal(v, 1)
	end)
end)

TestUtil.describe("StudioSummary", function()
	local zero = { income = 0, maintenance = 10, net = -10 }

	test("ordena el rack y marca las GPUs que el rango no usa", function()
		local data = { rank = 1, fame = 0, gpus = { { gpuType = "Pro", slot = 2 }, { gpuType = "Basic", slot = 1 } } }
		local summary = StudioSummary.build(data, Ranks, Gpus, zero)
		equal(summary.slots, Ranks.List[1].gpuSlots)
		equal(summary.rows[1].slot, 1)
		truthy(summary.rows[1].active)
		equal(summary.rows[2].active, Ranks.List[1].gpuSlots >= 2)
		equal(summary.endgame, "Pending")
		equal(summary.fameNeeded, Ranks.List[Ranks.EndgameRank].fameRequired)
	end)

	test("estado del endgame en el rango máximo", function()
		local data = { rank = Ranks.EndgameRank, fame = 99999, gpus = {} }
		equal(StudioSummary.build(data, Ranks, Gpus, { income = 100, maintenance = 50, net = 50 }).endgame, "Reached")
		equal(StudioSummary.build(data, Ranks, Gpus, zero).endgame, "NoMargin")
	end)
end)

TestUtil.describe("Tema y textos de la UI", function()
	test("hay color para cada tipo de notificación", function()
		for kind in Texts.Notifications.Titles do
			truthy(Theme.Colors[kind] ~= nil, kind)
		end
	end)

	test("cada mostrador tiene pestaña con nombre y cada trabajo su descripción", function()
		for _, shopId in ShopConfig.ShopIds do
			truthy(Texts.Shop.Names[shopId] ~= nil, shopId)
		end
		for jobId in Texts.Jobs.Names do
			truthy(Texts.JobPanel.Tasks[jobId] ~= nil, jobId)
		end
	end)
end)
