--!strict
-- Geometría pura de la tienda de la plaza: valida que mostradores, carteles y la LeanStation pública
-- caben en el solar sin solaparse, y estima sus Parts. La usan Shops.luau, MapBuilder y los tests.

export type LayoutInput = typeof(require(game.ReplicatedStorage.Shared.Config.MapLayoutConfig))

type Vec2 = { x: number, z: number }

local ShopLayout = {}

local function inside(offset: Vec2, size: Vec2, container: Vec2): boolean
	return math.abs(offset.x) + size.x / 2 <= container.x / 2 and math.abs(offset.z) + size.z / 2 <= container.z / 2
end

local function overlaps(a: Vec2, aSize: Vec2, b: Vec2, bSize: Vec2): boolean
	return math.abs(a.x - b.x) < (aSize.x + bSize.x) / 2 and math.abs(a.z - b.z) < (aSize.z + bSize.z) / 2
end

-- Posición local del cartel de un mostrador (detrás de él).
function ShopLayout.signOffset(input: LayoutInput, counterOffset: Vec2): Vec2
	local shops = input.Shops
	return { x = counterOffset.x, z = counterOffset.z - shops.counterSize.z / 2 - shops.signGap }
end

function ShopLayout.validate(input: LayoutInput): { string }
	local errors: { string } = {}
	local shops = input.Shops
	local lotSize = input.ShopLot.size
	local counterSize = { x = shops.counterSize.x, z = shops.counterSize.z }
	local signSize = { x = input.SignStyle.boardSize.x, z = input.SignStyle.boardSize.z }
	local lean = shops.leanStation
	local leanSize = { x = lean.size.x, z = lean.size.z }
	if not inside(lean.offset, leanSize, lotSize) then
		table.insert(errors, "Tienda: la LeanStation pública se sale del solar")
	end
	local seen: { [string]: boolean } = {}
	for index, counter in shops.counters do
		seen[counter.shopId] = true
		local sign = ShopLayout.signOffset(input, counter.offset)
		if not inside(counter.offset, counterSize, lotSize) then
			table.insert(errors, `Tienda: el mostrador {counter.shopId} se sale del solar`)
		end
		if not inside(sign, signSize, lotSize) then
			table.insert(errors, `Tienda: el cartel de {counter.shopId} se sale del solar`)
		end
		if overlaps(counter.offset, counterSize, lean.offset, leanSize) then
			table.insert(errors, `Tienda: el mostrador {counter.shopId} pisa la LeanStation`)
		end
		for other = index + 1, #shops.counters do
			local next = shops.counters[other]
			if overlaps(counter.offset, counterSize, next.offset, counterSize) then
				table.insert(errors, `Tienda: los mostradores {counter.shopId} y {next.shopId} se solapan`)
			end
		end
	end
	for _, shopId in input.Contract.ShopIds do
		if not seen[shopId] then
			table.insert(errors, `Tienda: falta el mostrador {shopId}`)
		end
	end
	return errors
end

-- Parts: por mostrador, mostrador + franja + cartel (poste + tablero); más la LeanStation.
function ShopLayout.partsEstimate(input: LayoutInput): number
	return #input.Shops.counters * 4 + 1
end

return ShopLayout
