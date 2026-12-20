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
	-- Un tick nunca cobra más de este número de intervalos (p. ej. tras un parón del servidor).
	MaxTickIntervals = 2,
	-- Decimales con los que se muestra el neto por minuto en el atributo PassiveNetPerMinute.
	NetDisplayDecimals = 1,
	-- Rescate (Fase 9). Caer por debajo de esta altura (studs) devuelve al estudio sin morir.
	RescueHeight = -40,
	RescueCheckSeconds = 1,
	-- "Volver al estudio" (también el botón Reiniciar de Roblox): espera, cooldown y sin daño PvP en
	-- los últimos Combat.CombatLogSeconds (así no sirve para huir de una pelea).
	HomeDelaySeconds = 5,
	HomeCooldownSeconds = 120,
}

return Studio
