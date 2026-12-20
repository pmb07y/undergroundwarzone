--!strict
-- Minimapa (Fase 8): abajo a la derecha, dibujado desde MapLayoutConfig (solares de los trabajos, la
-- tienda y tu estudio) con un punto para ti que se actualiza cada poco. Arriba = norte (−Z).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapConfig = require(Shared.Config.MapLayoutConfig)
local Texts = require(Shared.Config.Texts)
local Theme = require(Shared.Config.Theme)
local UiConfig = require(Shared.Config.Ui)
local HudFormat = require(Shared.Ui.HudFormat)
local Widgets = require(script.Parent.Parent.Ui.Widgets)

local MapController = {}

local Style = UiConfig.Minimap
local SIZE_X, SIZE_Z = MapConfig.Ground.size.x, MapConfig.Ground.size.z

local screen: ScreenGui? = nil
local homeMarker: Frame? = nil
local homeLotId: string? = nil

local function marker(
	parent: Instance,
	x: number,
	z: number,
	sizeX: number,
	sizeZ: number,
	color: string,
	text: string?
): Frame
	local u, v = HudFormat.toMap(x, z, SIZE_X, SIZE_Z)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(u, v)
	frame.Size = UDim2.fromScale(sizeX / SIZE_X, sizeZ / SIZE_Z)
	frame.BackgroundColor3 = Widgets.color(color)
	frame.BorderSizePixel = 0
	frame.Parent = parent
	if text then
		local label = Widgets.label(frame, text, "Text", Theme.Fonts.Body, Theme.TextSize.Small)
		label.Size = UDim2.new(1, Style.labelExtra, 1, 0)
		label.Position = UDim2.fromOffset(-Style.labelExtra / 2, 0)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.TextStrokeTransparency = 0
		label.TextScaled = true
	end
	return frame
end

-- Parcela del jugador: la que el servidor marca con su UserId.
local function findHomeLot(): MapConfig.Lot?
	local userId = Players.LocalPlayer.UserId
	for _, plot in CollectionService:GetTagged("Plot") do
		if plot:GetAttribute("OwnerUserId") == userId then
			local index = plot:GetAttribute("PlotIndex")
			for _, lot in MapConfig.Lots do
				if lot.lotType == "Plot" and lot.plotIndex == index then
					return lot
				end
			end
		end
	end
	return nil
end

local function build(): (Frame, Frame)
	local gui = Widgets.screen("Minimap", Style.displayOrder)
	screen = gui
	local panel = Widgets.panel(gui, "Minimap", "Background")
	panel.AnchorPoint = Vector2.new(1, 1)
	-- En móvil: más pequeño, por encima del botón de saltar y oculto hasta pulsar «Mapa».
	local touch = Widgets.isTouch()
	local width = if touch then Style.touchWidth else Style.width
	panel.Position = UDim2.new(1, -Style.margin, 1, -(if touch then Style.touchBottomMargin else Style.margin))
	panel.Size = UDim2.fromOffset(width, math.round(width * SIZE_Z / SIZE_X))
	gui.Enabled = not touch
	panel.ClipsDescendants = true
	local plaza = MapConfig.Plaza
	marker(panel, plaza.center.x, plaza.center.z, plaza.size.x, plaza.size.z, "PanelAlt")
	for _, lot in MapConfig.Lots do
		if lot.lotType == "Job" then
			local name = Texts.Jobs.Names[lot.jobId or ""] or Texts.Jobs.UnknownJob
			marker(panel, lot.center.x, lot.center.z, lot.size.x, lot.size.z, "Safe", name)
		elseif lot.lotType == "Shop" then
			marker(panel, lot.center.x, lot.center.z, lot.size.x, lot.size.z, "Warning", Texts.MapPanel.Shop)
		else
			marker(panel, lot.center.x, lot.center.z, lot.size.x, lot.size.z, "AccentDark")
		end
	end
	local me = marker(panel, 0, 0, Style.dotStuds, Style.dotStuds, "Text")
	Widgets.round(me, Style.dotRadius)
	me.ZIndex = 3
	return panel, me
end

function MapController.toggle()
	local gui = screen
	if gui then
		gui.Enabled = not gui.Enabled
	end
end

function MapController.init() end

function MapController.start()
	local panel, me = build()
	task.spawn(function()
		while true do
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local u, v = HudFormat.toMap(root.Position.X, root.Position.Z, SIZE_X, SIZE_Z)
				me.Position = UDim2.fromScale(u, v)
			end
			-- La parcela puede cambiar (reseteo): se redibuja solo si cambia.
			local lot = findHomeLot()
			local lotId = if lot then lot.id else nil
			if lotId ~= homeLotId then
				homeLotId = lotId
				local current = homeMarker
				if current then
					current:Destroy()
				end
				homeMarker = if lot
					then marker(
						panel,
						lot.center.x,
						lot.center.z,
						lot.size.x,
						lot.size.z,
						"Accent",
						Texts.MapPanel.Home
					)
					else nil
			end
			task.wait(Style.updateSeconds)
		end
	end)
end

return MapController
