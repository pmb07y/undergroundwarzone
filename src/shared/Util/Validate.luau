--!strict
-- Validación de argumentos que llegan desde el cliente. Módulo puro para testearlo con lune.
-- Tipos admitidos: cualquier resultado de typeof(), más "unknown" (cualquier valor, incluido nil).

local Validate = {}

function Validate.isFiniteNumber(value: unknown): boolean
	-- NaN no es igual a sí mismo; los infinitos se descartan con math.huge.
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function Validate.isShortString(value: unknown, maxLength: number): boolean
	return type(value) == "string" and #value <= maxLength
end

-- Comprueba el número y el tipo de cada argumento. Rechaza argumentos de sobra.
function Validate.args(args: { unknown }, count: number, expected: { string }, maxStringLength: number): boolean
	if count > #expected then
		return false
	end
	for index, expectedType in expected do
		local value = args[index]
		if expectedType == "unknown" then
			continue
		end
		if typeof(value) ~= expectedType then
			return false
		end
		if expectedType == "number" and not Validate.isFiniteNumber(value) then
			return false
		end
		if expectedType == "string" and not Validate.isShortString(value, maxStringLength) then
			return false
		end
	end
	return true
end

return Validate
