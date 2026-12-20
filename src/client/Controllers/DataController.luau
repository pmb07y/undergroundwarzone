--!strict
-- Copia de solo lectura de los datos del jugador local. La fuente de verdad es el servidor: este
-- controlador solo guarda el último snapshot recibido (congelado) y avisa cuando cambia.
-- Para valores sueltos del HUD también sirven los atributos del Player (DataRemotes.Attributes).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DataConfig = require(Shared.Config.Data)
local DataRemotes = require(Shared.Data.DataRemotes)
local PlayerDataSchema = require(Shared.Data.PlayerDataSchema)
local Signal = require(Shared.Util.Signal)
local TableUtil = require(Shared.Util.TableUtil)

export type PlayerData = PlayerDataSchema.PlayerData

local DataController = {}

-- (data) cada vez que llega un snapshot nuevo.
DataController.changed = Signal.new() :: Signal.Signal<PlayerData>

local current: PlayerData? = nil

-- Último snapshot (congelado), o nil si aún no ha llegado.
function DataController.get(): PlayerData?
	return current
end

function DataController.init() end

function DataController.start()
	DataRemotes.snapshot().OnClientEvent:Connect(function(payload: unknown)
		if type(payload) ~= "table" then
			return
		end
		-- Se sanea igual que en el servidor para tener datos tipados y con forma garantizada.
		local data = TableUtil.deepFreeze(PlayerDataSchema.sanitize(payload, DataConfig))
		current = data
		DataController.changed.fire(data)
	end)
	-- Por si el snapshot inicial llegó antes de conectar el handler.
	DataRemotes.requestSnapshot():FireServer()
end

return DataController
