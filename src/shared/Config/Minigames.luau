--!strict
-- Parámetros del framework de minijuegos. Los de cada minijuego se añaden en su fase.

local Minigames = {
	Session = {
		-- Cooldown por defecto (s) entre sesiones del mismo tipo.
		DefaultCooldown = 5,
		-- Cooldowns específicos por tipo de minijuego (s).
		Cooldowns = {
			-- FastFood: turno de papas a la bolsa.
			Fries = 15,
		} :: { [string]: number },
		-- Tolerancia de latencia (s) al validar tiempos reportados por el cliente.
		LatencyTolerance = 0.3,
		-- Duración máxima (s): las sesiones colgadas se cierran solas.
		MaxDuration = 300,
		-- Frecuencia (s) con la que se revisan las sesiones caducadas.
		SweepInterval = 5,
	},
	-- Mezcla con EQ en el estudio (Fase 7). La fama de aquí la usa también la simulación de balance.
	Mixing = {
		-- Fama = BaseFame × quality / 100 (× buff de bebida si está activo).
		BaseFame = 45,
		-- Segundos entre mezclas.
		Cooldown = 180,
		-- Estimaciones para la simulación de balance.
		EstimatedDurationSeconds = 60,
		EstimatedQuality = 80,
		-- Bonificación de ingresos pasivos tras una buena mezcla (Fase 7): +PassiveBonus sobre el ingreso.
		PassiveBonus = 0.15,
		PassiveBonusMinutes = 10,
		PassiveBonusQuality = 80,
	},
}

return Minigames
