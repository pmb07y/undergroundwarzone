--!strict
-- Replicación de los datos del jugador al cliente, siempre de solo lectura:
--   Atributos del Player (Money, Fame, Rank, DataLoaded): los escribe solo el servidor; un cambio hecho
--     en el cliente no se replica, así que no sirve para nada.
--   Snapshot (servidor → cliente): copia completa de los datos propios tras cada cambio.
--   RequestSnapshot (cliente → servidor, sin argumentos): pide el snapshot si el cliente llegó tarde.

local Net = require(script.Parent.Parent.Net.Net)

local DataRemotes = {
	Domain = "Data",
	SnapshotName = "Snapshot",
	RequestSnapshotName = "RequestSnapshot",
	Attributes = {
		Money = "Money",
		Fame = "Fame",
		Rank = "Rank",
		DataLoaded = "DataLoaded",
	},
}

function DataRemotes.snapshot(): RemoteEvent
	return Net.event(DataRemotes.Domain, DataRemotes.SnapshotName)
end

function DataRemotes.requestSnapshot(): RemoteEvent
	return Net.event(DataRemotes.Domain, DataRemotes.RequestSnapshotName)
end

return DataRemotes
