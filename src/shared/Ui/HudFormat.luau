--!strict
-- Formatos y cálculos puros de la UI (Fase 8): números con separador de miles, signo, progreso del
-- rango y dirección de la brújula. Sin APIs de Roblox (tests con lune).

export type RanksConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Ranks))

local HudFormat = {}

-- 1234567 → "1.234.567" (enteros; los decimales se redondean).
function HudFormat.number(value: number): string
	local whole = math.round(math.abs(value))
	local text = tostring(whole)
	local formatted = text:reverse():gsub("(%d%d%d)", "%1."):reverse()
	if formatted:sub(1, 1) == "." then
		formatted = formatted:sub(2)
	end
	return if value < 0 and whole > 0 then "-" .. formatted else formatted
end

-- Con signo y coma decimal: "+12,5" / "-3,0"; desde 1000 sin decimales y con miles: "+1.500".
function HudFormat.signed(value: number): string
	local sign = if value < 0 then "-" else "+"
	if math.abs(value) >= 1000 then
		return sign .. HudFormat.number(math.abs(value))
	end
	return (string.format("%+.1f", value):gsub("%.", ","))
end

-- Fracción (0–1) de la fama entre el rango actual y el siguiente; 1 en el rango máximo.
function HudFormat.rankFraction(rank: number, fame: number, config: RanksConfig): number
	local current = config.List[rank]
	local nextInfo = config.List[rank + 1]
	if not current or not nextInfo then
		return 1
	end
	local span = nextInfo.fameRequired - current.fameRequired
	if span <= 0 then
		return 1
	end
	return math.clamp((fame - current.fameRequired) / span, 0, 1)
end

-- Posición (x, z) del mundo → posición relativa (0–1) dentro de un rectángulo centrado en el origen.
function HudFormat.toMap(x: number, z: number, sizeX: number, sizeZ: number): (number, number)
	return math.clamp(x / sizeX + 0.5, 0, 1), math.clamp(z / sizeZ + 0.5, 0, 1)
end

return HudFormat
