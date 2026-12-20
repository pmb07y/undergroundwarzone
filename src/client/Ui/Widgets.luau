--!strict
-- Piezas de UI con el estilo de Config/Theme: pantallas, paneles, textos, botones y barras. Todo usa
-- tamaños con escala u offsets del tema; en pantallas táctiles los botones son más grandes.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Theme = require(Shared.Config.Theme)

local Widgets = {}

export type Bar = { frame: Frame, fill: Frame, text: TextLabel, set: (fraction: number, text: string) -> () }

function Widgets.color(name: string): Color3
	local value = Theme.Colors[name] or Theme.Colors.Text
	return Color3.fromRGB(value.r, value.g, value.b)
end

function Widgets.font(name: string): Enum.Font
	local ok, font = pcall(function()
		return (Enum.Font :: any)[name]
	end)
	return if ok and typeof(font) == "EnumItem" then font :: Enum.Font else Enum.Font.GothamBold
end

-- ¿Pantalla táctil sin teclado? (botones grandes)
function Widgets.isTouch(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

function Widgets.scale(pixels: number): number
	return if Widgets.isTouch() then math.round(pixels * Theme.TouchScale) else pixels
end

function Widgets.screen(name: string, displayOrder: number?): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name = name
	screen.ResetOnSpawn = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.DisplayOrder = displayOrder or 0
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return screen
end

function Widgets.round(parent: GuiObject, radius: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or Theme.CornerRadius)
	corner.Parent = parent
end

function Widgets.padding(parent: GuiObject, pixels: number?)
	local pad = Instance.new("UIPadding")
	local value = UDim.new(0, pixels or Theme.Padding)
	pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = value, value, value, value
	pad.Parent = parent
end

-- Lista vertical (o horizontal) de hijos por LayoutOrder.
function Widgets.list(parent: GuiObject, horizontal: boolean?, gap: number?): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, gap or Theme.Padding)
	layout.Parent = parent
	return layout
end

function Widgets.panel(parent: Instance, name: string, color: string?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = Widgets.color(color or "Panel")
	frame.BackgroundTransparency = Theme.PanelTransparency
	frame.BorderSizePixel = 0
	frame.Parent = parent
	Widgets.round(frame)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Widgets.color("Stroke")
	stroke.Thickness = Theme.StrokeThickness
	stroke.Transparency = Theme.StrokeTransparency
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame
	return frame
end

function Widgets.label(parent: Instance, text: string, color: string?, font: string?, textSize: number?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 0, Theme.LineHeight)
	label.Font = Widgets.font(font or Theme.Fonts.Body)
	label.TextColor3 = Widgets.color(color or "Text")
	label.TextSize = textSize or Theme.TextSize.Body
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	label.RichText = false
	label.Text = text
	label.Parent = parent
	return label
end

function Widgets.button(parent: Instance, text: string, onClick: () -> (), color: string?): TextButton
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, 0, 0, Widgets.scale(Theme.ButtonHeight))
	button.BackgroundColor3 = Widgets.color(color or "Accent")
	button.AutoButtonColor = true
	button.Font = Widgets.font(Theme.Fonts.Title)
	button.TextColor3 = Widgets.color("Text")
	button.TextSize = Theme.TextSize.Body
	button.Text = text
	button.Parent = parent
	Widgets.round(button)
	button.Activated:Connect(function()
		onClick()
	end)
	return button
end

-- Barra de progreso con texto encima.
function Widgets.bar(parent: Instance, fillColor: string): Bar
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, Theme.LineHeight)
	frame.BackgroundColor3 = Widgets.color("PanelAlt")
	frame.BorderSizePixel = 0
	frame.Parent = parent
	Widgets.round(frame)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Widgets.color(fillColor)
	fill.BorderSizePixel = 0
	fill.Parent = frame
	Widgets.round(fill)
	local text = Widgets.label(frame, "", "Text", Theme.Fonts.Body, Theme.TextSize.Small)
	text.Size = UDim2.fromScale(1, 1)
	text.TextXAlignment = Enum.TextXAlignment.Center
	text.ZIndex = 2
	return {
		frame = frame,
		fill = fill,
		text = text,
		set = function(fraction: number, value: string)
			fill.Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
			text.Text = value
		end,
	}
end

-- Con mando, selecciona un botón al abrir una pantalla para poder usarla sin el ratón.
function Widgets.focus(button: GuiObject)
	if UserInputService.GamepadEnabled then
		GuiService.SelectedObject = button
	end
end

-- Texto de duración "m:ss".
function Widgets.clock(seconds: number): string
	local whole = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

return Widgets
