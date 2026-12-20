--!strict
-- Trabajos: pagos, fama, topes por hora (Balance, usado también por la simulación) y parámetros de
-- cada mecánica (distancias, tiempos, cooldowns).

export type JobBalance = {
	-- Dinero por tarea completada (en FastFood: por turno con precisión 100 %).
	payPerTask: number,
	-- Entero: FameService redondea hacia abajo cada concesión.
	famePerTask: number,
	-- Segundos estimados por tarea, incluidos trayectos y cooldowns (solo para la simulación).
	estimatedTaskSeconds: number,
	-- Rendimiento medio esperado (precisión en FastFood; 1 en el resto).
	expectedEfficiency: number,
	-- Tope de dinero por hora en este trabajo (anti-granja).
	hourlyCap: number,
}

local Jobs = {
	Ids = { "FastFood", "Construction", "Gardening", "HouseCleaning" },
	Balance = {
		FastFood = {
			payPerTask = 50,
			famePerTask = 5,
			-- Turno de ~26 s (20 papas) + 15 s de cooldown + ir a la estación (ver test en Jobs.spec).
			estimatedTaskSeconds = 42,
			expectedEfficiency = 0.85,
			hourlyCap = 4000,
		},
		Construction = {
			payPerTask = 12,
			famePerTask = 1,
			estimatedTaskSeconds = 14,
			expectedEfficiency = 1,
			hourlyCap = 4000,
		},
		Gardening = {
			payPerTask = 8,
			famePerTask = 1,
			estimatedTaskSeconds = 10,
			expectedEfficiency = 1,
			hourlyCap = 4000,
		},
		HouseCleaning = {
			-- Casa completa: SpotsPerHouse × SpotPay + CompletionBonus.
			payPerTask = 56,
			famePerTask = 5,
			estimatedTaskSeconds = 70,
			expectedEfficiency = 1,
			hourlyCap = 4000,
		},
	} :: { [string]: JobBalance },

	Common = {
		-- Distancia máxima (studs) entre el personaje y el objetivo de una tarea.
		MaxTaskDistance = 14,
		-- Fuera de la JobZone más de esto (s) → fichaje de salida automático.
		ClockOutAfterOutsideSeconds = 10,
		-- Frecuencia (s) de la comprobación de zona.
		ZoneCheckInterval = 1,
		-- Cooldown global (s) entre dos tareas cualesquiera del mismo jugador.
		GlobalTaskCooldown = 0.5,
		-- Distancia de activación de los ProximityPrompt.
		PromptDistance = 10,
		-- Tolerancia (s) al medir pulsaciones mantenidas (latencia).
		HoldTolerance = 0.3,
	},

	FastFood = {
		-- Papas por turno, carriles y ritmo de aparición (s entre papas, con variación aleatoria).
		Fries = 20,
		Lanes = 3,
		SpawnInterval = 1.1,
		SpawnJitter = 0.3,
		-- Tiempo de caída (s) desde que aparece hasta llegar a la bolsa.
		FallTime = 2.2,
		-- Ventana (s) alrededor de la llegada en la que una atrapada es válida (más la latencia).
		CatchWindow = 0.35,
		BurntChance = 0.2,
		-- Precisión mínima para cobrar el turno.
		MinAccuracy = 0.4,
		-- Desfase máximo (s) entre el t que reporta el cliente y el reloj del servidor al recibirlo.
		MaxReportLag = 1,
		-- El cooldown entre turnos está en Config/Minigames.Session.Cooldowns.Fries (lo aplica el
		-- framework de minijuegos, que lee sus cooldowns de ahí; ver D-044).
		-- Margen (s) tras la última papa para terminar el turno.
		EndGrace = 1.5,
	},

	Construction = {
		-- Velocidad máxima esperada = WalkSpeed × este factor (anti teletransporte).
		SpeedFactor = 1.2,
		PickupCooldown = 2,
		-- Mientras se carga material, cada ZoneCheckInterval se mide el desplazamiento horizontal: más de
		-- WalkSpeed × SpeedFactor × intervalo + este margen (studs) es un teletransporte.
		TeleportSlack = 6,
	},

	Gardening = {
		HoldSeconds = 2,
		RegrowMin = 60,
		RegrowMax = 90,
	},

	HouseCleaning = {
		SpotsPerHouse = 5,
		HoldSeconds = 1.5,
		TimeLimit = 120,
		-- Pago por mancha y bonus por casa completa (payPerTask del balance = 5 × 6 + 26).
		SpotPay = 6,
		CompletionBonus = 26,
		-- Una casa no se vuelve a asignar hasta pasado este tiempo (s).
		HouseCooldown = 120,
	},
}

return Jobs
