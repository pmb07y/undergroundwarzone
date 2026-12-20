--!strict
-- Pantalla de reseteo (Fase 8): si el contador de reseteos sube mientras juegas, se muestra a pantalla
-- completa qué ha pasado y por qué. No decide nada: el reseteo lo hace el servidor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RanksConfig = require(Shared.Config.Ranks)
local Texts = require(Shared.Config.Texts)
local Theme = require(Shared.Config.Theme)
local UiConfig = require(Shared.Config.Ui)
local Widgets = require(script.Parent.Parent.Ui.Widgets)
local DataController = require(script.Parent.DataController)

local ResetScreenController = {}

local T = Texts.ResetScreen
local Style = UiConfig.ResetScreen
local screen: ScreenGui? = nil

local okButton: TextButton? = nil

local function build(): ScreenGui
	local gui = Widgets.screen("ResetScreen", Style.displayOrder)
	gui.IgnoreGuiInset = true
	gui.Enabled = false
	local shade = Instance.new("Frame")
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Widgets.color("Background")
	shade.BackgroundTransparency = Style.shadeTransparency
	shade.BorderSizePixel = 0
	-- Bloquea los clics a lo que hay debajo (HUD, menú).
	shade.Active = true
	shade.Parent = gui
	local card = Widgets.panel(gui, "Card")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(Style.width, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	Widgets.padding(card, Theme.Padding * 2)
	Widgets.list(card)
	local title = Widgets.label(card, T.Title, "Danger", Theme.Fonts.Title, Theme.TextSize.Huge)
	title.Size = UDim2.new(1, 0, 0, Theme.TextSize.Huge + Theme.Padding)
	title.TextXAlignment = Enum.TextXAlignment.Center
	local body = Widgets.label(card, string.format(T.Body, RanksConfig.ResetFromRank))
	body.AutomaticSize = Enum.AutomaticSize.Y
	local tip = Widgets.label(card, T.Tip, "Muted")
	tip.AutomaticSize = Enum.AutomaticSize.Y
	local ok = Widgets.button(card, T.Ok, function()
		gui.Enabled = false
	end)
	okButton = ok
	for order, item in { title, body, tip, ok } :: { GuiObject } do
		item.LayoutOrder = order
	end
	return gui
end

function ResetScreenController.init() end

function ResetScreenController.start()
	screen = build()
	local lastResets: number? = nil
	DataController.changed.connect(function(data)
		local resets = data.stats.resets
		-- El primer snapshot solo fija la referencia (reseteos de sesiones anteriores no se muestran).
		if lastResets and resets > lastResets then
			local gui = screen
			local ok = okButton
			if gui and ok then
				gui.Enabled = true
				Widgets.focus(ok)
			end
		end
		lastResets = resets
	end)
end

return ResetScreenController
