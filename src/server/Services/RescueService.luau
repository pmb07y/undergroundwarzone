--!strict
-- Rescate (Fase 9): quien cae por debajo del mapa vuelve a su estudio en vez de morir (una muerte en la
-- calle con rango alto sería un reseteo total). Y "Volver al estudio" para quien se atasca: tras una
-- espera, con cooldown y solo sin daño PvP reciente, para que no sirva para huir de una pelea.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatConfig = require(Shared.Config.Combat)
local StudioConfig = require(Shared.Config.Studio)
local Texts = require(Shared.Config.Texts)
local Net = require(Shared.Net.Net)
local RescueRemotes = require(Shared.Rescue.RescueRemotes)
local CharacterUtil = require(script.Parent.Parent.Util.CharacterUtil)
local CombatService = require(script.Parent.CombatService)
local NotifyService = require(script.Parent.NotifyService)
local PlotService = require(script.Parent.PlotService)

local RescueService = {}

local lastHome: { [Player]: number } = {}
local pending: { [Player]: boolean } = {}
local rescuing: { [Player]: boolean } = {}

local function hitSince(player: Player, since: number): boolean
	local hit = CombatService.lastHit(player)
	return hit ~= nil and hit.at >= since
end

function RescueService.requestHome(player: Player)
	if pending[player] then
		return
	end
	if not PlotService.getPlotIndex(player) then
		NotifyService.send(player, "Warning", Texts.Rescue.NoPlot)
		return
	end
	local now = os.clock()
	local wait = StudioConfig.HomeCooldownSeconds - (now - (lastHome[player] or -math.huge))
	if wait > 0 then
		NotifyService.send(player, "Info", string.format(Texts.Rescue.Cooldown, math.ceil(wait)))
		return
	end
	if hitSince(player, now - CombatConfig.CombatLogSeconds) then
		NotifyService.send(player, "Warning", Texts.Rescue.InCombat)
		return
	end
	-- Ligado al personaje actual: si muere o reaparece durante la espera, se anula.
	local character = player.Character
	if not character or not CharacterUtil.rootPart(player) then
		return
	end
	pending[player] = true
	NotifyService.send(player, "Info", string.format(Texts.Rescue.Going, StudioConfig.HomeDelaySeconds))
	task.delay(StudioConfig.HomeDelaySeconds, function()
		pending[player] = nil
		if player.Parent == nil or player.Character ~= character or not CharacterUtil.rootPart(player) then
			return
		end
		if hitSince(player, now) then
			NotifyService.send(player, "Warning", Texts.Rescue.Cancelled)
			return
		end
		lastHome[player] = os.clock()
		PlotService.teleportHome(player)
		NotifyService.send(player, "Success", Texts.Rescue.Done)
	end)
end

-- Lleva al jugador a su estudio, o al spawn de la calle si no tiene (sin recargar el personaje: eso
-- borraría el último golpe y daría escudo).
local function bringBack(player: Player, root: BasePart)
	root.AssemblyLinearVelocity = Vector3.zero
	if PlotService.getPlotIndex(player) then
		PlotService.teleportHome(player)
		return
	end
	for _, spawn in CollectionService:GetTagged("StreetSpawn") do
		if spawn:IsA("BasePart") then
			root.CFrame = spawn.CFrame + Vector3.new(0, StudioConfig.TeleportHeight, 0)
			return
		end
	end
end

local function checkFalls()
	for _, player in Players:GetPlayers() do
		local root = CharacterUtil.rootPart(player)
		if not root or root.Position.Y >= StudioConfig.RescueHeight or rescuing[player] then
			continue
		end
		-- Con daño PvP reciente, caer no salva: se muere y ResetService decide (cuenta como calle).
		if hitSince(player, os.clock() - CombatConfig.CombatLogSeconds) then
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.Health = 0
			end
			continue
		end
		rescuing[player] = true
		NotifyService.send(player, "Info", Texts.Rescue.Fell)
		task.spawn(function()
			bringBack(player, root)
			rescuing[player] = nil
		end)
	end
end

function RescueService.init() end

function RescueService.start()
	Net.onServerEvent(RescueRemotes.request(), { bucket = "Default", argTypes = {} }, function(player)
		RescueService.requestHome(player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastHome[player] = nil
		pending[player] = nil
		rescuing[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(StudioConfig.RescueCheckSeconds)
			checkFalls()
		end
	end)
end

return RescueService
