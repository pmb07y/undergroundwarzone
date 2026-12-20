--!strict
-- Remotes de trabajos:
--   Request (cliente → servidor): (action) — solo "ClockOut"; el resto de tareas va por ProximityPrompt.
--   Update  (servidor → cliente): (event, payload) — fichajes y objetivos asignados para resaltarlos.

local Net = require(script.Parent.Parent.Net.Net)

local JobRemotes = {
	Domain = "Jobs",
	Actions = {
		ClockOut = "ClockOut",
	},
	Events = {
		ClockedIn = "ClockedIn",
		ClockedOut = "ClockedOut",
		-- { jobId, targets = { BasePart } }: objetivos actuales del jugador (vacío = ninguno).
		Targets = "Targets",
		-- { jobId, earned, cap }: dinero ganado en la última hora en ese trabajo y su tope (panel).
		Progress = "Progress",
	},
}

function JobRemotes.request(): RemoteEvent
	return Net.event(JobRemotes.Domain, "Request")
end

function JobRemotes.update(): RemoteEvent
	return Net.event(JobRemotes.Domain, "Update")
end

return JobRemotes
