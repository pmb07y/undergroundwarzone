--!strict
-- Traduce la ropa equipada (hueco → ID de artículo) a propiedades de HumanoidDescription. Puro: el
-- servidor aplica el resultado sobre la descripción base del avatar del jugador.

-- Solo tipos (se borran al compilar): el módulo es puro y lune lo carga sin APIs de Roblox.
type ShopConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Shop))

-- Valores para HumanoidDescription: los accesorios van como cadena de IDs; las prendas, como número.
export type Overrides = {
	HatAccessory: string?,
	FaceAccessory: string?,
	NeckAccessory: string?,
	Shirt: number?,
	Pants: number?,
	GraphicTShirt: number?,
}

local Wardrobe = {}

-- Huecos de ropa válidos (los mismos que Config/Shop.Slot).
Wardrobe.Slots =
	{ Hat = true, Face = true, Neck = true, Shirt = true, Pants = true, TShirt = true } :: { [string]: boolean }

-- Propiedades que hay que sobrescribir. Ignora huecos o artículos desconocidos y prendas mal puestas.
function Wardrobe.overrides(equipped: { [string]: string }, shop: ShopConfig): Overrides
	local result: Overrides = {}
	for slot, itemId in equipped do
		local item = nil
		for _, candidate in shop.Items do
			if candidate.id == itemId then
				item = candidate
				break
			end
		end
		if not item or item.kind ~= "Clothing" or item.slot ~= slot or not item.assetId then
			continue
		end
		local assetId = item.assetId :: number
		if slot == "Hat" then
			result.HatAccessory = tostring(assetId)
		elseif slot == "Face" then
			result.FaceAccessory = tostring(assetId)
		elseif slot == "Neck" then
			result.NeckAccessory = tostring(assetId)
		elseif slot == "Shirt" then
			result.Shirt = assetId
		elseif slot == "Pants" then
			result.Pants = assetId
		elseif slot == "TShirt" then
			result.GraphicTShirt = assetId
		end
	end
	return result
end

return Wardrobe
