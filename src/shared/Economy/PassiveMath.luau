--!strict
-- Ingresos pasivos y mantenimiento, puros. Fórmula (por minuto):
--   ingreso = regalías del rango + Σ producción de GPUs activas × multiplicador del rango
--   mantenimiento = coste fijo del rango + Σ mantenimiento de GPUs activas
--   neto = ingreso − mantenimiento (+ bonificaciones temporales sobre el ingreso)
-- Solo cuentan las GPUs en slots que el rango permite usar.

export type RanksConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Ranks))
export type GpusConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Gpus))

export type GpuEntry = { gpuType: string, slot: number }

export type Breakdown = {
	royalties: number,
	gpuIncome: number,
	-- Ingreso total antes de mantenimiento (regalías + GPUs, con bonificación aplicada).
	income: number,
	maintenance: number,
	net: number,
	activeGpus: number,
}

local PassiveMath = {}

type GpuType = typeof((({} :: any) :: GpusConfig).Types[1])

local function gpuInfo(gpus: GpusConfig, id: string): GpuType?
	for _, gpuType in gpus.Types do
		if gpuType.id == id then
			return gpuType
		end
	end
	return nil
end

-- GPUs que cuentan: tipo conocido y slot dentro de los del rango.
function PassiveMath.activeGpus(entries: { GpuEntry }, rank: number, ranks: RanksConfig, gpus: GpusConfig): { GpuEntry }
	local rankInfo = ranks.List[rank] or ranks.List[1]
	local active = {}
	for _, entry in entries do
		if entry.slot <= rankInfo.gpuSlots and gpuInfo(gpus, entry.gpuType) then
			table.insert(active, entry)
		end
	end
	return active
end

-- `incomeBonus`: fracción extra sobre el ingreso (0.2 = +20 %), p. ej. por una buena mezcla.
-- `gpusPaused`: si el mantenimiento no se pudo pagar, las GPUs no producen ni cuestan.
function PassiveMath.perMinute(
	entries: { GpuEntry },
	rank: number,
	ranks: RanksConfig,
	gpus: GpusConfig,
	incomeBonus: number?,
	gpusPaused: boolean?
): Breakdown
	local rankInfo = ranks.List[rank] or ranks.List[1]
	local gpuIncome, upkeep, count = 0, 0, 0
	if not gpusPaused then
		for _, entry in PassiveMath.activeGpus(entries, rank, ranks, gpus) do
			local info = gpuInfo(gpus, entry.gpuType)
			if info then
				gpuIncome += info.incomePerMinute * rankInfo.gpuOutputMultiplier
				upkeep += info.upkeepPerMinute
				count += 1
			end
		end
	end
	local income = (rankInfo.royaltiesPerMinute + gpuIncome) * (1 + (incomeBonus or 0))
	local maintenance = rankInfo.studioMaintenancePerMinute + upkeep
	return {
		royalties = rankInfo.royaltiesPerMinute,
		gpuIncome = gpuIncome,
		income = income,
		maintenance = maintenance,
		net = income - maintenance,
		activeGpus = count,
	}
end

-- Mejor set posible para un rango: todos los slots con la GPU más productiva que permite el rango.
function PassiveMath.bestSetForRank(rank: number, ranks: RanksConfig, gpus: GpusConfig): { GpuEntry }
	local rankInfo = ranks.List[rank] or ranks.List[1]
	local best = nil
	for _, gpuType in gpus.Types do
		if gpuType.minRank <= rank then
			local net = gpuType.incomePerMinute * rankInfo.gpuOutputMultiplier - gpuType.upkeepPerMinute
			if not best or net > best.net then
				best = { id = gpuType.id, net = net }
			end
		end
	end
	local entries: { GpuEntry } = {}
	if best then
		for slot = 1, rankInfo.gpuSlots do
			table.insert(entries, { gpuType = best.id, slot = slot })
		end
	end
	return entries
end

-- Convierte un set { id = cantidad } en entradas con slots consecutivos.
function PassiveMath.entriesFromSet(set: { [string]: number }): { GpuEntry }
	local ids = {}
	for id in set do
		table.insert(ids, id)
	end
	table.sort(ids)
	local entries: { GpuEntry } = {}
	for _, id in ids do
		for _ = 1, set[id] do
			table.insert(entries, { gpuType = id, slot = #entries + 1 })
		end
	end
	return entries
end

return PassiveMath
