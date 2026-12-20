--!strict
-- Persistencia de datos del jugador: DataStore, session locking, autosave y valores iniciales.
-- Los valores iniciales son también los del reseteo total (Fase 6).

local Data = {
	-- Cambiar el nombre del store equivale a borrar los datos de todos: no tocar en producción.
	StoreName = "PlayerData",
	KeyPrefix = "Player_",

	-- Guardado periódico (s). Debe ser bastante menor que LockTimeout: cada guardado renueva el lock.
	AutosaveInterval = 120,
	-- Un lock sin renovar durante este tiempo (s) se considera de un servidor caído y se puede tomar.
	LockTimeout = 600,

	-- Intentos al cargar si otro servidor aún tiene el lock (p. ej. el jugador viene de otro servidor).
	LockRetries = 6,
	LockRetryDelay = 5,
	-- Reintentos de cada petición al DataStore ante errores de red o de cuota.
	RequestRetries = 4,
	RequestRetryDelay = 2,
	-- Espera máxima (s) a que termine el guardado de una sesión anterior del mismo jugador en este servidor.
	PendingReleaseTimeout = 30,
	-- Tiempo máximo (s) que BindToClose espera a los guardados al cerrar el servidor.
	ShutdownTimeout = 25,

	-- En Studio sin acceso a API (o con un place sin publicar) se usa un store en memoria: no persiste.
	UseMemoryStoreInStudio = true,

	-- Retraso (s) para agrupar varios cambios seguidos en un solo snapshot al cliente.
	SnapshotDebounce = 0.25,

	Defaults = {
		money = 0,
		fame = 0,
		rank = 1,
	},
	MinRank = 1,
	MaxRank = 5,
	-- Tope de entradas por colección al sanear (ropa, inventario, mejoras...), contra datos corruptos.
	MaxCollectionEntries = 500,
}

return Data
