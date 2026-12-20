--!strict
-- Envía al cliente el estado visible de sus datos (solo lectura): atributos del Player para los valores
-- que se muestran en el HUD y un snapshot completo, agrupado con un pequeño retraso, para las colecciones.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DataConfig = require(Shared.Config.Data)
local DataRemotes = require(Shared.Data.DataRemotes)
local PlayerDataSchema = require(Shared.Data.PlayerDataSchema)
local Net = require(Shared.Net.Net)
local TableUtil = require(Shared.Util.TableUtil)

type PlayerData = PlayerDataSchema.PlayerData

local DataReplicator = {}

local snapshotRemote: RemoteEvent? = nil
local pending: { [Player]: boolean } = {}
local getData: ((player: Player) -> PlayerData?)? = nil

local function writeAttributes(player: Player, data: PlayerData)
	local attributes = DataRemotes.Attributes
	player:SetAttribute(attributes.Money, data.money)
	player:SetAttribute(attributes.Fame, data.fame)
	player:SetAttribute(attributes.Rank, data.rank)
end

local function sendSnapshot(player: Player)
	local remote = snapshotRemote
	local reader = getData
	if not remote or not reader or player.Parent == nil then
		return
	end
	local data = reader(player)
	if data then
		remote:FireClient(player, TableUtil.deepCopy(data))
	end
end

-- Datos recién cargados: atributos y snapshot inmediatos.
function DataReplicator.attach(player: Player, data: PlayerData)
	writeAttributes(player, data)
	player:SetAttribute(DataRemotes.Attributes.DataLoaded, true)
	sendSnapshot(player)
end

-- Tras un cambio: atributos al momento, snapshot agrupado (varios cambios seguidos = un envío).
function DataReplicator.changed(player: Player, data: PlayerData)
	writeAttributes(player, data)
	if pending[player] then
		return
	end
	pending[player] = true
	task.delay(DataConfig.SnapshotDebounce, function()
		pending[player] = nil
		sendSnapshot(player)
	end)
end

function DataReplicator.detach(player: Player)
	pending[player] = nil
end

-- `reader` devuelve los datos cargados del jugador (o nil si aún no están).
function DataReplicator.init(reader: (player: Player) -> PlayerData?)
	getData = reader
	snapshotRemote = DataRemotes.snapshot()
	DataRemotes.requestSnapshot()
end

function DataReplicator.start()
	Net.onServerEvent(DataRemotes.requestSnapshot(), { bucket = "Default", argTypes = {} }, function(player: Player)
		sendSnapshot(player)
	end)
end

return DataReplicator
