--!strict
-- Botones del menú (Fase 8), en fila abajo en el centro (lejos del joystick y del botón de saltar):
-- Estudio, Mapa y Al estudio. Atajos: B / botón Y (estudio), M / cruceta arriba (mapa; el botón X es
-- el de los ProximityPrompt) y H / cruceta abajo (volver al estudio). En táctil, botones más grandes.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Texts = require(Shared.Config.Texts)
local Theme = require(Shared.Config.Theme)
local UiConfig = require(Shared.Config.Ui)
local Widgets = require(script.Parent.Parent.Ui.Widgets)
local MapController = require(script.Parent.MapController)
local RescueController = require(script.Parent.RescueController)
local StudioPanelController = require(script.Parent.StudioPanelController)

local MenuController = {}

local Style = UiConfig.Menu

type Entry = { name: string, text: string, keys: { Enum.KeyCode }, action: () -> () }

local ENTRIES: { Entry } = {
	{
		name = "MenuStudio",
		text = Texts.Menu.Studio,
		keys = { Enum.KeyCode.B, Enum.KeyCode.ButtonY },
		action = StudioPanelController.toggle,
	},
	{
		name = "MenuMap",
		text = Texts.Menu.Map,
		keys = { Enum.KeyCode.M, Enum.KeyCode.DPadUp },
		action = MapController.toggle,
	},
	{
		name = "MenuHome",
		text = Texts.Menu.Home,
		keys = { Enum.KeyCode.H, Enum.KeyCode.DPadDown },
		action = RescueController.requestHome,
	},
}

function MenuController.init() end

function MenuController.start()
	local screen = Widgets.screen("Menu", Style.displayOrder)
	local bar = Instance.new("Frame")
	bar.BackgroundTransparency = 1
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -Style.margin)
	bar.Size = UDim2.fromOffset(0, 0)
	bar.AutomaticSize = Enum.AutomaticSize.XY
	bar.Parent = screen
	Widgets.list(bar, true)
	for order, entry in ENTRIES do
		local button = Widgets.button(bar, entry.text, entry.action)
		button.Size = UDim2.fromOffset(Widgets.scale(Style.buttonWidth), Widgets.scale(Theme.ButtonHeight))
		button.LayoutOrder = order
		ContextActionService:BindAction(entry.name, function(_name: string, state: Enum.UserInputState)
			if state == Enum.UserInputState.Begin then
				entry.action()
			end
			return Enum.ContextActionResult.Pass
		end, false, table.unpack(entry.keys))
	end
end

return MenuController
