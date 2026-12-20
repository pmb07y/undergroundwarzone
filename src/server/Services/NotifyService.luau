--!strict
-- Avisos del servidor al jugador (subida de rango, compras, errores...). El texto ya va en español
-- y formateado; el cliente solo lo muestra.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Notifications = require(Shared.Net.Notifications)

export type Kind = Notifications.Kind

local NotifyService = {}

local remote: RemoteEvent? = nil

function NotifyService.send(player: Player, kind: Kind, text: string)
	local current = remote
	if current and player.Parent ~= nil then
		current:FireClient(player, { kind = kind, text = text })
	end
end

function NotifyService.init()
	remote = Notifications.remote()
end

function NotifyService.start() end

return NotifyService
