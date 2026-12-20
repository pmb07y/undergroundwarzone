--!strict
-- Resumen puro del estudio para su panel (Fase 8): GPUs del rack (activas o no por rango), cuentas
-- de ingresos y mantenimiento y estado del endgame. Sin APIs de Roblox (tests con lune): las cuentas
-- (PassiveMath.perMinute) las hace quien llama y se pasan ya calculadas.

export type RanksConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Ranks))
export type GpusConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Gpus))
export type GpuEntry = { gpuType: string, slot: number }
export type Breakdown = { income: number, maintenance: number, net: number }
export type GpuRow = { slot: number, name: string, active: boolean }
export type Endgame = "Reached" | "NoMargin" | "Pending"
export type Summary = {
	slots: number,
	rows: { GpuRow },
	breakdown: Breakdown,
	endgame: Endgame,
	fameNeeded: number,
	gpusNeeded: number,
}

local StudioSummary = {}

function StudioSummary.build(
	data: { rank: number, fame: number, gpus: { GpuEntry } },
	ranks: RanksConfig,
	gpus: GpusConfig,
	breakdown: Breakdown
): Summary
	local rankInfo = ranks.List[data.rank] or ranks.List[1]
	local rows: { GpuRow } = {}
	for _, entry in data.gpus do
		local info = gpus.get(entry.gpuType)
		table.insert(rows, {
			slot = entry.slot,
			name = if info then info.displayName else entry.gpuType,
			active = entry.slot <= rankInfo.gpuSlots and info ~= nil,
		})
	end
	table.sort(rows, function(a: GpuRow, b: GpuRow)
		return a.slot < b.slot
	end)
	local endgame: Endgame = "Pending"
	local fameNeeded, gpusNeeded = 0, 0
	if data.rank >= ranks.EndgameRank then
		endgame = if breakdown.net > 0 then "Reached" else "NoMargin"
	else
		local target = ranks.List[ranks.EndgameRank]
		fameNeeded = math.max(0, target.fameRequired - data.fame)
		gpusNeeded = math.max(0, target.gpusRequired - #data.gpus)
	end
	return {
		slots = rankInfo.gpuSlots,
		rows = rows,
		breakdown = breakdown,
		endgame = endgame,
		fameNeeded = fameNeeded,
		gpusNeeded = gpusNeeded,
	}
end

return StudioSummary
