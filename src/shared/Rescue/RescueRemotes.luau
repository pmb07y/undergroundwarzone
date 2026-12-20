--!strict
-- "Volver al estudio" (Fase 9): el cliente solo lo pide; el servidor decide si se puede.

local Net = require(script.Parent.Parent.Net.Net)

local RescueRemotes = {
	Domain = "Rescue",
}

function RescueRemotes.request(): RemoteEvent
	return Net.event(RescueRemotes.Domain, "Request")
end

return RescueRemotes
