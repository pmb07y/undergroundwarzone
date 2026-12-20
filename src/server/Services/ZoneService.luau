--!strict
-- Zona segura: cada CheckInterval marca en el servidor el atributo InSafeZone del jugador si su
-- personaje está dentro de cualquier Part con un tag de Zones.SafeTags (parcelas, JobZone, SafeZone).
-- La calle es zona PvP. El combate (Fase 6) lee este atributo; el cliente no puede cambiarlo.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ZonesConfig = require(Shared.Config.Zones)
local Signal = require(Shared.Util.Signal)
local CharacterUtil = require(script.Parent.Parent.Util.CharacterUtil)

local ZoneService = {}

-- (player, inSafeZone) cuando cambia.
ZoneService.safeZoneChanged = Signal.new() :: Signal.Signal<Player, boolean>

local volumes: { BasePart } = {}

local function collect()
	table.clear(volumes)
	for _, tag in ZonesConfig.SafeTags do
		for _, part in CollectionService:GetTagged(tag) do
			if part:IsA("BasePart") then
				table.insert(volumes, part)
			end
		end
	end
end

function ZoneService.isSafe(player: Player): boolean
	return player:GetAttribute(ZonesConfig.Attribute) == true
end

-- ¿Está la posición en alguna zona segura? (lo usará el combate para validar en el momento)
function ZoneService.isSafePosition(position: Vector3): boolean
	for _, volume in volumes do
		if CharacterUtil.insidePart(volume, position) then
			return true
		end
	end
	return false
end

local function update(player: Player)
	local root = CharacterUtil.rootPart(player)
	local safe = root ~= nil and ZoneService.isSafePosition(root.Position)
	if ZoneService.isSafe(player) ~= safe then
		player:SetAttribute(ZonesConfig.Attribute, safe)
		ZoneService.safeZoneChanged.fire(player, safe)
	end
end

function ZoneService.init() end

function ZoneService.start()
	collect()
	-- Zonas añadidas o quitadas después (modelos manuales, Fase 6): se recogen de nuevo.
	for _, tag in ZonesConfig.SafeTags do
		CollectionService:GetInstanceAddedSignal(tag):Connect(collect)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(collect)
	end
	task.spawn(function()
		while true do
			task.wait(ZonesConfig.CheckInterval)
			for _, player in Players:GetPlayers() do
				update(player)
			end
		end
	end)
end

return ZoneService
