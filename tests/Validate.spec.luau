--!strict
local TestUtil = require("./TestUtil")
local Validate = require("../src/shared/Util/Validate")

local test, truthy, falsy = TestUtil.test, TestUtil.truthy, TestUtil.falsy

TestUtil.describe("Validate", function()
	test("acepta tipos correctos", function()
		truthy(Validate.args({ "FastFood", 3 }, 2, { "string", "number" }, 64))
	end)

	test("rechaza tipos incorrectos", function()
		falsy(Validate.args({ 3, "FastFood" }, 2, { "string", "number" }, 64))
		falsy(Validate.args({ "FastFood" }, 1, { "string", "number" }, 64), "falta un argumento")
	end)

	test("rechaza argumentos de sobra", function()
		falsy(Validate.args({ "a", "b", "c" }, 3, { "string", "string" }, 64))
	end)

	test("rechaza NaN e infinitos", function()
		falsy(Validate.args({ 0 / 0 }, 1, { "number" }, 64))
		falsy(Validate.args({ math.huge }, 1, { "number" }, 64))
		falsy(Validate.args({ -math.huge }, 1, { "number" }, 64))
	end)

	test("rechaza cadenas demasiado largas", function()
		falsy(Validate.args({ string.rep("x", 65) }, 1, { "string" }, 64))
		truthy(Validate.args({ string.rep("x", 64) }, 1, { "string" }, 64))
	end)

	test("unknown acepta cualquier valor, incluido nil", function()
		truthy(Validate.args({ "a", nil }, 2, { "string", "unknown" }, 64))
		truthy(Validate.args({ "a", { 1, 2 } }, 2, { "string", "unknown" }, 64))
	end)
end)

return nil
