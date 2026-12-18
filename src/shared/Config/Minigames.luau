--!strict
-- Parámetros del framework de minijuegos. Los de cada minijuego se añaden en su fase.

local Minigames = {
	Session = {
		-- Cooldown por defecto (s) entre sesiones del mismo tipo.
		DefaultCooldown = 5,
		-- Cooldowns específicos por tipo de minijuego (s).
		Cooldowns = {} :: { [string]: number },
		-- Tolerancia de latencia (s) al validar tiempos reportados por el cliente.
		LatencyTolerance = 0.3,
		-- Duración máxima (s): las sesiones colgadas se cierran solas.
		MaxDuration = 300,
		-- Frecuencia (s) con la que se revisan las sesiones caducadas.
		SweepInterval = 5,
	},
}

return Minigames
