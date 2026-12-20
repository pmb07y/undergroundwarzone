--!strict
-- Muestra los avisos del servidor. Por ahora con la notificación nativa de Roblox; la Fase 8 la
-- sustituye por la UI propia a través de la señal `received`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Texts = require(Shared.Config.Texts)
local UiConfig = require(Shared.Config.Ui)
local Notifications = require(Shared.Net.Notifications)
local Signal = require(Shared.Util.Signal)

local NotificationController = {}

NotificationController.received = Signal.new() :: Signal.Signal<Notifications.Payload>
-- Si la UI propia está activa, no se usa la notificación nativa.
NotificationController.useNative = true

-- Aviso generado en el propio cliente (p. ej. un minijuego rechazado).
function NotificationController.show(kind: Notifications.Kind, text: string)
	local notification: Notifications.Payload = { kind = kind, text = text }
	NotificationController.received.fire(notification)
	if NotificationController.useNative then
		pcall(function()
			StarterGui:SetCore("SendNotification", {
				Title = Texts.Notifications.Titles[kind] or Texts.Notifications.Titles.Info,
				Text = text,
				Duration = UiConfig.NotificationSeconds,
			})
		end)
	end
end

function NotificationController.init() end

function NotificationController.start()
	Notifications.remote().OnClientEvent:Connect(function(payload: unknown)
		local notification = Notifications.parse(payload)
		if not notification then
			return
		end
		NotificationController.show(notification.kind, notification.text)
	end)
end

return NotificationController
