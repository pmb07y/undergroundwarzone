--!strict
-- Tipos compartidos del framework de minijuegos.

export type EndReason = "Completed" | "Cancelled" | "Timeout" | "Left" | "Died" | "Replaced"

-- Lo que el cliente puede saber de una sesión (nunca parámetros secretos del servidor).
export type PublicSession = {
	id: string,
	minigameType: string,
}

return {}
