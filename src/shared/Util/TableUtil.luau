--!strict
-- Utilidades de tablas puras (sin APIs de Roblox) para testearlas con lune.

local TableUtil = {}

-- Copia profunda. No admite ciclos: los datos del jugador nunca los tienen.
function TableUtil.deepCopy<T>(value: T): T
	if type(value) ~= "table" then
		-- Valores simples se devuelven tal cual (el cast evita el tipo refinado por el if).
		return value :: any
	end
	local copy = {}
	for key, child in value :: any do
		copy[key] = TableUtil.deepCopy(child)
	end
	return (copy :: any) :: T
end

-- Congela una tabla y todas sus subtablas: el cliente recibe el snapshot como solo lectura.
function TableUtil.deepFreeze<T>(value: T): T
	if type(value) == "table" and not table.isfrozen(value :: any) then
		for _, child in value :: any do
			TableUtil.deepFreeze(child)
		end
		table.freeze(value :: any)
	end
	return value
end

function TableUtil.count(value: { [any]: any }): number
	local total = 0
	for _ in value do
		total += 1
	end
	return total
end

return TableUtil
