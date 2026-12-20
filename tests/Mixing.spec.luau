--!strict
local TestUtil = require("./TestUtil")
local Minigames = require("../src/shared/Config/Minigames")
local Texts = require("../src/shared/Config/Texts")
local MixingLogic = require("../src/shared/Minigames/MixingLogic")

local test, equal, truthy, falsy = TestUtil.test, TestUtil.equal, TestUtil.truthy, TestUtil.falsy

local Mix = Minigames.Mixing

local function sequence(values: { number }): () -> number
	local index = 0
	return function()
		index += 1
		return values[(index - 1) % #values + 1]
	end
end

TestUtil.describe("MixingLogic: objetivos y posiciones", function()
	test("5 bandas, con nombre visible para cada una", function()
		equal(#MixingLogic.Bands, 5)
		equal(#Texts.Mixing.Bands, #MixingLogic.Bands)
	end)

	test("los objetivos caen en [TargetMin, TargetMax]", function()
		local targets = MixingLogic.targets(Mix, sequence({ 0, 0.5, 0.999 }))
		equal(#targets, 5)
		for _, target in targets do
			truthy(target >= Mix.TargetMin and target <= Mix.TargetMax)
		end
	end)

	test("solo se aceptan 5 números finitos en [0, 1]", function()
		truthy(MixingLogic.parsePositions({ 0, 0.2, 0.5, 0.8, 1 }) ~= nil)
		equal(MixingLogic.parsePositions({ 0, 0.2, 0.5, 0.8 }), nil)
		equal(MixingLogic.parsePositions({ 0, 0.2, 0.5, 0.8, 1, 0.3 }), nil)
		equal(MixingLogic.parsePositions({ 0, 0.2, 0.5, 0.8, 1.2 }), nil)
		equal(MixingLogic.parsePositions({ 0, 0.2, 0 / 0, 0.8, 1 }), nil)
		equal(MixingLogic.parsePositions({ 0, 0.2, "x", 0.8, 1 }), nil)
		equal(MixingLogic.parsePositions({ a = 1, b = 2, c = 3, d = 4, e = 5 }), nil)
		equal(MixingLogic.parsePositions("hola"), nil)
	end)
end)

TestUtil.describe("MixingLogic: calidad y feedback", function()
	local targets = { 0.2, 0.4, 0.5, 0.6, 0.8 }

	test("en el objetivo la calidad es 100 y lejos es 0", function()
		equal(MixingLogic.quality(targets, targets, Mix), 100)
		equal(MixingLogic.quality({ 1, 1, 1, 1, 1 }, { 0.2, 0.2, 0.2, 0.2, 0.2 }, Mix), 0)
	end)

	test("la calidad es la media lineal de las bandas", function()
		-- Una banda a mitad de ZeroScoreDistance (0,5) y el resto perfectas: (4 + 0,5) / 5 = 90.
		local positions = table.clone(targets)
		positions[1] += Mix.ZeroScoreDistance / 2
		equal(MixingLogic.rawQuality(positions, targets, Mix), 90)
	end)

	test("la calidad que se envía va en múltiplos de QualityStep", function()
		for step = 0, 40 do
			local positions = table.clone(targets)
			positions[3] = math.clamp(targets[3] + step / 100, 0, 1)
			equal(MixingLogic.quality(positions, targets, Mix) % Mix.QualityStep, 0)
		end
	end)

	test("cercanía agrupada en 3 niveles (sin distancias)", function()
		equal(MixingLogic.heat(0, Mix), "Hot")
		equal(MixingLogic.heat(Mix.HotDistance, Mix), "Hot")
		equal(MixingLogic.heat(Mix.HotDistance + 0.01, Mix), "Warm")
		equal(MixingLogic.heat(Mix.WarmDistance, Mix), "Warm")
		equal(MixingLogic.heat(Mix.WarmDistance + 0.01, Mix), "Cold")
		local feedback = MixingLogic.feedback(targets, targets, Mix)
		equal(feedback.quality, 100)
		equal(#feedback.heat, 5)
		-- El feedback solo lleva calidad y niveles: nunca los objetivos.
		local keys = {}
		for key in feedback :: any do
			table.insert(keys, key)
		end
		table.sort(keys)
		equal(table.concat(keys, ","), "heat,quality")
	end)

	test("feedback como mucho MaxUpdatesPerSecond", function()
		local gap = 1 / Mix.MaxUpdatesPerSecond
		equal(MixingLogic.feedbackWait(nil, 0, Mix), 0)
		equal(MixingLogic.feedbackWait(0, gap, Mix), 0)
		equal(MixingLogic.feedbackWait(0, gap / 2, Mix), gap / 2)
		truthy(Mix.MaxUpdatesPerSecond <= 5)
	end)

	test("sin tocar nada la calidad es baja y no se puede terminar", function()
		local start = {}
		for index = 1, 5 do
			start[index] = Mix.StartPosition
		end
		falsy(MixingLogic.allMoved(start, Mix.StartPosition))
		-- Peor caso: todos los objetivos en el mínimo posible (lo más cerca del inicio).
		local nearest = { Mix.TargetMin, Mix.TargetMin, Mix.TargetMin, Mix.TargetMin, Mix.TargetMin }
		truthy(MixingLogic.quality(start, nearest, Mix) < Mix.PassiveBonusQuality)
		-- En media (objetivos repartidos), casi nada.
		local spread = { Mix.TargetMin, 0.3, 0.5, 0.7, Mix.TargetMax }
		truthy(MixingLogic.quality(start, spread, Mix) <= 20)
		local moved = table.clone(start)
		for index = 1, 5 do
			moved[index] = 0.5
		end
		truthy(MixingLogic.allMoved(moved, Mix.StartPosition))
	end)
end)

TestUtil.describe("MixingLogic: recompensa", function()
	test("fama = base × calidad / 100 × buff", function()
		equal(MixingLogic.reward(100, Mix, 1).fame, Mix.BaseFame)
		equal(MixingLogic.reward(50, Mix, 1).fame, math.floor(Mix.BaseFame / 2))
		equal(MixingLogic.reward(80, Mix, 1.5).fame, math.floor(Mix.BaseFame * 0.8 * 1.5))
		equal(MixingLogic.reward(0, Mix, 1.5).fame, 0)
	end)

	test("bonificación pasiva solo desde el umbral", function()
		truthy(MixingLogic.reward(Mix.PassiveBonusQuality, Mix, 1).passiveBonus)
		falsy(MixingLogic.reward(Mix.PassiveBonusQuality - Mix.QualityStep, Mix, 1).passiveBonus)
	end)

	test("tope de mezclas recompensadas por hora con ventana deslizante", function()
		local history = {}
		for index = 1, Mix.MaxRewardedPerHour do
			truthy(MixingLogic.underHourlyCap(history, index, Mix))
			table.insert(history, index)
		end
		falsy(MixingLogic.underHourlyCap(history, Mix.MaxRewardedPerHour + 1, Mix))
		-- Pasada la ventana desde la primera, vuelve a caber una.
		truthy(MixingLogic.underHourlyCap(history, 1 + Mix.RewardWindowSeconds, Mix))
	end)

	test("tiempos de sesión coherentes", function()
		truthy(Mix.MinSeconds > 0 and Mix.MinSeconds < Mix.MaxSeconds)
		truthy(Mix.MaxSeconds <= Minigames.Session.MaxDuration)
		truthy(Mix.HotDistance < Mix.WarmDistance and Mix.WarmDistance < Mix.ZeroScoreDistance)
	end)
end)
