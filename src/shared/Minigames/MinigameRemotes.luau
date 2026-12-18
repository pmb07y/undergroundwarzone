--!strict
-- Par de remotes compartido por todos los minijuegos:
--   Request (cliente → servidor): (minigameType, action, payload) — solo intenciones.
--   Update  (servidor → cliente): (minigameType, event, payload) — estado calculado en servidor.

local Net = require(script.Parent.Parent.Net.Net)

local MinigameRemotes = {
	Domain = "Minigames",
	RequestName = "Request",
	UpdateName = "Update",
	-- Acciones reservadas por el framework; cada minijuego define las suyas.
	Actions = {
		Start = "Start",
		Cancel = "Cancel",
	},
	-- Eventos que el framework envía al cliente.
	Events = {
		Started = "Started",
		Ended = "Ended",
		Rejected = "Rejected",
	},
}

function MinigameRemotes.request(): RemoteEvent
	return Net.event(MinigameRemotes.Domain, MinigameRemotes.RequestName)
end

function MinigameRemotes.update(): RemoteEvent
	return Net.event(MinigameRemotes.Domain, MinigameRemotes.UpdateName)
end

return MinigameRemotes
