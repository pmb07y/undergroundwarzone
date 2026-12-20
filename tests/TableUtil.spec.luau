--!strict
local TestUtil = require("./TestUtil")
local TableUtil = require("../src/shared/Util/TableUtil")

local test, equal, truthy = TestUtil.test, TestUtil.equal, TestUtil.truthy

TestUtil.describe("TableUtil", function()
	test("deepCopy no comparte subtablas", function()
		local original = { a = { b = 1 }, list = { 1, 2 } }
		local copy = TableUtil.deepCopy(original)
		copy.a.b = 2
		table.insert(copy.list, 3)
		equal(original.a.b, 1)
		equal(#original.list, 2)
	end)

	test("deepFreeze congela todos los niveles", function()
		local value = TableUtil.deepFreeze({ a = { b = 1 } })
		truthy(table.isfrozen(value))
		truthy(table.isfrozen(value.a))
		local ok = pcall(function()
			(value.a :: any).b = 2
		end)
		equal(ok, false)
	end)

	test("count cuenta claves de diccionario", function()
		equal(TableUtil.count({ a = 1, b = 2, [3] = true }), 3)
		equal(TableUtil.count({}), 0)
	end)
end)

return nil
