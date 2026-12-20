--!strict
-- Tienda (Fase 8): se abre cuando el servidor lo pide (mostrador usado) con pestañas Ropa / Tech /
-- Bebidas. Se puede mirar cualquier catálogo, pero comprar exige estar junto a su mostrador (el
-- servidor lo valida igual); poner y quitar ropa comprada vale desde cualquier pestaña.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GpusConfig = require(Shared.Config.Gpus)
local ItemsConfig = require(Shared.Config.Items)
local ShopConfig = require(Shared.Config.Shop)
local Texts = require(Shared.Config.Texts)
local Theme = require(Shared.Config.Theme)
local UiConfig = require(Shared.Config.Ui)
local ShopRemotes = require(Shared.Shop.ShopRemotes)
local ShopRules = require(Shared.Shop.ShopRules)
local HudFormat = require(Shared.Ui.HudFormat)
local Widgets = require(script.Parent.Parent.Ui.Widgets)
local DataController = require(script.Parent.DataController)

local ShopController = {}

local Style = UiConfig.Shop

local requestRemote: RemoteEvent? = nil
local gui: ScreenGui? = nil
local openShop: string? = nil
-- Estado dibujado: solo se redibuja si cambia (no con cada tick de dinero).
local drawnSignature: string? = nil

local function send(action: string, arg: string)
	local remote = requestRemote
	if remote then
		remote:FireServer(action, arg)
	end
end

local function rootPart(): BasePart?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Distancia al mostrador más cercano de una tienda (o a cualquiera, con shopId nil).
local function counterDistance(shopId: string?): number
	local root = rootPart()
	local best = math.huge
	for _, counter in CollectionService:GetTagged("ShopCounter") do
		if root and counter:IsA("BasePart") and (shopId == nil or counter:GetAttribute("ShopId") == shopId) then
			best = math.min(best, (counter.Position - root.Position).Magnitude)
		end
	end
	return best
end

-- Qué botón muestra una fila: "Unequip", "Equip", "Buy:1" (activo), "Buy:0" o "Far" (otro mostrador).
local function rowAction(
	item: ShopRules.Item,
	data: ShopRules.Buyer & { equippedClothes: { [string]: string } }
): string
	if item.kind == "Clothing" and data.ownedClothes[item.id] then
		return if data.equippedClothes[item.slot :: string] == item.id then "Unequip" else "Equip"
	end
	if counterDistance(item.shopId) > ShopConfig.MaxCounterDistance then
		return "Far"
	end
	return if ShopRules.canBuy(data, item, GpusConfig, ItemsConfig) then "Buy:1" else "Buy:0"
end

local function signature(shopId: string): string
	local data = DataController.get()
	if not data then
		return shopId
	end
	local parts = { shopId }
	for _, item in ShopConfig.Items do
		if item.shopId == shopId then
			local count = if item.itemId then data.inventory[item.itemId] or 0 else 0
			table.insert(parts, `{item.id}={rowAction(item, data)}/{count}`)
		end
	end
	return table.concat(parts, ";")
end

-- Fila: nombre, precio/rango (y cuántos tienes) y el botón que toque.
local function row(list: Instance, item: ShopRules.Item, order: number)
	local data = DataController.get()
	local price, minRank = ShopRules.terms(item, GpusConfig)
	local frame = Widgets.panel(list, item.id, "PanelAlt")
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, 0, 0, Widgets.scale(Style.rowHeight))
	Widgets.padding(frame)
	local name = Widgets.label(
		frame,
		ShopRules.displayName(item, GpusConfig, ItemsConfig, Texts.Shop.Items, Texts.Shop.Quantity),
		"Text",
		Theme.Fonts.Title
	)
	name.Size = UDim2.fromScale(Style.textWidth, Style.nameHeight)
	local separator = Texts.Shop.Separator
	local details = string.format(Texts.Shop.Price, HudFormat.number(price))
		.. separator
		.. string.format(Texts.Shop.RankLabel, minRank)
	if data and item.kind == "Consumable" and item.itemId then
		details ..= separator .. string.format(Texts.Shop.InventoryLabel, data.inventory[item.itemId] or 0)
	end
	local info = Widgets.label(frame, details, "Muted", Theme.Fonts.Body, Theme.TextSize.Small)
	info.Position = UDim2.fromScale(0, Style.nameHeight)
	info.Size = UDim2.fromScale(Style.textWidth, 1 - Style.nameHeight)
	if not data then
		return
	end
	local action = rowAction(item, data)
	local label, color, onClick = Texts.Shop.Buy, "Accent", function()
		send(ShopRemotes.Actions.Buy, item.id)
	end
	if action == "Unequip" then
		label, onClick = Texts.Shop.Unequip, function()
			send(ShopRemotes.Actions.Unequip, item.slot :: string)
		end
	elseif action == "Equip" then
		label, onClick = Texts.Shop.Equip, function()
			send(ShopRemotes.Actions.Equip, item.id)
		end
	elseif action == "Far" or action == "Buy:0" then
		-- Desactivado: otro mostrador, o no llega el dinero/rango, o inventario lleno.
		label = if action == "Far" then Texts.Shop.GoToCounter else Texts.Shop.Buy
		color, onClick = "Disabled", function() end
	end
	local button = Widgets.button(frame, label, onClick, color)
	button.AutoButtonColor = color ~= "Disabled"
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.fromScale(1, 0.5)
	button.Size = UDim2.fromScale(Style.buttonWidth, 1)
	button.TextScaled = true
end

function ShopController.close()
	openShop = nil
	drawnSignature = nil
	local current = gui
	gui = nil
	if current then
		current:Destroy()
	end
end

local render: () -> ()

local function tabs(parent: Instance)
	local bar = Instance.new("Frame")
	bar.BackgroundTransparency = 1
	bar.Position = UDim2.fromOffset(0, Widgets.scale(Theme.ButtonHeight) + Theme.Padding)
	bar.Size = UDim2.new(1, 0, 0, Widgets.scale(Style.tabHeight))
	bar.Parent = parent
	Widgets.list(bar, true)
	for order, shopId in ShopConfig.ShopIds do
		local selected = shopId == openShop
		local tab = Widgets.button(bar, Texts.Shop.Names[shopId] or shopId, function()
			openShop = shopId
			render()
		end, if selected then "Accent" else "PanelAlt")
		tab.LayoutOrder = order
		tab.Size = UDim2.new(1 / #ShopConfig.ShopIds, -Theme.Padding, 1, 0)
	end
end

render = function()
	local shopId = openShop
	if not shopId then
		return
	end
	drawnSignature = signature(shopId)
	-- Se conserva el scroll al redibujar la misma pestaña (comprar, acercarse a un mostrador).
	local keepScroll = Vector2.zero
	local previous = gui
	if previous then
		local oldList = previous:FindFirstChild("List", true)
		if oldList and oldList:IsA("ScrollingFrame") and previous:GetAttribute("ShopId") == shopId then
			keepScroll = oldList.CanvasPosition
		end
		previous:Destroy()
	end
	local screen = Widgets.screen("Shop", Style.displayOrder)
	screen:SetAttribute("ShopId", shopId)
	gui = screen
	local panel = Widgets.panel(screen, "Panel")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(Style.panelSize.x, Style.panelSize.y)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(Style.maxSize.x, Style.maxSize.y)
	limit.Parent = panel
	Widgets.padding(panel)
	local title = Widgets.label(
		panel,
		string.format(Texts.Shop.Title, Texts.Shop.Names[shopId] or shopId),
		"Text",
		Theme.Fonts.Title,
		Theme.TextSize.Title
	)
	title.Size = UDim2.new(1 - Style.closeWidth, 0, 0, Widgets.scale(Theme.ButtonHeight))
	local closeButton = Widgets.button(panel, Texts.Shop.Close, ShopController.close, "PanelAlt")
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.fromScale(1, 0)
	closeButton.Size = UDim2.new(Style.closeWidth, 0, 0, Widgets.scale(Theme.ButtonHeight))
	tabs(panel)
	local top = Widgets.scale(Theme.ButtonHeight) + Widgets.scale(Style.tabHeight) + Theme.Padding * 2
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(0, top)
	list.Size = UDim2.new(1, 0, 1, -top)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = panel
	Widgets.list(list)
	for index, item in ShopConfig.Items do
		if item.shopId == shopId then
			row(list, item, index)
		end
	end
	task.defer(function()
		list.CanvasPosition = keepScroll
	end)
	if not previous then
		Widgets.focus(closeButton)
	end
end

function ShopController.init()
	requestRemote = ShopRemotes.request()
end

function ShopController.start()
	ShopRemotes.update().OnClientEvent:Connect(function(event: unknown, payload: unknown)
		if type(payload) ~= "table" then
			return
		end
		local shopId = (payload :: { [string]: unknown }).shopId
		if event == ShopRemotes.Events.Open and type(shopId) == "string" then
			openShop = shopId
			render()
		end
	end)
	-- Un cambio de datos solo redibuja si cambia lo que muestran las filas.
	DataController.changed.connect(function()
		local shopId = openShop
		if shopId and signature(shopId) ~= drawnSignature then
			render()
		end
	end)
	-- Se cierra al alejarse de la tienda o al morir; si no, se refresca (botones de "ve al mostrador").
	task.spawn(function()
		while true do
			task.wait(Style.closeCheckSeconds)
			local shopId = openShop
			if shopId then
				if not rootPart() or counterDistance(nil) > Style.closeDistance then
					ShopController.close()
				elseif signature(shopId) ~= drawnSignature then
					render()
				end
			end
		end
	end)
end

return ShopController
