--!strict
-- Registros de topes por hora por UserId (no por Player): salir y volver a entrar en el mismo servidor no
-- reinicia el tope. Un registro solo se borra cuando el jugador no está y su ventana ya está vacía.
-- Limitación: cambiar de servidor sí empieza de cero (anotado en DECISIONS D-034).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared.Config.Economy)
local IncomeLedger = require(Shared.Economy.IncomeLedger)

export type Caps = {
	ledgerFor: (userId: number) -> IncomeLedger.Ledger,
	sweep: () -> (),
}

local IncomeCaps = {}

local function now(): number
	return os.clock()
end

IncomeCaps.now = now

function IncomeCaps.new(): Caps
	local ledgers: { [number]: IncomeLedger.Ledger } = {}

	local function ledgerFor(userId: number): IncomeLedger.Ledger
		local ledger = ledgers[userId]
		if not ledger then
			ledger = IncomeLedger.new(EconomyConfig.CapWindowSeconds, EconomyConfig.CapBucketSeconds)
			ledgers[userId] = ledger
		end
		return ledger
	end

	local function sweep()
		for userId, ledger in ledgers do
			if not Players:GetPlayerByUserId(userId) and IncomeLedger.isEmpty(ledger, now()) then
				ledgers[userId] = nil
			end
		end
	end

	-- Limpieza periódica de memoria (una vez por ventana).
	task.spawn(function()
		while true do
			task.wait(EconomyConfig.CapWindowSeconds)
			sweep()
		end
	end)

	return { ledgerFor = ledgerFor, sweep = sweep }
end

return IncomeCaps
