--!strict
-- Reglas puras para colocar una GPU en el rack: tipo válido, rango suficiente y slot libre dentro de
-- los que permite el rango. Las usan StudioService, la tienda (Fase 5) y los tests.

export type RanksConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Ranks))
export type GpusConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Gpus))
export type GpuEntry = { gpuType: string, slot: number }

export type Reason = "UnknownGpu" | "RankTooLow" | "RackFull"

local GpuPlacement = {}

-- Primer slot libre entre 1 y los slots del rango, o nil.
function GpuPlacement.freeSlot(entries: { GpuEntry }, rank: number, ranks: RanksConfig): number?
	local rankInfo = ranks.List[rank] or ranks.List[1]
	local used: { [number]: boolean } = {}
	for _, entry in entries do
		used[entry.slot] = true
	end
	for slot = 1, rankInfo.gpuSlots do
		if not used[slot] then
			return slot
		end
	end
	return nil
end

function GpuPlacement.check(
	entries: { GpuEntry },
	rank: number,
	gpuType: string,
	ranks: RanksConfig,
	gpus: GpusConfig
): (number?, Reason?)
	local info = nil
	for _, candidate in gpus.Types do
		if candidate.id == gpuType then
			info = candidate
			break
		end
	end
	if not info then
		return nil, "UnknownGpu"
	end
	if rank < info.minRank then
		return nil, "RankTooLow"
	end
	local slot = GpuPlacement.freeSlot(entries, rank, ranks)
	if not slot then
		return nil, "RackFull"
	end
	return slot, nil
end

return GpuPlacement
