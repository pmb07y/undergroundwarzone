--!strict
-- Rangos 1–5. El rango se deriva de la fama más requisitos opcionales (GPUs colocadas).
-- Cada rango fija también lo que pesa el estudio: regalías, slots del rack, rendimiento de las GPUs
-- y mantenimiento. Con rangos 1–3 los pasivos no cubren el mantenimiento (hay que trabajar); en el
-- rango 5 sí, con margen (endgame). tools/balance.luau lo comprueba.

export type Rank = {
	name: string,
	-- Fama total necesaria.
	fameRequired: number,
	-- GPUs colocadas necesarias (0 = sin requisito).
	gpusRequired: number,
	-- Ingreso pasivo por minuto solo por el rango.
	royaltiesPerMinute: number,
	-- Slots usables del rack de GPUs.
	gpuSlots: number,
	-- Multiplicador de la producción de las GPUs (más fama = más streams).
	gpuOutputMultiplier: number,
	-- Coste fijo del estudio por minuto (además del mantenimiento de cada GPU).
	studioMaintenancePerMinute: number,
}

local Ranks = {
	List = {
		{
			name = "Desconocido",
			fameRequired = 0,
			gpusRequired = 0,
			royaltiesPerMinute = 0,
			gpuSlots = 1,
			gpuOutputMultiplier = 0.5,
			studioMaintenancePerMinute = 8,
		},
		{
			name = "Promesa del barrio",
			fameRequired = 250,
			gpusRequired = 0,
			royaltiesPerMinute = 0,
			gpuSlots = 2,
			gpuOutputMultiplier = 0.6,
			studioMaintenancePerMinute = 12,
		},
		{
			name = "Artista local",
			fameRequired = 700,
			gpusRequired = 1,
			royaltiesPerMinute = 2,
			gpuSlots = 3,
			gpuOutputMultiplier = 0.7,
			studioMaintenancePerMinute = 22,
		},
		{
			name = "Artista reconocido",
			fameRequired = 2800,
			gpusRequired = 3,
			royaltiesPerMinute = 8,
			gpuSlots = 6,
			gpuOutputMultiplier = 0.85,
			studioMaintenancePerMinute = 32,
		},
		{
			name = "Cantante Consolidado",
			fameRequired = 14000,
			gpusRequired = 6,
			royaltiesPerMinute = 40,
			gpuSlots = 8,
			gpuOutputMultiplier = 1,
			studioMaintenancePerMinute = 45,
		},
	} :: { Rank },
	-- Rango desde el que una muerte en la calle provoca el reseteo total (sección 2.2).
	ResetFromRank = 4,
	EndgameRank = 5,
}

return Ranks
