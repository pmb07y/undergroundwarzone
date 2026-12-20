--!strict
-- Catálogo de la tienda en el cliente: se abre cuando el servidor lo pide (mostrador usado), lista los
-- artículos de ese mostrador desde Config/Shop y envía intenciones (comprar, poner, quitar). El
-- servidor valida todo; aquí solo se muestra el estado según el snapshot de datos.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GpusConfig = require(Shared.Config.Gpus)
local ShopConfig = require(Shared.Config.Shop)
local Texts = require(Shared.Config.Texts)
local UiConfig = require(Shared.Config.Ui)
local ShopRemotes = require(Shared.Shop.ShopRemotes)
local ShopRules = require(Shared.Shop.ShopRules)
local DataController = require(script.Parent.DataController)

local ShopController = {}

local Style = UiConfig.Shop

local requestRemote: RemoteEvent? = nil
local gui: ScreenGui? = nil
local openShop: string? = nil

local function rgb(color: { r: number, g: number, b: number }): Color3
	return Color3.fromRGB(color.r, color.g, color.b)
end

local function send(action: string, arg: string)
	local remote = requestRemote
	if remote then
		remote:FireServer(action, arg)
	end
end

local function text(parent: Instance, value: string, position: UDim2, size: UDim2, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = position
	label.Size = size
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = color
	label.Text = value
	label.Parent = parent
	return label
end

local function button(parent: Instance, value: string, enabled: boolean, onClick: () -> ()): TextButton
	local widget = Instance.new("TextButton")
	widget.AnchorPoint = Vector2.new(1, 0.5)
	widget.Position = UDim2.new(1, -Style.padding, 0.5, 0)
	widget.Size = UDim2.new(Style.buttonWidth, 0, 1, -Style.padding * 2)
	widget.Font = Enum.Font.GothamBlack
	widget.TextScaled = true
	widget.TextColor3 = rgb(Style.textColor)
	widget.BackgroundColor3 = rgb(if enabled then Style.buttonColor else Style.disabledColor)
	widget.AutoButtonColor = enabled
	widget.Text = value
	widget.Parent = parent
	if enabled then
		widget.Activated:Connect(function()
			onClick()
		end)
	end
	return widget
end

-- Fila de un artículo: nombre, precio/rango y el botón que toque según el estado del jugador.
local function row(list: Instance, item: ShopRules.Item, order: number)
	local data = DataController.get()
	local price, minRank = ShopRules.terms(item, GpusConfig)
	local frame = Instance.new("Frame")
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, 0, 0, Style.rowHeight)
	frame.BackgroundColor3 = rgb(Style.rowColor)
	frame.Parent = list
	text(
		frame,
		item.displayName,
		UDim2.fromOffset(Style.padding, 0),
		UDim2.fromScale(Style.textWidth, Style.nameHeight),
		rgb(Style.textColor)
	)
	local details = string.format(Texts.Shop.Price, price) .. " · " .. string.format(Texts.Shop.RankLabel, minRank)
	if data and item.kind == "Consumable" and item.itemId then
		details ..= " · " .. string.format(Texts.Shop.InventoryLabel, data.inventory[item.itemId] or 0)
	end
	text(
		frame,
		details,
		UDim2.new(0, Style.padding, Style.nameHeight, 0),
		UDim2.fromScale(Style.textWidth, 1 - Style.nameHeight),
		rgb(Style.mutedColor)
	)
	if not data then
		return
	end
	if item.kind == "Clothing" and data.ownedClothes[item.id] then
		local slot = item.slot :: string
		if data.equippedClothes[slot] == item.id then
			button(frame, Texts.Shop.Unequip, true, function()
				send(ShopRemotes.Actions.Unequip, slot)
			end)
		else
			button(frame, Texts.Shop.Equip, true, function()
				send(ShopRemotes.Actions.Equip, item.id)
			end)
		end
		return
	end
	button(frame, Texts.Shop.Buy, data.money >= price and data.rank >= minRank, function()
		send(ShopRemotes.Actions.Buy, item.id)
	end)
end

function ShopController.close()
	openShop = nil
	local current = gui
	gui = nil
	if current then
		current:Destroy()
	end
end

local function render()
	local shopId = openShop
	if not shopId then
		return
	end
	if gui then
		gui:Destroy()
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "Shop"
	screen.ResetOnSpawn = false
	gui = screen
	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(Style.panelSize.x, Style.panelSize.y)
	panel.BackgroundColor3 = rgb(Style.panelColor)
	panel.Parent = screen
	local title = string.format(Texts.Shop.Title, Texts.Shop.Names[shopId] or shopId)
	text(
		panel,
		title,
		UDim2.fromOffset(Style.padding, Style.padding),
		UDim2.new(1 - Style.closeWidth, 0, 0, Style.titleHeight),
		rgb(Style.textColor)
	)
	local closeButton = button(panel, Texts.Shop.Close, true, ShopController.close)
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.new(1, -Style.padding, 0, Style.padding)
	closeButton.Size = UDim2.new(Style.closeWidth, 0, 0, Style.titleHeight)
	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(Style.padding, Style.titleHeight + Style.padding * 2)
	list.Size = UDim2.new(1, -Style.padding * 2, 1, -(Style.titleHeight + Style.padding * 3))
	list.BackgroundTransparency = 1
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, Style.padding)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	for index, item in ShopConfig.Items do
		if item.shopId == shopId then
			row(list, item, index)
		end
	end
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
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
	-- Cualquier cambio de datos (compra, ropa, dinero) redibuja la lista abierta.
	DataController.changed.connect(function()
		render()
	end)
	-- Cerrar al alejarse del mostrador o al morir.
	task.spawn(function()
		while true do
			task.wait(Style.closeCheckSeconds)
			local shopId = openShop
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if shopId and (not root or not root:IsA("BasePart")) then
				ShopController.close()
			elseif shopId and root and root:IsA("BasePart") then
				local near = false
				for _, counter in CollectionService:GetTagged("ShopCounter") do
					if counter:IsA("BasePart") and counter:GetAttribute("ShopId") == shopId then
						near = near or (counter.Position - root.Position).Magnitude <= Style.closeDistance
					end
				end
				if not near then
					ShopController.close()
				end
			end
		end
	end)
end

return ShopController
