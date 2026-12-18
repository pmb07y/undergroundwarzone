--!strict
-- Lado cliente del framework de minijuegos: envía intenciones y reparte los Update del servidor
-- al módulo de UI de cada minijuego. Nunca calcula resultados.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MinigameRemotes = require(Shared.Minigames.MinigameRemotes)

-- Un minijuego de cliente recibe los eventos del servidor; valida el payload porque llega como unknown.
export type ClientMinigame = {
	onEvent: (event: string, payload: unknown) -> (),
}

local MinigameController = {}

local minigames: { [string]: ClientMinigame } = {}
local requestRemote: RemoteEvent? = nil

function MinigameController.register(minigameType: string, minigame: ClientMinigame)
	minigames[minigameType] = minigame
end

function MinigameController.request(minigameType: string, action: string, payload: unknown)
	local remote = requestRemote
	if remote then
		remote:FireServer(minigameType, action, payload)
	end
end

function MinigameController.init()
	requestRemote = MinigameRemotes.request()
end

function MinigameController.start()
	MinigameRemotes.update().OnClientEvent:Connect(function(minigameType: unknown, event: unknown, payload: unknown)
		if type(minigameType) ~= "string" or type(event) ~= "string" then
			return
		end
		local minigame = minigames[minigameType]
		if minigame then
			minigame.onEvent(event, payload)
		end
	end)
end

return MinigameController
