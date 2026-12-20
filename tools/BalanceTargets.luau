--!strict
-- Objetivos de balance (en minutos). Son metas de diseño, no números del juego: si se cambian,
-- anótalo en docs/DECISIONS.md.

return {
	FirstGpu = { 20, 40 },
	Rank4 = { 3 * 60, 4 * 60 },
	Rank5 = { 15 * 60, 20 * 60 },
	Rank3AfterReset = 60,
	EndgameMargin = 1.2,
	-- Neto pasivo máximo del rango 4 como fracción del ingreso por trabajo.
	Rank4PassiveShare = 0.6,
	-- Escenarios informativos (no son comprobaciones): fracción de mezclas que hace el jugador.
	MixShares = { 0.5, 0 },
	-- Duración de la simulación.
	SimulatedMinutes = 24 * 60,
}
