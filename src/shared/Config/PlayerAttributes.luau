--!strict
-- Nombres de los atributos que el servidor escribe en el Player y que la UI lee (Fase 8).
-- Los de dinero, fama, rango y zona están en DataRemotes.Attributes y Config/Zones.

return {
	GpusPaused = "GpusPaused",
	PassiveNet = "PassiveNetPerMinute",
	PassiveBonus = "PassiveBonus",
	PassiveBonusEndsAt = "PassiveBonusEndsAt",
	ActiveJob = "ActiveJob",
	-- Buffs: `Buff_<id>` (multiplicador) y `Buff_<id>_EndsAt` (hora del servidor).
	BuffPrefix = "Buff_",
	BuffEndsAtSuffix = "_EndsAt",
}
