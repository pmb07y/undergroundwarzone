--!strict
-- Avisos del servidor y del propio cliente como tarjetas apiladas arriba a la derecha (Fase 8), con
-- el color de su tipo y título. Se van solas tras Ui.NotificationSeconds; como mucho Ui.Toasts.max.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Texts = require(Shared.Config.Texts)
local Theme = require(Shared.Config.Theme)
local UiConfig = require(Shared.Config.Ui)
local Notifications = require(Shared.Net.Notifications)
local Signal = require(Shared.Util.Signal)
local Widgets = require(script.Parent.Parent.Ui.Widgets)

local NotificationController = {}

NotificationController.received = Signal.new() :: Signal.Signal<Notifications.Payload>

local Toasts = UiConfig.Toasts
local container: Frame? = nil
local order = 0

local function ensureContainer(): Frame
	local existing = container
	if existing then
		return existing
	end
	local screen = Widgets.screen("Notifications", Toasts.displayOrder)
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(1, 0)
	frame.Position = UDim2.new(1, -Toasts.margin, 0, Toasts.margin)
	frame.Size = UDim2.new(0, Toasts.width, 1, -Toasts.margin * 2)
	frame.Parent = screen
	local layout = Widgets.list(frame, false, Toasts.gap)
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	container = frame
	return frame
end

local function toast(kind: Notifications.Kind, text: string)
	local parent = ensureContainer()
	order += 1
	local card = Widgets.panel(parent, "Toast")
	card.LayoutOrder = order
	card.Size = UDim2.fromScale(1, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	Widgets.padding(card)
	Widgets.list(card, false, Toasts.lineGap)
	-- El borde del panel toma el color del tipo de aviso.
	local stroke = card:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = Widgets.color(kind)
	end
	local title = Widgets.label(
		card,
		Texts.Notifications.Titles[kind] or Texts.Notifications.Titles.Info,
		kind,
		Theme.Fonts.Title
	)
	title.LayoutOrder = 1
	local body = Widgets.label(card, text)
	body.LayoutOrder = 2
	body.AutomaticSize = Enum.AutomaticSize.Y
	-- Demasiadas a la vez: se quita la más antigua.
	local cards: { Frame } = {}
	for _, child in parent:GetChildren() do
		if child:IsA("Frame") then
			table.insert(cards, child)
		end
	end
	if #cards > Toasts.max then
		table.sort(cards, function(a: Frame, b: Frame)
			return a.LayoutOrder < b.LayoutOrder
		end)
		cards[1]:Destroy()
	end
	task.delay(UiConfig.NotificationSeconds, function()
		if card.Parent then
			-- Se desvanece todo: fondo, borde y textos.
			local info = TweenInfo.new(Toasts.fadeSeconds)
			local fade = TweenService:Create(card, info, { BackgroundTransparency = 1 })
			for _, child in card:GetDescendants() do
				if child:IsA("TextLabel") then
					TweenService:Create(child, info, { TextTransparency = 1 }):Play()
				elseif child:IsA("UIStroke") then
					TweenService:Create(child, info, { Transparency = 1 }):Play()
				end
			end
			fade:Play()
			fade.Completed:Wait()
			card:Destroy()
		end
	end)
end

-- Aviso generado en el propio cliente (p. ej. un minijuego rechazado).
function NotificationController.show(kind: Notifications.Kind, text: string)
	NotificationController.received.fire({ kind = kind, text = text })
	toast(kind, text)
end

function NotificationController.init() end

function NotificationController.start()
	Notifications.remote().OnClientEvent:Connect(function(payload: unknown)
		local notification = Notifications.parse(payload)
		if notification then
			NotificationController.show(notification.kind, notification.text)
		end
	end)
end

return NotificationController
