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
			-- Servir la bebida (Fase 5).
			DoubleCup = 20,
		} :: { [string]: number },
		-- Tolerancia de latencia (s) al validar tiempos reportados por el cliente.
		LatencyTolerance = 0.3,
		-- Duración máxima (s): las sesiones colgadas se cierran solas.
		MaxDuration = 300,
		-- Frecuencia (s) con la que se revisan las sesiones caducadas.
		SweepInterval = 5,
	},
	-- Servir el Double Cup en una LeanStation (Fase 5). Porcentajes de llenado 0–100.
	DoubleCup = {
		ItemId = "DoubleCup",
		-- Zona verde aleatoria por sesión: inicio y anchura (%).
		GreenStartMin = 55,
		GreenStartMax = 78,
		GreenWidthMin = 14,
		GreenWidthMax = 18,
		-- Velocidad de llenado aleatoria por sesión (% por segundo).
		SpeedMin = 28,
		SpeedMax = 40,
		-- "Bien" = a menos de este margen (%) de la zona verde.
		GoodMargin = 10,
		-- Segundos para empezar a servir tras abrir el minijuego (si no, se cierra sin gastar carga).
		StartTimeout = 15,
		-- Buff por resultado (Derrame no da buff). Multiplica la fama de las mezclas (Fase 7).
		BuffId = "StudioFame",
		Results = {
			Perfect = { multiplier = 1.5, minutes = 10 },
			Good = { multiplier = 1.25, minutes = 6 },
			Weak = { multiplier = 1.1, minutes = 3 },
		} :: { [string]: { multiplier: number, minutes: number } },
		-- Distancia máxima (studs) a la LeanStation para empezar.
		MaxStationDistance = 10,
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
		-- Tope de mezclas recompensadas en la última hora (anti-granja; con el cooldown caben ~15).
		MaxRewardedPerHour = 15,
		RewardWindowSeconds = 3600,
		-- "Terminar mezcla" solo tras este tiempo; pasada la duración máxima, se cierra sin recompensa.
		MinSeconds = 20,
		MaxSeconds = 150,
		-- Feedback al cliente: como mucho estos por segundo (el cliente envía al mismo ritmo; el servidor
		-- guarda siempre la última posición válida y agrupa el feedback que llegue antes de tiempo).
		MaxUpdatesPerSecond = 5,
		-- Objetivos secretos por banda, aleatorios en este rango (0–1), lejos de los extremos.
		TargetMin = 0.12,
		TargetMax = 0.88,
		-- Posición inicial de las palanquillas: abajo del todo, lejos de cualquier objetivo, para que
		-- terminar sin mezclar dé una calidad casi nula. Además hay que mover todas las bandas.
		StartPosition = 0,
		-- Puntuación por banda: 1 en el objetivo y 0 a esta distancia o más (lineal).
		ZeroScoreDistance = 0.4,
		-- Calidad redondeada a múltiplos de esto en el feedback y el resultado.
		QualityStep = 5,
		-- Cercanía por banda: "Hot" a ≤ HotDistance, "Warm" a ≤ WarmDistance, si no "Cold".
		HotDistance = 0.06,
		WarmDistance = 0.18,
		-- Distancia máxima (studs) a la mesa de mezclas propia.
		MaxDeskDistance = 12,
	},
}

return Minigames
