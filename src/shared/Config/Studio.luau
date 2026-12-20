--!strict
-- Estudio del jugador: parcela, GPUs colocadas y tick de ingresos pasivos / mantenimiento.

local Studio = {
	-- Intervalo (s) del tick de ingresos pasivos y mantenimiento.
	TickSeconds = 60,
	-- Altura (studs) sobre el Spawn de la parcela a la que se teletransporta al jugador.
	TeleportHeight = 3,
	-- Espera máxima (s) al HumanoidRootPart antes de teletransportar.
	CharacterWaitSeconds = 10,
	-- Al reaparecer, el jugador vuelve a su parcela (zona segura).
	RespawnAtPlot = true,
	-- Sin ganancias offline: los pasivos solo cuentan con el jugador conectado (D-041).
	OfflineEarnings = false,
}

return Studio
