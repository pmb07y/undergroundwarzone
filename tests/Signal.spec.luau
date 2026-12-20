--!strict
local TestUtil = require("./TestUtil")
local Signal = require("../src/shared/Util/Signal")

local test, equal, falsy = TestUtil.test, TestUtil.equal, TestUtil.falsy

TestUtil.describe("Signal", function()
	test("entrega argumentos y respeta el orden de conexión", function()
		local signal = Signal.new()
		local log = {}
		signal.connect(function(value: number)
			table.insert(log, `a{value}`)
		end)
		signal.connect(function(value: number)
			table.insert(log, `b{value}`)
		end)
		signal.fire(1)
		equal(table.concat(log, ","), "a1,b1")
	end)

	test("disconnect y once", function()
		local signal = Signal.new()
		local count = 0
		local connection = signal.connect(function()
			count += 1
		end)
		signal.once(function()
			count += 10
		end)
		signal.fire()
		connection.disconnect()
		falsy(connection.isConnected())
		signal.fire()
		equal(count, 11)
	end)
end)

return nil
