--!strict
-- Ventana con título, botón de cerrar y cuerpo con scroll (Fase 8). Se abre y cierra sin destruirse;
-- `onOpen` sirve para redibujar el contenido justo antes de mostrarla.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Texts = require(Shared.Config.Texts)
local Theme = require(Shared.Config.Theme)
local UiConfig = require(Shared.Config.Ui)
local Widgets = require(script.Parent.Widgets)

export type Window = {
	body: ScrollingFrame,
	setTitle: (text: string) -> (),
	open: () -> (),
	close: () -> (),
	toggle: () -> (),
	isOpen: () -> boolean,
	-- Vacía el cuerpo (para volver a llenarlo).
	clear: () -> (),
}

local Style = UiConfig.Window

local Window = {}

function Window.new(name: string, title: string, onOpen: (() -> ())?): Window
	local screen = Widgets.screen(name, Style.displayOrder)
	screen.Enabled = false
	local panel = Widgets.panel(screen, "Window")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(Style.width, Style.height)
	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = Vector2.new(Style.maxWidth, Style.maxHeight)
	constraint.Parent = panel
	Widgets.padding(panel)
	local header = Widgets.label(panel, title, "Text", Theme.Fonts.Title, Theme.TextSize.Title)
	header.Size =
		UDim2.new(1, -Widgets.scale(Theme.ButtonHeight) * Style.closeWidthRatio, 0, Widgets.scale(Theme.ButtonHeight))
	local close = Widgets.button(panel, Texts.Menu.Close, function() end, "PanelAlt")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(1, 0)
	close.Size =
		UDim2.fromOffset(Widgets.scale(Theme.ButtonHeight) * Style.closeWidthRatio, Widgets.scale(Theme.ButtonHeight))
	local body = Instance.new("ScrollingFrame")
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.Position = UDim2.fromOffset(0, Widgets.scale(Theme.ButtonHeight) + Theme.Padding)
	body.Size = UDim2.new(1, 0, 1, -(Widgets.scale(Theme.ButtonHeight) + Theme.Padding))
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.CanvasSize = UDim2.new()
	body.ScrollBarThickness = Style.scrollBar
	body.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	body.Parent = panel
	Widgets.list(body)

	local window: Window
	window = {
		body = body,
		setTitle = function(text: string)
			header.Text = text
		end,
		open = function()
			if onOpen then
				onOpen()
			end
			screen.Enabled = true
			Widgets.focus(close)
		end,
		close = function()
			screen.Enabled = false
		end,
		toggle = function()
			if screen.Enabled then
				window.close()
			else
				window.open()
			end
		end,
		isOpen = function()
			return screen.Enabled
		end,
		clear = function()
			for _, child in body:GetChildren() do
				if not child:IsA("UIListLayout") then
					child:Destroy()
				end
			end
		end,
	}
	close.Activated:Connect(window.close)
	return window
end

return Window
