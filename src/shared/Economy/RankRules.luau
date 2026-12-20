--!strict
-- Reglas de rango, puras (sin APIs de Roblox): las usan RankService, la UI y la simulación de balance.

export type RanksConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Ranks))

local RankRules = {}

-- Rango que corresponde a una fama y un número de GPUs colocadas: el más alto cuyos requisitos se
-- cumplen todos, sin saltarse rangos (si falla el 3, no se puede tener el 4).
function RankRules.derive(fame: number, gpuCount: number, config: RanksConfig): number
	local rank = 1
	for index, rankInfo in config.List do
		if index == 1 then
			continue
		end
		if fame >= rankInfo.fameRequired and gpuCount >= rankInfo.gpusRequired then
			rank = index
		else
			break
		end
	end
	return rank
end

-- El rango no baja por perder requisitos (p. ej. menos GPUs colocadas): solo el reseteo total lo baja.
function RankRules.next(currentRank: number, fame: number, gpuCount: number, config: RanksConfig): number
	return math.max(currentRank, RankRules.derive(fame, gpuCount, config))
end

export type Progress = {
	nextRank: number?,
	fameNeeded: number,
	gpusNeeded: number,
}

-- Lo que falta para el siguiente rango (para la UI).
function RankRules.progress(rank: number, fame: number, gpuCount: number, config: RanksConfig): Progress
	local nextInfo = config.List[rank + 1]
	if not nextInfo then
		return { nextRank = nil, fameNeeded = 0, gpusNeeded = 0 }
	end
	return {
		nextRank = rank + 1,
		fameNeeded = math.max(0, nextInfo.fameRequired - fame),
		gpusNeeded = math.max(0, nextInfo.gpusRequired - gpuCount),
	}
end

function RankRules.name(rank: number, config: RanksConfig): string
	local info = config.List[rank]
	return if info then info.name else "?"
end

return RankRules
