--!strict
-- Fama del jugador. Como el dinero: solo en servidor, con `reason` y tope por hora por fuente.
-- Los multiplicadores (buff de bebida) los aplica quien llama antes de pedir la fama.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared.Config.Economy)
local IncomeLedger = require(Shared.Economy.IncomeLedger)
local Signal = require(Shared.Util.Signal)
local DataService = require(script.Parent.DataService)

local FameService = {}

-- (player, newFame, delta, reason)
FameService.fameChanged = Signal.new() :: Signal.Signal<Player, number, number, string>

local ledgers: { [Player]: IncomeLedger.Ledger } = {}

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
	local ledger = ledgers[player]
	if not ledger then
		ledger = IncomeLedger.new()
		ledgers[player] = ledger
	end
	local source = IncomeLedger.sourceOf(reason)
	local cap = EconomyConfig.FameHourlyCaps[source] or EconomyConfig.DefaultFameHourlyCap
	local granted = IncomeLedger.grant(ledger, source, whole, cap, os.clock())
	if granted <= 0 then
		return 0
	end
	local fame = 0
	local ok = DataService.update(player, function(data)
		data.fame = math.min(data.fame + granted, EconomyConfig.MaxFame)
		fame = data.fame
	end)
	if not ok then
		return 0
	end
	FameService.fameChanged.fire(player, fame, granted, reason)
	return granted
end

function FameService.init()
	Players.PlayerRemoving:Connect(function(player: Player)
		ledgers[player] = nil
	end)
end

function FameService.start() end

return FameService
