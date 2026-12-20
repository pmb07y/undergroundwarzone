--!strict
-- Límites de red. Un único sitio para ajustar el rate limit de todos los remotes.

export type BucketConfig = {
	capacity: number,
	refillPerSecond: number,
}

local Network = {
	RemotesFolderName = "Remotes",
	-- Evita que un cliente mande cadenas enormes a un handler.
	MaxStringLength = 64,
	ClientWaitTimeout = 30,
	RateLimits = {
		Default = { capacity = 10, refillPerSecond = 5 },
		Minigame = { capacity = 12, refillPerSecond = 6 },
		-- Tienda: compras y cambios de ropa (pocos por segundo).
		Shop = { capacity = 6, refillPerSecond = 2 },
	} :: { [string]: BucketConfig },
}

return Network
