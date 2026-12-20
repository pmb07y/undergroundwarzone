--!strict
-- Remotes de la tienda:
--   Request (cliente → servidor): (action, arg) — Buy itemId · Equip itemId · Unequip slot.
--   Update  (servidor → cliente): (event, payload) — Open { shopId } al usar un mostrador ·
--           Result { ok, itemId?, reason? } tras cada petición.

local Net = require(script.Parent.Parent.Net.Net)

local ShopRemotes = {
	Domain = "Shop",
	Actions = { Buy = "Buy", Equip = "Equip", Unequip = "Unequip" },
	Events = { Open = "Open", Result = "Result" },
}

function ShopRemotes.request(): RemoteEvent
	return Net.event(ShopRemotes.Domain, "Request")
end

function ShopRemotes.update(): RemoteEvent
	return Net.event(ShopRemotes.Domain, "Update")
end

return ShopRemotes
