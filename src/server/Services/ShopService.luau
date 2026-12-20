--!strict
-- Tienda de la plaza: los mostradores (ShopCounter + ShopId) abren el catálogo en el cliente; el
-- cliente pide comprar/equipar y el servidor valida artículo, mostrador cercano, rango, saldo,
-- propiedad y hueco, y compra de forma transaccional (EconomyService.purchase).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GpusConfig = require(Shared.Config.Gpus)
local ItemsConfig = require(Shared.Config.Items)
local ShopConfig = require(Shared.Config.Shop)
local Texts = require(Shared.Config.Texts)
local Net = require(Shared.Net.Net)
local ShopRemotes = require(Shared.Shop.ShopRemotes)
local ShopRules = require(Shared.Shop.ShopRules)
local Wardrobe = require(Shared.Shop.Wardrobe)
local CharacterUtil = require(script.Parent.Parent.Util.CharacterUtil)
local AvatarService = require(script.Parent.AvatarService)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local NotifyService = require(script.Parent.NotifyService)
local StudioService = require(script.Parent.StudioService)

local ShopService = {}

local counters: { [string]: { BasePart } } = {}
local updateRemote: RemoteEvent? = nil

local function send(player: Player, event: string, payload: { [string]: unknown })
	local remote = updateRemote
	if remote and player.Parent ~= nil then
		remote:FireClient(player, event, payload)
	end
end

local function fail(player: Player, itemId: string?, reason: string, rank: number?)
	local message = Texts.Shop.Errors[reason] or Texts.Shop.Errors.Failed
	NotifyService.send(player, "Warning", if rank then string.format(message, rank) else message)
	send(player, ShopRemotes.Events.Result, { ok = false, itemId = itemId, reason = reason })
end

local function nearCounter(player: Player, shopId: string): boolean
	local counter = CharacterUtil.nearest(player, counters[shopId] or {})
	return counter ~= nil and CharacterUtil.distanceTo(player, counter) <= ShopConfig.MaxCounterDistance
end

-- Entrega sin yield con un único DataService.update (requisito de EconomyService.purchase).
local function deliverer(player: Player, item: ShopRules.Item): () -> boolean
	if item.kind == "Gpu" then
		return function()
			return StudioService.placeGpu(player, item.gpuType :: string) ~= nil
		end
	elseif item.kind == "Clothing" then
		return function()
			return DataService.update(player, function(data)
				data.ownedClothes[item.id] = true
				data.equippedClothes[item.slot :: string] = item.id
			end)
		end
	end
	return function()
		local itemId, quantity = item.itemId :: string, item.quantity or 1
		return DataService.update(player, function(data)
			data.inventory[itemId] = (data.inventory[itemId] or 0) + quantity
		end)
	end
end

local function nameOf(item: ShopRules.Item): string
	return ShopRules.displayName(item, GpusConfig, ItemsConfig, Texts.Shop.Items, Texts.Shop.Quantity)
end

function ShopService.buy(player: Player, itemId: string): boolean
	local item = ShopRules.find(ShopConfig, itemId)
	local data = DataService.get(player)
	if not data then
		fail(player, itemId, "NotLoaded")
		return false
	end
	local price, minRank = if item then ShopRules.terms(item, GpusConfig) else math.huge, math.huge
	-- Artículo inexistente o GPU que falta en Config/Gpus (precio infinito).
	if not item or price == math.huge then
		fail(player, itemId, "UnknownItem")
		return false
	end
	if not nearCounter(player, item.shopId) then
		fail(player, itemId, "TooFar")
		return false
	end
	local ok, reason = ShopRules.canBuy(data, item, GpusConfig, ItemsConfig)
	if not ok then
		fail(player, itemId, reason or "Failed", if reason == "Rank" then minRank else nil)
		return false
	end
	if item.kind == "Gpu" then
		local slot, why = StudioService.canPlace(player, item.gpuType :: string)
		if not slot then
			fail(
				player,
				itemId,
				if why == "NoPlot"
					then "NoPlot"
					elseif why == "NoData" then "NotLoaded"
					elseif why == "RankTooLow" then "Rank"
					else "RackFull",
				minRank
			)
			return false
		end
	end
	if not EconomyService.purchase(player, price, `Shop:{item.id}`, deliverer(player, item)) then
		fail(player, itemId, "Failed")
		return false
	end
	if item.kind == "Clothing" then
		task.spawn(AvatarService.refresh, player)
	end
	-- La GPU ya avisa al colocarse (StudioService).
	if item.kind ~= "Gpu" then
		NotifyService.send(player, "Success", string.format(Texts.Shop.Bought, nameOf(item), price))
	end
	send(player, ShopRemotes.Events.Result, { ok = true, itemId = itemId })
	return true
end

function ShopService.equip(player: Player, itemId: string): boolean
	local item = ShopRules.find(ShopConfig, itemId)
	local data = DataService.get(player)
	if not item or not data or not ShopRules.canEquip(data, item) then
		fail(player, itemId, "NotOwned")
		return false
	end
	local changed = DataService.update(player, function(current)
		current.equippedClothes[item.slot :: string] = item.id
	end)
	if not changed then
		fail(player, itemId, "NotLoaded")
		return false
	end
	task.spawn(AvatarService.refresh, player)
	NotifyService.send(player, "Info", string.format(Texts.Shop.Equipped, nameOf(item)))
	send(player, ShopRemotes.Events.Result, { ok = true, itemId = itemId })
	return true
end

function ShopService.unequip(player: Player, slot: string): boolean
	if not Wardrobe.Slots[slot] then
		return false
	end
	local changed = DataService.update(player, function(data)
		data.equippedClothes[slot] = nil
	end)
	if not changed then
		fail(player, nil, "NotLoaded")
		return false
	end
	task.spawn(AvatarService.refresh, player)
	NotifyService.send(player, "Info", Texts.Shop.Unequipped)
	send(player, ShopRemotes.Events.Result, { ok = true })
	return true
end

function ShopService.init()
	updateRemote = ShopRemotes.update()
	ShopRemotes.request()
end

function ShopService.start()
	for _, counter in CollectionService:GetTagged("ShopCounter") do
		local shopId = counter:GetAttribute("ShopId")
		if not counter:IsA("BasePart") or type(shopId) ~= "string" then
			continue
		end
		counters[shopId] = counters[shopId] or {}
		table.insert(counters[shopId], counter)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = Texts.Shop.Open
		prompt.ObjectText = Texts.Shop.Names[shopId] or Texts.Shop.Open
		prompt.MaxActivationDistance = ShopConfig.MaxCounterDistance
		prompt.RequiresLineOfSight = false
		prompt.Parent = counter
		prompt.Triggered:Connect(function(player: Player)
			send(player, ShopRemotes.Events.Open, { shopId = shopId })
		end)
	end
	Net.onServerEvent(
		ShopRemotes.request(),
		{ bucket = "Shop", argTypes = { "string", "string" } },
		function(player, args)
			local action, arg = args[1] :: string, args[2] :: string
			if action == ShopRemotes.Actions.Buy then
				ShopService.buy(player, arg)
			elseif action == ShopRemotes.Actions.Equip then
				ShopService.equip(player, arg)
			elseif action == ShopRemotes.Actions.Unequip then
				ShopService.unequip(player, arg)
			end
		end
	)
end

return ShopService
