--!strict
-- Reglas puras de PvP y reseteo (secciones 2.1 y 2.2 del diseño). Sin APIs de Roblox: lo usan
-- CombatService/ResetService y los tests de lune.

export type CombatConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Combat))
-- Lo que el reseteo toca de PlayerData (subconjunto estructural: PlayerData encaja).
export type Wipeable = {
	money: number,
	fame: number,
	rank: number,
	ownedClothes: { [string]: boolean },
	equippedClothes: { [string]: string },
	gpus: { { gpuType: string, slot: number } },
	studioUpgrades: { [string]: number },
	stats: { deaths: number, resets: number, kills: number, timePlayed: number },
}

export type Outcome = "FullReset" | "Keep"
-- Motivo, para logs y tests.
export type Why = "SafeZone" | "LowRank" | "AbuseCooldown" | "StreetDeath"

export type Hit = { attackerId: number, at: number }

local ResetRules = {}

-- 2.1: no hay daño PvP si atacante o víctima están en zona segura (ni con escudo de reaparición).
function ResetRules.canDamage(attackerSafe: boolean, victimSafe: boolean, victimShielded: boolean): boolean
	return not attackerSafe and not victimSafe and not victimShielded
end

-- Asesino: el autor del último golpe si fue hace ≤ `window` s.
function ResetRules.killer(lastHit: Hit?, now: number, window: number): number?
	if lastHit and now - lastHit.at <= window then
		return lastHit.attackerId
	end
	return nil
end

-- 2.2: reseteo total SOLO si muere en la calle con rango ≥ resetFromRank. Anti-abuso: si el mismo
-- asesino ya reseteó a esta víctima hace menos de `config.SameAttackerResetCooldown`, no se resetea.
function ResetRules.decide(
	inSafeZone: boolean,
	rank: number,
	resetFromRank: number,
	lastResetByKillerAt: number?,
	now: number,
	config: CombatConfig
): (Outcome, Why)
	if inSafeZone then
		return "Keep", "SafeZone"
	end
	if rank < resetFromRank then
		return "Keep", "LowRank"
	end
	if lastResetByKillerAt and now - lastResetByKillerAt < config.SameAttackerResetCooldown then
		return "Keep", "AbuseCooldown"
	end
	return "FullReset", "StreetDeath"
end

-- Aplica el reseteo total sobre los datos (mutador de DataService.update, sin yield): dinero, fama y
-- rango iniciales; sin ropa, GPUs ni mejoras. El inventario de consumibles y las estadísticas quedan.
function ResetRules.wipe(data: Wipeable, defaults: { money: number, fame: number, rank: number })
	data.money = defaults.money
	data.fame = defaults.fame
	data.rank = defaults.rank
	data.ownedClothes = {}
	data.equippedClothes = {}
	data.gpus = {}
	data.studioUpgrades = {}
	data.stats.resets += 1
end

-- ¿Cuenta salir del juego como muerte en la calle? (combat log)
function ResetRules.combatLogged(inSafeZone: boolean, lastHit: Hit?, now: number, window: number): boolean
	return not inSafeZone and lastHit ~= nil and now - lastHit.at <= window
end

return ResetRules
