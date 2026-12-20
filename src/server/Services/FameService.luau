--!strict
-- Fama del jugador. Como el dinero: solo en servidor, con `reason` y tope por hora por fuente.
-- Los multiplicadores (buff de bebida) los aplica quien llama antes de pedir la fama.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared.Config.Economy)
local IncomeLedger = require(Shared.Economy.IncomeLedger)
local Signal = require(Shared.Util.Signal)
local IncomeCaps = require(script.Parent.Parent.Data.IncomeCaps)
local DataService = require(script.Parent.DataService)

local FameService = {}

-- (player, newFame, delta, reason)
FameService.fameChanged = Signal.new() :: Signal.Signal<Player, number, number, string>

local caps = IncomeCaps.new()

function FameService.getFame(player: Player): number
	local data = DataService.get(player)
	return if data then data.fame else 0
end

-- Suma fama (redondeada hacia abajo) respetando el tope por hora. Devuelve lo concedido.
function FameService.addFame(player: Player, amount: number, reason: string): number
	local whole = math.floor(amount)
	if whole ~= whole or whole <= 0 or whole == math.huge or not DataService.get(player) then
		return 0
	end
	local ledger = caps.ledgerFor(player.UserId)
	local source = IncomeLedger.sourceOf(reason)
	local cap = EconomyConfig.FameHourlyCaps[source] or EconomyConfig.DefaultFameHourlyCap
	local room = IncomeLedger.room(ledger, source, whole, cap, IncomeCaps.now())
	if room <= 0 then
		return 0
	end
	local fame, applied = 0, 0
	local ok = DataService.update(player, function(data)
		local before = data.fame
		data.fame = math.min(data.fame + room, EconomyConfig.MaxFame)
		fame = data.fame
		applied = data.fame - before
	end)
	if not ok or applied <= 0 then
		return 0
	end
	IncomeLedger.record(ledger, source, applied, IncomeCaps.now())
	if applied >= EconomyConfig.LargeFameWarning then
		warn(`[Fame] ganancia grande: {player.UserId} +{applied} ({reason})`)
	end
	FameService.fameChanged.fire(player, fame, applied, reason)
	return applied
end

function FameService.init() end

function FameService.start() end

return FameService
