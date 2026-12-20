--!strict
-- Trabajos: pagos, fama, topes por hora y estimaciones de ritmo para la simulación de balance.
-- Los parámetros de cada mecánica (distancias, tiempos, cooldowns) se añaden en la Fase 4.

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
			payPerTask = 60,
			famePerTask = 5,
			estimatedTaskSeconds = 60,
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
			payPerTask = 56,
			famePerTask = 5,
			estimatedTaskSeconds = 70,
			expectedEfficiency = 1,
			hourlyCap = 4000,
		},
	} :: { [string]: JobBalance },
}

return Jobs
