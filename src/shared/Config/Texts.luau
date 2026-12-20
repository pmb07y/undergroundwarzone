--!strict
-- Textos visibles en español. Los IDs internos siguen en inglés.

local Texts = {
	Map = {
		CityName = "UNDERGROUND",
		CitySubtitle = "Zona de encuentro",
		PlotLot = "PARCELA %d",
		ComingSoon = "Próximamente",
		JobOpen = "Ficha en el bloque verde",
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
	Jobs = {
		Names = {
			FastFood = "Comida rápida",
			Construction = "Obra",
			Gardening = "Jardinería",
			HouseCleaning = "Limpieza de casas",
		} :: { [string]: string },
		-- El mismo prompt ficha la entrada o, si ya estás en ese trabajo, la salida.
		ClockIn = "Fichar entrada/salida",
		UnknownJob = "Trabajo",
		ClockedIn = "Has fichado en %s. ¡A trabajar!",
		ClockedOut = "Has fichado la salida de %s.",
		LeftZone = "Has salido del trabajo demasiado tiempo: fichaje de salida automático.",
		OtherJobActive = "Ya estás fichado en %s. Ficha la salida primero.",
		Paid = "+%d de dinero y +%d de fama (%s).",
		CapReached = "Has llegado al tope de ganancias por hora en %s. Prueba otro trabajo.",
		NotYourTask = "Esa no es tu tarea: busca la marcada en amarillo.",
		FriesStart = "Echar papas",
		FriesResult = "Precisión %d %%. %s",
		FriesLow = "Demasiados fallos: este turno no se paga.",
		Pickup = "Recoger material",
		Dropoff = "Entregar material",
		TooFast = "Demasiado rápido... ¿has tomado un atajo?",
		MaterialLost = "Se te ha caído el material.",
		Cut = "Cortar césped",
		Clean = "Limpiar",
		HouseAssigned = "Te toca la casa %d: limpia las %d manchas en %d s.",
		HouseDone = "¡Casa limpia! Bonus incluido.",
		HouseTimeout = "Se acabó el tiempo: cobras solo las manchas limpias.",
		NoHouseFree = "No hay casas libres ahora mismo. Espera un poco.",
		NoPatchFree = "Todo el césped está cortado. Espera a que vuelva a crecer.",
		FriesTitle = "¡PAPAS A LA BOLSA!",
		FriesHint = "Mueve la bolsa con A/D, flechas o tocando un carril. ¡Las quemadas no!",
		FriesPaid = "Precisión %d %% · +%d",
	},
	Minigames = {
		-- Motivos por los que el servidor rechaza empezar un minijuego.
		Rejected = {
			Busy = "Ya estás en otro minijuego.",
			Cooldown = "Espera un poco antes de repetir.",
			NoShift = "Primero ficha la entrada en este trabajo.",
			TooFar = "Acércate más.",
			UnknownMinigame = "Minijuego no disponible.",
			NotAllowed = "Ahora no puedes hacer esto.",
			Default = "No puedes empezar ahora.",
		} :: { [string]: string },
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
