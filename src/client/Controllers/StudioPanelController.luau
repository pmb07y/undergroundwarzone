--!strict
-- Panel del estudio (Fase 8): GPUs del rack (y cuáles no se usan por rango), ingresos, mantenimiento
-- y neto por minuto, mejoras y estado del endgame. Solo muestra: las cuentas reales las hace el servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GpusConfig = require(Shared.Config.Gpus)
local PlayerAttributes = require(Shared.Config.PlayerAttributes)
local RanksConfig = require(Shared.Config.Ranks)
local Texts = require(Shared.Config.Texts)
local Theme = require(Shared.Config.Theme)
local PassiveMath = require(Shared.Economy.PassiveMath)
local HudFormat = require(Shared.Ui.HudFormat)
local StudioSummary = require(Shared.Ui.StudioSummary)
local Window = require(script.Parent.Parent.Ui.Window)
local Widgets = require(script.Parent.Parent.Ui.Widgets)
local DataController = require(script.Parent.DataController)

local StudioPanelController = {}

local T = Texts.StudioPanel
local window: Window.Window? = nil

local function line(parent: Instance, text: string, color: string?, order: number)
	local label = Widgets.label(parent, text, color)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.LayoutOrder = order
end

local function render()
	local current = window
	if not current then
		return
	end
	current.clear()
	local body = current.body
	local data = DataController.get()
	local player = Players.LocalPlayer
	if not data then
		return
	end
	-- El servidor borra la bonificación en su siguiente tick: aquí se descarta ya si ha caducado.
	local bonusEnds = player:GetAttribute(PlayerAttributes.PassiveBonusEndsAt)
	local bonusActive = type(bonusEnds) == "number" and bonusEnds > workspace:GetServerTimeNow()
	local bonus = if bonusActive then player:GetAttribute(PlayerAttributes.PassiveBonus) else nil
	local paused = player:GetAttribute(PlayerAttributes.GpusPaused) == true
	local breakdown = PassiveMath.perMinute(
		data.gpus,
		data.rank,
		RanksConfig,
		GpusConfig,
		if type(bonus) == "number" then bonus else 0,
		paused
	)
	local summary = StudioSummary.build(data, RanksConfig, GpusConfig, breakdown)
	local order = 0
	local function add(text: string, color: string?)
		order += 1
		line(body, text, color, order)
	end
	add(string.format(Texts.Hud.Rank, data.rank, RanksConfig.List[data.rank].name), "Accent")
	add(string.format(T.Gpus, #summary.rows, summary.slots))
	if #summary.rows == 0 then
		add(T.Empty, "Muted")
	end
	for _, row in summary.rows do
		add(
			string.format(if row.active then T.GpuLine else T.GpuInactive, row.slot, row.name),
			if row.active then nil else "Muted"
		)
	end
	add(string.format(T.Income, HudFormat.number(breakdown.income)), "Money")
	add(string.format(T.Maintenance, HudFormat.number(breakdown.maintenance)), "Danger")
	add(string.format(T.Net, HudFormat.signed(breakdown.net)), if breakdown.net < 0 then "Danger" else "Safe")
	if paused then
		add(T.Paused, "Warning")
	end
	local upgrades = 0
	for _ in data.studioUpgrades do
		upgrades += 1
	end
	add(if upgrades > 0 then string.format(T.Upgrades, upgrades) else T.NoUpgrades, "Muted")
	if summary.endgame == "Reached" then
		add(T.EndgameReached, "Safe")
	elseif summary.endgame == "NoMargin" then
		add(T.EndgameNoMargin, "Warning")
	else
		add(
			string.format(
				T.EndgameNext,
				RanksConfig.EndgameRank,
				HudFormat.number(summary.fameNeeded),
				summary.gpusNeeded
			),
			"Fame"
		)
	end
	order += 1
	local spacer = Instance.new("Frame")
	spacer.BackgroundTransparency = 1
	spacer.Size = UDim2.new(1, 0, 0, Theme.Padding)
	spacer.LayoutOrder = order
	spacer.Parent = body
end

function StudioPanelController.toggle()
	local current = window
	if current then
		current.toggle()
	end
end

function StudioPanelController.init() end

function StudioPanelController.start()
	window = Window.new("StudioPanel", T.Title, render)
	local function refresh()
		local current = window
		if current and current.isOpen() then
			render()
		end
	end
	DataController.changed.connect(refresh)
	-- Pausa de las GPUs o bonificación (atributos) también cambian las cuentas.
	Players.LocalPlayer.AttributeChanged:Connect(refresh)
end

return StudioPanelController
