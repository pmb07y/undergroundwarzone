--!strict
-- Dinero del jugador. Único punto de entrada para ganar o gastar: cada movimiento lleva un `reason`
-- ("Fuente:Detalle", p. ej. "Job:FastFood", "Shop:Gpu:Basic") que se usa para el tope por hora de
-- la fuente y para el log de economía. Todo se aplica en servidor a través de DataService.update.

local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared.Config.Economy)
local IncomeLedger = require(Shared.Economy.IncomeLedger)
local Signal = require(Shared.Util.Signal)
local IncomeCaps = require(script.Parent.Parent.Data.IncomeCaps)
local DataService = require(script.Parent.DataService)

local EconomyService = {}

-- (player, newBalance, delta, reason) tras cada cambio de saldo.
EconomyService.moneyChanged = Signal.new() :: Signal.Signal<Player, number, number, string>

local caps = IncomeCaps.new()

local function validAmount(amount: number): boolean
	return amount == amount and amount > 0 and amount < math.huge
end

-- `analytics = false` para los reembolsos: el par cobro + reembolso no debe inflar ingresos ni gastos.
local function logEvent(
	player: Player,
	isSource: boolean,
	amount: number,
	balance: number,
	reason: string,
	analytics: boolean?
)
	if amount >= EconomyConfig.LargeTransactionWarning then
		warn(`[Economy] movimiento grande: {player.UserId} {if isSource then "+" else "-"}{amount} ({reason})`)
	end
	if not EconomyConfig.LogAnalytics or analytics == false then
		return
	end
	-- Analytics puede fallar (Studio, cuotas): nunca debe romper una transacción.
	pcall(function()
		AnalyticsService:LogEconomyEvent(
			player,
			if isSource then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink,
			EconomyConfig.CurrencyName,
			amount,
			balance,
			if isSource
				then Enum.AnalyticsEconomyTransactionType.Gameplay.Name
				else Enum.AnalyticsEconomyTransactionType.Shop.Name,
			reason
		)
	end)
end

-- Aplica un cambio de saldo y devuelve el cambio real (el saldo se limita a [0, MaxMoney]).
local function applyDelta(player: Player, delta: number, reason: string, analytics: boolean?): number
	local balance = 0
	local applied = 0
	local ok = DataService.update(player, function(data)
		local before = data.money
		data.money = math.clamp(data.money + delta, 0, EconomyConfig.MaxMoney)
		balance = data.money
		applied = data.money - before
	end)
	if ok and applied ~= 0 then
		logEvent(player, applied > 0, math.abs(applied), balance, reason, analytics)
		EconomyService.moneyChanged.fire(player, balance, applied, reason)
	end
	return if ok then applied else 0
end

function EconomyService.getMoney(player: Player): number
	local data = DataService.get(player)
	return if data then data.money else 0
end

-- Suma dinero respetando el tope por hora de la fuente. Devuelve lo realmente concedido.
function EconomyService.addMoney(player: Player, amount: number, reason: string): number
	local whole = math.floor(amount)
	if not validAmount(whole) or not DataService.get(player) then
		return 0
	end
	local source = IncomeLedger.sourceOf(reason)
	local cap = EconomyConfig.HourlyCaps[source] or EconomyConfig.DefaultHourlyCap
	local ledger = caps.ledgerFor(player.UserId)
	local room = IncomeLedger.room(ledger, source, whole, cap, IncomeCaps.now())
	if room <= 0 then
		return 0
	end
	-- Solo cuenta para el tope lo que de verdad se abonó.
	local applied = applyDelta(player, room, reason)
	IncomeLedger.record(ledger, source, applied, IncomeCaps.now())
	return applied
end

-- Cobra si hay saldo, en una sola operación (comprobar y cobrar sin yield entre medias).
function EconomyService.trySpend(player: Player, amount: number, reason: string): boolean
	local whole = math.floor(amount)
	if not validAmount(whole) then
		return false
	end
	local charged = false
	local balance = 0
	local ok = DataService.update(player, function(data)
		if data.money >= whole then
			data.money -= whole
			charged = true
		end
		balance = data.money
	end)
	if ok and charged then
		logEvent(player, false, whole, balance, reason)
		EconomyService.moneyChanged.fire(player, balance, -whole, reason)
	end
	return ok and charged
end

-- Devuelve un cobro (sin tope por hora): solo para deshacer una compra fallida.
function EconomyService.refund(player: Player, amount: number, reason: string): boolean
	local whole = math.floor(amount)
	if not validAmount(whole) then
		return false
	end
	return applyDelta(player, whole, `Refund:{reason}`, false) > 0
end

-- Compra transaccional: cobra, entrega y, si la entrega falla o lanza error, devuelve el dinero.
-- `deliver` no debe hacer yield y debe validar todo antes de cambiar nada, con un único
-- DataService.update al final: así, si falla, no deja cambios a medias que el reembolso no deshace.
function EconomyService.purchase(player: Player, price: number, reason: string, deliver: () -> boolean): boolean
	if not EconomyService.trySpend(player, price, reason) then
		return false
	end
	local ok, delivered = pcall(deliver)
	if ok and delivered then
		return true
	end
	warn(`[Economy] entrega fallida, se reembolsa: {player.UserId} {reason} {if ok then "" else tostring(delivered)}`)
	EconomyService.refund(player, price, reason)
	return false
end

-- Cobro parcial: quita hasta `amount` y devuelve lo cobrado (mantenimiento cuando no llega el saldo).
function EconomyService.takeUpTo(player: Player, amount: number, reason: string): number
	local whole = math.floor(amount)
	if not validAmount(whole) then
		return 0
	end
	local taken = 0
	local balance = 0
	local ok = DataService.update(player, function(data)
		taken = math.min(data.money, whole)
		data.money -= taken
		balance = data.money
	end)
	if ok and taken > 0 then
		logEvent(player, false, taken, balance, reason)
		EconomyService.moneyChanged.fire(player, balance, -taken, reason)
	end
	return if ok then taken else 0
end

-- Registra un cambio de saldo hecho fuera de EconomyService (el reseteo total cambia el dinero dentro
-- de su propio update, Fase 6) para que quede en el log de economía y avise a quien escucha.
function EconomyService.recordExternal(player: Player, delta: number, balance: number, reason: string)
	if delta == 0 then
		return
	end
	logEvent(player, delta > 0, math.abs(delta), balance, reason)
	if player.Parent ~= nil then
		EconomyService.moneyChanged.fire(player, balance, delta, reason)
	end
end

function EconomyService.init() end

function EconomyService.start() end

return EconomyService
