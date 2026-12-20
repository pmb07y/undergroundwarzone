--!strict
-- Zona segura (sección 2.1): cada CheckInterval marca en el servidor el atributo InSafeZone del jugador
-- si su personaje está dentro de cualquier Part con un tag de Zones.SafeTags (Bounds de las parcelas,
-- JobZone, SafeZone). Usa consultas espaciales (GetPartBoundsInBox filtrado a esos volúmenes), no
-- Touched. La calle es zona PvP. Sin personaje (muerto, cargando) se conserva el último valor.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ZonesConfig = require(Shared.Config.Zones)
local Signal = require(Shared.Util.Signal)
local CharacterUtil = require(script.Parent.Parent.Util.CharacterUtil)

local PROBE = Vector3.new(ZonesConfig.ProbeSize.x, ZonesConfig.ProbeSize.y, ZonesConfig.ProbeSize.z)

local ZoneService = {}

-- (player, inSafeZone) cuando cambia.
ZoneService.safeZoneChanged = Signal.new() :: Signal.Signal<Player, boolean>

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include

-- La consulta solo mira los volúmenes seguros (deben tener CanQuery = true).
local function collect()
	local volumes: { Instance } = {}
	for _, tag in ZonesConfig.SafeTags do
		for _, part in CollectionService:GetTagged(tag) do
			if part:IsA("BasePart") then
				table.insert(volumes, part)
			end
		end
	end
	overlap.FilterDescendantsInstances = volumes
end

function ZoneService.isSafe(player: Player): boolean
	return player:GetAttribute(ZonesConfig.Attribute) == true
end

-- ¿Está la posición en alguna zona segura? (lo usará el combate para validar en el momento)
function ZoneService.isSafePosition(position: Vector3): boolean
	return #workspace:GetPartBoundsInBox(CFrame.new(position), PROBE, overlap) > 0
end

local function update(player: Player)
	local root = CharacterUtil.rootPart(player)
	if not root then
		return
	end
	local safe = ZoneService.isSafePosition(root.Position)
	if player:GetAttribute(ZonesConfig.Attribute) ~= safe then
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
