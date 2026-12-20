--!strict
-- Zonas seguras: qué volúmenes (por tag) cuentan como zona segura y cada cuánto se recalcula
-- el atributo InSafeZone del jugador. El combate (Fase 6) lo lee para bloquear daño.

local Zones = {
	-- Segundos entre comprobaciones de la posición de cada jugador.
	CheckInterval = 0.5,
	-- Tags de las Parts (invisibles) que son zona segura: parcelas, locales de trabajo y zonas extra.
	SafeTags = { "PlotBounds", "JobZone", "SafeZone" },
	-- Atributo replicado en el Player.
	Attribute = "InSafeZone",
}

return Zones
