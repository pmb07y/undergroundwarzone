--!strict
-- Combate cuerpo a cuerpo, reseteo por muerte y protecciones (Fase 6). Reglas exactas en la sección
-- 2.1/2.2 del diseño; aquí solo los números.

local Combat = {
	-- Golpe: daño, alcance (studs), cono frontal (producto escalar mínimo; 0.5 = ±60°) y cooldown (s).
	Damage = 20,
	Range = 7,
	ConeDot = 0.5,
	Cooldown = 0.6,
	-- Atribución del asesino: el último golpe PvP recibido en estos segundos.
	AttributionSeconds = 10,
	-- Escudo al reaparecer (s): no se recibe daño PvP. Atacar lo quita.
	RespawnShieldSeconds = 8,
	-- Combat log: salir del juego en la calle con daño PvP de hace menos de esto cuenta como muerte (el
	-- autor de ese golpe se atribuye como asesino con esta misma ventana).
	CombatLogSeconds = 15,
	-- Aviso "estás en la calle con rango alto": como mucho uno cada tantos segundos.
	StreetWarningCooldown = 60,
	-- Anti-abuso: el mismo atacante no puede volver a resetear a la misma víctima en este tiempo (s).
	SameAttackerResetCooldown = 1800,
	-- Atributos del Player.
	ShieldAttribute = "SpawnShieldUntil",
}

return Combat
