--!strict
-- Pulsaciones mantenidas medidas en servidor para ProximityPrompt con HoldDuration: guarda cuándo
-- empezó (PromptButtonHoldBegan) y cuándo se soltó (PromptButtonHoldEnded) cada jugador cada objetivo,
-- y valida en Triggered con JobRules.validHold. Solo registra jugadores elegibles (de turno) y se
-- limpia por jugador, para no retener Players.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local JobRules = require(Shared.Jobs.JobRules)

export type Tracker<K> = {
	attach: (self: Tracker<K>, prompt: ProximityPrompt, key: K) -> (),
	consume: (self: Tracker<K>, player: Player, key: K, required: number, tolerance: number) -> boolean,
	clear: (self: Tracker<K>, player: Player) -> (),
}

type Hold = { began: number, releasedAt: number? }

local HoldTracker = {}

function HoldTracker.new<K>(isEligible: (player: Player) -> boolean): Tracker<K>
	local holds: { [Player]: { [K]: Hold } } = {}
	local tracker = {} :: Tracker<K>

	function tracker.attach(_self: Tracker<K>, prompt: ProximityPrompt, key: K)
		prompt.PromptButtonHoldBegan:Connect(function(player: Player)
			if isEligible(player) then
				holds[player] = holds[player] or {}
				holds[player][key] = { began = os.clock(), releasedAt = nil }
			end
		end)
		prompt.PromptButtonHoldEnded:Connect(function(player: Player)
			local hold = holds[player] and holds[player][key]
			if hold and not hold.releasedAt then
				hold.releasedAt = os.clock()
			end
		end)
	end

	-- Valida y consume la pulsación (cada pulsación vale para un solo Triggered).
	function tracker.consume(_self: Tracker<K>, player: Player, key: K, required: number, tolerance: number): boolean
		local byKey = holds[player]
		local hold = byKey and byKey[key]
		if byKey then
			byKey[key] = nil
		end
		if not hold then
			return false
		end
		return JobRules.validHold(hold.began, os.clock(), required, tolerance, hold.releasedAt)
	end

	function tracker.clear(_self: Tracker<K>, player: Player)
		holds[player] = nil
	end

	return tracker
end

return HoldTracker
