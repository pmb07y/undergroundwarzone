--!strict
-- HUD (Fase 8): dinero, fama, rango con barra de progreso, ingresos pasivos netos, bonificación y buff
-- con temporizador, e indicador de zona (ZONA SEGURA / CALLE · PvP) con aviso rojo si el rango se
-- pierde al morir. Lee el snapshot de datos y los atributos que escribe el servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MinigamesConfig = require(Shared.Config.Minigames)
local PlayerAttributes = require(Shared.Config.PlayerAttributes)
local RanksConfig = require(Shared.Config.Ranks)
local Texts = require(Shared.Config.Texts)
local Theme = require(Shared.Config.Theme)
local UiConfig = require(Shared.Config.Ui)
local ZonesConfig = require(Shared.Config.Zones)
local RankRules = require(Shared.Economy.RankRules)
local HudFormat = require(Shared.Ui.HudFormat)
local Widgets = require(script.Parent.Parent.Ui.Widgets)
local DataController = require(script.Parent.DataController)

local HudController = {}

local Layout = UiConfig.Hud
local BUFF = PlayerAttributes.BuffPrefix .. MinigamesConfig.DoubleCup.BuffId

type Refs = {
	money: TextLabel,
	fame: TextLabel,
	rank: TextLabel,
	rankBar: Widgets.Bar,
	passive: TextLabel,
	bonus: TextLabel,
	buff: TextLabel,
	zone: TextLabel,
	zonePanel: Frame,
	warning: TextLabel,
}

local refs: Refs? = nil

local function build(): Refs
	local screen = Widgets.screen("Hud", Layout.displayOrder)
	local stats = Widgets.panel(screen, "Stats")
	stats.Position = UDim2.fromOffset(Layout.margin, Layout.margin)
	stats.Size = UDim2.fromOffset(Layout.statsWidth, 0)
	stats.AutomaticSize = Enum.AutomaticSize.Y
	Widgets.padding(stats)
	Widgets.list(stats, false, Layout.gap)
	local money = Widgets.label(stats, "", "Money", Theme.Fonts.Title, Layout.bigText)
	local fame = Widgets.label(stats, "", "Fame")
	local rank = Widgets.label(stats, "")
	local rankBar = Widgets.bar(stats, "Accent")
	local passive = Widgets.label(stats, "", "Muted")
	local bonus = Widgets.label(stats, "", "Safe")
	local buff = Widgets.label(stats, "", "Accent")
	for order, item in { money, fame, rank, rankBar.frame, passive, bonus, buff } :: { GuiObject } do
		item.LayoutOrder = order
	end

	local zonePanel = Widgets.panel(screen, "Zone")
	zonePanel.AnchorPoint = Vector2.new(0.5, 0)
	zonePanel.Position = UDim2.new(0.5, 0, 0, Layout.margin)
	zonePanel.Size = UDim2.fromOffset(Layout.zoneWidth, Layout.zoneHeight)
	local zone = Widgets.label(zonePanel, "", "Text", Theme.Fonts.Title, Layout.bigText)
	zone.Size = UDim2.fromScale(1, 1)
	zone.TextXAlignment = Enum.TextXAlignment.Center
	local warning = Widgets.label(screen, "", "Danger", Theme.Fonts.Title)
	warning.AnchorPoint = Vector2.new(0.5, 0)
	warning.Position = UDim2.new(0.5, 0, 0, Layout.margin * 2 + Layout.zoneHeight)
	warning.Size = UDim2.fromOffset(Layout.warningWidth, Layout.zoneHeight)
	warning.TextXAlignment = Enum.TextXAlignment.Center
	warning.TextStrokeTransparency = 0
	return {
		money = money,
		fame = fame,
		rank = rank,
		rankBar = rankBar,
		passive = passive,
		bonus = bonus,
		buff = buff,
		zone = zone,
		zonePanel = zonePanel,
		warning = warning,
	}
end

local function refresh()
	local ui = refs
	local data = DataController.get()
	if not ui or not data then
		return
	end
	local player = Players.LocalPlayer
	local now = workspace:GetServerTimeNow()
	ui.money.Text = string.format(Texts.Hud.Money, HudFormat.number(data.money))
	ui.fame.Text = string.format(Texts.Hud.Fame, HudFormat.number(data.fame))
	ui.rank.Text = string.format(Texts.Hud.Rank, data.rank, RankRules.name(data.rank, RanksConfig))
	local progress = RankRules.progress(data.rank, data.fame, #data.gpus, RanksConfig)
	local nextInfo = if progress.nextRank then RanksConfig.List[progress.nextRank] else nil
	if nextInfo then
		local text =
			string.format(Texts.Hud.RankProgress, HudFormat.number(data.fame), HudFormat.number(nextInfo.fameRequired))
		if progress.gpusNeeded > 0 then
			text ..= string.format(Texts.Hud.RankGpus, progress.gpusNeeded)
		end
		ui.rankBar.set(HudFormat.rankFraction(data.rank, data.fame, RanksConfig), text)
	else
		ui.rankBar.set(1, Texts.Hud.RankMax)
	end

	local net = player:GetAttribute(PlayerAttributes.PassiveNet)
	if player:GetAttribute(PlayerAttributes.GpusPaused) == true then
		ui.passive.Text = Texts.Hud.PassivePaused
		ui.passive.TextColor3 = Widgets.color("Warning")
	else
		local value = if type(net) == "number" then net else 0
		ui.passive.Text = string.format(Texts.Hud.Passive, HudFormat.signed(value))
		ui.passive.TextColor3 = Widgets.color(if value < 0 then "Danger" else "Muted")
	end
	local bonus = player:GetAttribute(PlayerAttributes.PassiveBonus)
	local bonusEnds = player:GetAttribute(PlayerAttributes.PassiveBonusEndsAt)
	local bonusLeft = if type(bonusEnds) == "number" then bonusEnds - now else 0
	ui.bonus.Visible = type(bonus) == "number" and bonusLeft > 0
	if ui.bonus.Visible then
		ui.bonus.Text =
			string.format(Texts.Hud.PassiveBonus, math.round((bonus :: number) * 100), Widgets.clock(bonusLeft))
	end
	local buff = player:GetAttribute(BUFF)
	local buffEnds = player:GetAttribute(BUFF .. PlayerAttributes.BuffEndsAtSuffix)
	local buffLeft = if type(buffEnds) == "number" then buffEnds - now else 0
	ui.buff.Visible = type(buff) == "number" and buffLeft > 0
	if ui.buff.Visible then
		ui.buff.Text = string.format(Texts.Hud.Buff, buff :: number, Widgets.clock(buffLeft))
	end

	local safe = player:GetAttribute(ZonesConfig.Attribute) == true
	ui.zone.Text = if safe then Texts.Hud.Safe else Texts.Hud.Street
	ui.zonePanel.BackgroundColor3 = Widgets.color(if safe then "Safe" else "Danger")
	ui.warning.Visible = not safe and data.rank >= RanksConfig.ResetFromRank
	ui.warning.Text = string.format(Texts.Hud.StreetWarning, data.rank)
end

function HudController.init() end

function HudController.start()
	refs = build()
	DataController.changed.connect(refresh)
	Players.LocalPlayer.AttributeChanged:Connect(refresh)
	-- Los temporizadores avanzan solos.
	task.spawn(function()
		while true do
			refresh()
			task.wait(Layout.tickSeconds)
		end
	end)
end

return HudController
