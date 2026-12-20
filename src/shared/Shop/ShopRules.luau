--!strict
-- Reglas puras de la tienda: buscar artículos, precio y rango (GPUs desde Config/Gpus), y comprobar
-- si un jugador puede comprar o equipar. Sin APIs de Roblox: lo usan ShopService, la UI y los tests.

export type ShopConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Shop))
export type ItemsConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Items))
export type GpusConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Gpus))
export type Item = typeof(require(game.ReplicatedStorage.Shared.Config.Shop).Items[1])

-- Lo que hace falta del jugador para decidir (subconjunto de PlayerData).
export type Buyer = {
	money: number,
	rank: number,
	ownedClothes: { [string]: boolean },
	inventory: { [string]: number },
}

export type BuyError = "UnknownItem" | "Rank" | "Money" | "Owned" | "Full"

local ShopRules = {}

function ShopRules.find(shop: ShopConfig, itemId: string): Item?
	for _, item in shop.Items do
		if item.id == itemId then
			return item
		end
	end
	return nil
end

-- Precio y rango mínimo reales (las GPUs los toman de Config/Gpus).
function ShopRules.terms(item: Item, gpus: GpusConfig): (number, number)
	if item.kind == "Gpu" then
		for _, gpu in gpus.Types do
			if gpu.id == item.gpuType then
				return gpu.price, gpu.minRank
			end
		end
		return math.huge, math.huge
	end
	return item.price, item.minRank
end

-- Nombre visible: GPUs desde Config/Gpus, consumibles desde Config/Items (DisplayName × cantidad) y
-- ropa desde `clothingNames` (Texts.Shop.Items). Nunca el ID interno si hay nombre.
function ShopRules.displayName(
	item: Item,
	gpus: GpusConfig,
	items: ItemsConfig,
	clothingNames: { [string]: string },
	quantityFormat: string
): string
	if item.kind == "Gpu" then
		for _, gpu in gpus.Types do
			if gpu.id == item.gpuType then
				return gpu.displayName
			end
		end
	elseif item.kind == "Consumable" then
		local info = item.itemId and items[item.itemId]
		if info then
			return string.format(quantityFormat, info.DisplayName, item.quantity or 1)
		end
	elseif clothingNames[item.id] then
		return clothingNames[item.id]
	end
	return clothingNames.Unknown or item.id
end

-- ¿Puede comprarlo? El hueco libre del rack lo comprueba StudioService (necesita la parcela).
function ShopRules.canBuy(buyer: Buyer, item: Item?, gpus: GpusConfig, items: ItemsConfig): (boolean, BuyError?)
	if not item then
		return false, "UnknownItem"
	end
	local price, minRank = ShopRules.terms(item, gpus)
	if buyer.rank < minRank then
		return false, "Rank"
	end
	if item.kind == "Clothing" and buyer.ownedClothes[item.id] then
		return false, "Owned"
	end
	if item.kind == "Consumable" then
		local info = item.itemId and items[item.itemId]
		if not info then
			return false, "UnknownItem"
		end
		local have = buyer.inventory[item.itemId :: string] or 0
		if have + (item.quantity or 1) > info.MaxStack then
			return false, "Full"
		end
	end
	if buyer.money < price then
		return false, "Money"
	end
	return true, nil
end

-- ¿Puede equiparse esta prenda? Solo ropa que se posee.
function ShopRules.canEquip(buyer: Buyer, item: Item?): boolean
	return item ~= nil and item.kind == "Clothing" and item.slot ~= nil and buyer.ownedClothes[item.id] == true
end

return ShopRules
