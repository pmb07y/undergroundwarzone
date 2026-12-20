--!strict
-- "Volver al estudio" (Fase 9): botón del menú y también el botón Reiniciar del menú de Roblox, que
-- así no mata al personaje (morir en la calle con rango alto sería un reseteo total). El servidor
-- decide si se puede (espera, cooldown y sin daño PvP reciente).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiConfig = require(Shared.Config.Ui)
local RescueRemotes = require(Shared.Rescue.RescueRemotes)

local RescueController = {}

local remote: RemoteEvent? = nil

function RescueController.requestHome()
	local current = remote
	if current then
		current:FireServer()
	end
end

function RescueController.init()
	remote = RescueRemotes.request()
end

function RescueController.start()
	local bindable = Instance.new("BindableEvent")
	bindable.Event:Connect(RescueController.requestHome)
	-- SetCore puede fallar mientras el CoreGui arranca: se reintenta unas veces.
	task.spawn(function()
		for _ = 1, UiConfig.Rescue.setCoreAttempts do
			local ok = pcall(function()
				StarterGui:SetCore("ResetButtonCallback", bindable)
			end)
			if ok then
				return
			end
			task.wait(UiConfig.Rescue.setCoreRetrySeconds)
		end
	end)
end

return RescueController
