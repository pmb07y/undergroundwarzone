--!strict
-- Catálogo de la tienda de la plaza. Cada artículo pertenece a un mostrador (ShopId) y tiene precio y
-- rango mínimo. Las GPUs toman precio y rango de Config/Gpus (una sola fuente de verdad).
-- Ropa: IDs de accesorios/prendas del catálogo de Roblox, aplicados con HumanoidDescription. Son de
-- ejemplo y debe revisarlos el equipo (D-056); un ID inválido no rompe nada, solo no se ve.

export type Slot = "Hat" | "Face" | "Neck" | "Shirt" | "Pants" | "TShirt"
export type Kind = "Clothing" | "Gpu" | "Consumable"

export type Item = {
	id: string,
	shopId: string,
	kind: Kind,
	displayName: string,
	-- Ropa y consumibles: precio y rango propios. GPUs: se ignoran (vienen de Config/Gpus).
	price: number,
	minRank: number,
	-- Ropa.
	slot: Slot?,
	assetId: number?,
	-- GPU.
	gpuType: string?,
	-- Consumible: ID de Config/Items y cantidad por compra.
	itemId: string?,
	quantity: number?,
}

local Shop = {
	ShopIds = { "Clothes", "Tech", "Drinks" },
	-- Distancia máxima (studs) al mostrador para comprar.
	MaxCounterDistance = 14,
	Items = {
		{
			id = "Headphones",
			shopId = "Clothes",
			kind = "Clothing",
			displayName = "Auriculares de estudio",
			price = 500,
			minRank = 1,
			slot = "Hat",
			assetId = 1235488,
		},
		{
			id = "SparkleFedora",
			shopId = "Clothes",
			kind = "Clothing",
			displayName = "Fedora brillante",
			price = 2500,
			minRank = 2,
			slot = "Hat",
			assetId = 1285307,
		},
		{
			id = "ValkyrieHelm",
			shopId = "Clothes",
			kind = "Clothing",
			displayName = "Casco de valquiria",
			price = 9000,
			minRank = 4,
			slot = "Hat",
			assetId = 1365767,
		},
		{
			id = "Dominus",
			shopId = "Clothes",
			kind = "Clothing",
			displayName = "Dominus de leyenda",
			price = 30000,
			minRank = 5,
			slot = "Hat",
			assetId = 21070012,
		},
		{
			id = "Gpu_Basic",
			shopId = "Tech",
			kind = "Gpu",
			displayName = "GPU Básica",
			price = 0,
			minRank = 0,
			gpuType = "Basic",
		},
		{
			id = "Gpu_Pro",
			shopId = "Tech",
			kind = "Gpu",
			displayName = "GPU Pro",
			price = 0,
			minRank = 0,
			gpuType = "Pro",
		},
		{
			id = "Gpu_Elite",
			shopId = "Tech",
			kind = "Gpu",
			displayName = "GPU Élite",
			price = 0,
			minRank = 0,
			gpuType = "Elite",
		},
		{
			id = "DoubleCup_1",
			shopId = "Drinks",
			kind = "Consumable",
			displayName = "Bebida Morada ×1",
			price = 150,
			minRank = 1,
			itemId = "DoubleCup",
			quantity = 1,
		},
		{
			id = "DoubleCup_3",
			shopId = "Drinks",
			kind = "Consumable",
			displayName = "Bebida Morada ×3",
			price = 400,
			minRank = 1,
			itemId = "DoubleCup",
			quantity = 3,
		},
	} :: { Item },
}

return Shop
