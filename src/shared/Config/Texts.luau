--!strict
-- Textos visibles en español. Los IDs internos siguen en inglés.

local Texts = {
	Map = {
		CityName = "UNDERGROUND",
		CitySubtitle = "Zona de encuentro",
		PlotLot = "PARCELA %d",
		ComingSoon = "Próximamente",
		PlotFree = "Libre",
		PlotOwner = "Estudio de %s",
		ShopLot = "TIENDA",
		StreetPvp = "CALLE · PvP",
		SafeZone = "ZONA SEGURA",
		JobLots = {
			FastFood = "COMIDA RÁPIDA",
			Construction = "OBRA",
			Gardening = "JARDINERÍA",
			HouseCleaning = "LIMPIEZA DE CASAS",
		} :: { [string]: string },
	},
	Notifications = {
		Titles = {
			Info = "Aviso",
			Success = "¡Bien!",
			Warning = "Atención",
			Danger = "Peligro",
		} :: { [string]: string },
	},
	Studio = {
		NoPlot = "El servidor está lleno: no quedan parcelas libres. Tu estudio no está disponible en este servidor.",
		GpuPlaced = "%s colocada en el slot %d.",
		GpusPaused = "No llegas al mantenimiento del estudio: tus GPUs están en pausa (no se pierden).",
		GpusResumed = "Mantenimiento pagado: tus GPUs vuelven a producir.",
		PlotReset = "Tu estudio se ha vaciado. Tienes una parcela nueva.",
		PlotFreed = "¡Se ha liberado una parcela! Ya tienes estudio.",
	},
	Ranks = {
		RankUp = "¡Subes a rango %d: %s!",
	},
	-- Mensajes de expulsión del sistema de datos: explican qué pasa y qué hacer.
	Data = {
		Locked = "Tus datos siguen abiertos en otro servidor. Espera un momento y vuelve a entrar.",
		LoadFailed = "No se pudieron cargar tus datos. Vuelve a entrar en unos minutos; tu progreso está a salvo.",
		FutureVersion = "Este servidor está desactualizado. Vuelve a entrar para unirte a uno nuevo.",
		LockLost = "Tu partida se ha abierto en otro servidor. Vuelve a entrar.",
		ShuttingDown = "El servidor se está cerrando. Vuelve a entrar.",
	},
}

return Texts
