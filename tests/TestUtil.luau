--!strict
-- Mini framework de tests para lune: test(), expect y un informe final con código de salida.

local TestUtil = {}

type Case = { name: string, fn: () -> () }

local cases: { Case } = {}
local currentSuite = ""

function TestUtil.describe(suite: string, body: () -> ())
	currentSuite = suite
	body()
	currentSuite = ""
end

function TestUtil.test(name: string, fn: () -> ())
	table.insert(cases, { name = `{currentSuite} › {name}`, fn = fn })
end

function TestUtil.equal(actual: unknown, expected: unknown, message: string?)
	if actual ~= expected then
		error(`{message or "valores distintos"}: esperado {tostring(expected)}, obtenido {tostring(actual)}`, 2)
	end
end

function TestUtil.truthy(value: unknown, message: string?)
	if not value then
		error(message or "se esperaba un valor verdadero", 2)
	end
end

function TestUtil.falsy(value: unknown, message: string?)
	if value then
		error(message or "se esperaba un valor falso", 2)
	end
end

-- Ejecuta todos los casos y devuelve el número de fallos.
function TestUtil.run(): number
	local failed = 0
	for _, case in cases do
		local ok, err = pcall(case.fn)
		if ok then
			print(`  ok    {case.name}`)
		else
			failed += 1
			print(`  FALLO {case.name}\n        {err}`)
		end
	end
	print(`\n{#cases - failed}/{#cases} tests superados`)
	return failed
end

return TestUtil
