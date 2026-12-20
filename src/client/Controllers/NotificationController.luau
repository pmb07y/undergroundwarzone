--!strict
-- Muestra los avisos del servidor. Por ahora con la notificación nativa de Roblox; la Fase 8 la
-- sustituye por la UI propia a través de la señal `received`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Notifications = require(Shared.Net.Notifications)
local Signal = require(Shared.Util.Signal)

local NotificationController = {}

NotificationController.received = Signal.new() :: Signal.Signal<Notifications.Payload>
-- Si la UI propia está activa, no se usa la notificación nativa.
NotificationController.useNative = true

local TITLES: { [string]: string } = {
	Info = "Aviso",
	Success = "¡Bien!",
	Warning = "Atención",
	Danger = "Peligro",
}

function NotificationController.init() end

function NotificationController.start()
	Notifications.remote().OnClientEvent:Connect(function(payload: unknown)
		local notification = Notifications.parse(payload)
		if not notification then
			return
		end
		NotificationController.received.fire(notification)
		if NotificationController.useNative then
			pcall(function()
				StarterGui:SetCore("SendNotification", {
					Title = TITLES[notification.kind] or "Aviso",
					Text = notification.text,
					Duration = 5,
				})
			end)
		end
	end)
end

return NotificationController
