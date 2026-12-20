--!strict
-- Tipos de GPU: precio, producción y mantenimiento por minuto y rango mínimo para comprarla.
-- La producción real se multiplica por Ranks.List[rango].gpuOutputMultiplier.

export type GpuType = {
	id: string,
	displayName: string,
	price: number,
	incomePerMinute: number,
	upkeepPerMinute: number,
	minRank: number,
	-- Aspecto del modelo generado por código (Fase 3).
	color: { r: number, g: number, b: number },
	glowColor: { r: number, g: number, b: number },
}

local Gpus = {
	Types = {
		{
			id = "Basic",
			displayName = "GPU Básica",
			price = 800,
			incomePerMinute = 10,
			upkeepPerMinute = 2,
			minRank = 1,
			color = { r = 60, g = 60, b = 70 },
			glowColor = { r = 80, g = 200, b = 255 },
		},
		{
			id = "Pro",
			displayName = "GPU Pro",
			price = 4000,
			incomePerMinute = 28,
			upkeepPerMinute = 6,
			minRank = 4,
			color = { r = 40, g = 40, b = 48 },
			glowColor = { r = 170, g = 60, b = 255 },
		},
		{
			id = "Elite",
			displayName = "GPU Élite",
			price = 15000,
			incomePerMinute = 70,
			upkeepPerMinute = 12,
			minRank = 4,
			color = { r = 20, g = 20, b = 24 },
			glowColor = { r = 255, g = 190, b = 40 },
		},
	} :: { GpuType },
	-- Set de GPUs del endgame para la comprobación de balance (id → cantidad).
	EndgameTargetSet = { Elite = 4, Pro = 2 } :: { [string]: number },
}

function Gpus.get(id: string): GpuType?
	for _, gpuType in Gpus.Types do
		if gpuType.id == id then
			return gpuType
		end
	end
	return nil
end

return Gpus
