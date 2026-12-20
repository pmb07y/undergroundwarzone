--!strict
-- Tick del estudio cada Studio.TickSeconds: ingreso = regalías del rango + Σ GPUs activas (× bonus)
-- − mantenimiento (fijo del rango + Σ mantenimiento de GPUs). El mantenimiento se paga primero con
-- los pasivos y luego con el saldo; si no llega, las GPUs se pausan (no se pierden).
-- Sin ganancias offline (Config/Studio.OfflineEarnings = false): solo cuenta con el jugador conectado.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlayerAttributes = require(Shared.Config.PlayerAttributes)
local GpusConfig = require(Shared.Config.Gpus)
local RanksConfig = require(Shared.Config.Ranks)
local StudioConfig = require(Shared.Config.Studio)
local Texts = require(Shared.Config.Texts)
local PassiveMath = require(Shared.Economy.PassiveMath)
local UpkeepTick = require(Shared.Economy.UpkeepTick)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local NotifyService = require(script.Parent.NotifyService)
local PlotService = require(script.Parent.PlotService)
local StudioService = require(script.Parent.StudioService)

local PassiveIncomeService = {}

type Bonus = { fraction: number, expiresAt: number }

local carries: { [Player]: number } = {}
local bonuses: { [Player]: Bonus } = {}
-- os.clock() del último tick cobrado por jugador: el primero se prorratea desde que cargó.
local lastTick: { [Player]: number } = {}

local ATTRIBUTES = {
	Paused = PlayerAttributes.GpusPaused,
	Net = PlayerAttributes.PassiveNet,
	Bonus = PlayerAttributes.PassiveBonus,
	BonusEndsAt = PlayerAttributes.PassiveBonusEndsAt,
}

-- Bonificación temporal sobre el ingreso (p. ej. +15 % tras una buena mezcla). No se acumula:
-- se queda la mayor y se renueva la duración.
function PassiveIncomeService.setBonus(player: Player, fraction: number, seconds: number)
	local current = bonuses[player]
	local now = os.clock()
	local best = if current and current.expiresAt > now then math.max(current.fraction, fraction) else fraction
	bonuses[player] = { fraction = best, expiresAt = now + seconds }
	player:SetAttribute(ATTRIBUTES.Bonus, best)
	-- Para la UI: momento de fin en tiempo del servidor (workspace:GetServerTimeNow()).
	player:SetAttribute(ATTRIBUTES.BonusEndsAt, workspace:GetServerTimeNow() + seconds)
end

-- Quita la bonificación activa (reseteo total, Fase 6).
function PassiveIncomeService.clearBonus(player: Player)
	bonuses[player] = nil
	if player.Parent ~= nil then
		player:SetAttribute(ATTRIBUTES.Bonus, nil)
		player:SetAttribute(ATTRIBUTES.BonusEndsAt, nil)
	end
end

function PassiveIncomeService.getBonus(player: Player): number
	local bonus = bonuses[player]
	if bonus and bonus.expiresAt > os.clock() then
		return bonus.fraction
	end
	if bonus then
		bonuses[player] = nil
		player:SetAttribute(ATTRIBUTES.Bonus, nil)
		player:SetAttribute(ATTRIBUTES.BonusEndsAt, nil)
	end
	return 0
end

-- Desglose por minuto actual del jugador (para la UI y para los tests en Studio).
function PassiveIncomeService.breakdown(player: Player): PassiveMath.Breakdown?
	local data = DataService.get(player)
	if not data then
		return nil
	end
	local paused = player:GetAttribute(ATTRIBUTES.Paused) == true
	return PassiveMath.perMinute(
		data.gpus,
		data.rank,
		RanksConfig,
		GpusConfig,
		PassiveIncomeService.getBonus(player),
		paused
	)
end

local function setPaused(player: Player, paused: boolean)
	local was = player:GetAttribute(ATTRIBUTES.Paused) == true
	if was == paused then
		return
	end
	player:SetAttribute(ATTRIBUTES.Paused, paused)
	NotifyService.send(
		player,
		if paused then "Warning" else "Success",
		if paused then Texts.Studio.GpusPaused else Texts.Studio.GpusResumed
	)
	StudioService.render(player)
end

local function tickPlayer(player: Player)
	local data = DataService.get(player)
	if not data or not PlotService.getPlot(player) then
		return
	end
	local bonus = PassiveIncomeService.getBonus(player)
	local full = PassiveMath.perMinute(data.gpus, data.rank, RanksConfig, GpusConfig, bonus)
	local pausedBreakdown = PassiveMath.perMinute(data.gpus, data.rank, RanksConfig, GpusConfig, bonus, true)
	local now = os.clock()
	local since = lastTick[player] or now
	lastTick[player] = now
	-- Minutos transcurridos desde el último cobro, con tope (no se cobra un parón entero de golpe).
	local scale = math.min(now - since, StudioConfig.TickSeconds * StudioConfig.MaxTickIntervals) / 60
	local decision = UpkeepTick.decide(data.money, full, pausedBreakdown, scale, carries[player] or 0)
	local mode, whole = decision.mode, decision.whole
	carries[player] = decision.carry

	if whole > 0 then
		EconomyService.addMoney(player, whole, "Passive:Studio")
	elseif whole < 0 then
		if mode == "Active" then
			if not EconomyService.trySpend(player, -whole, "Upkeep:Studio") then
				-- El saldo cambió entre la decisión y el cobro: se paga lo que se pueda y se pausa.
				EconomyService.takeUpTo(player, -whole, "Upkeep:Studio")
				mode = "Paused"
			end
		else
			EconomyService.takeUpTo(player, -whole, "Upkeep:Studio")
		end
	end
	setPaused(player, mode == "Paused")
	local shown = if mode == "Paused" then pausedBreakdown.net else full.net
	local factor = 10 ^ StudioConfig.NetDisplayDecimals
	player:SetAttribute(ATTRIBUTES.Net, math.round(shown * factor) / factor)
end

function PassiveIncomeService.init() end

function PassiveIncomeService.start()
	DataService.loaded.connect(function(player: Player)
		lastTick[player] = os.clock()
	end)
	-- Al soltar la parcela (salir o reseteo) el estado del tick empieza de cero.
	PlotService.plotReleased.connect(function(player: Player)
		carries[player] = nil
		if player.Parent ~= nil then
			player:SetAttribute(ATTRIBUTES.Paused, nil)
			player:SetAttribute(ATTRIBUTES.Net, nil)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		carries[player] = nil
		bonuses[player] = nil
		lastTick[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(StudioConfig.TickSeconds)
			for _, player in Players:GetPlayers() do
				-- Un error con un jugador no puede parar el tick del resto.
				local ok, err = pcall(tickPlayer, player)
				if not ok then
					warn(`[PassiveIncome] {player.UserId}: {err}`)
				end
			end
		end
	end)
end

return PassiveIncomeService
