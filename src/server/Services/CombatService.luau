--!strict
-- Combate cuerpo a cuerpo: cada personaje recibe una herramienta "Puños" generada por código. Al usarla
-- (Tool.Activated, que llega al servidor) el servidor elige el objetivo: el jugador vivo más cercano
-- dentro del alcance, en el cono frontal y con línea de visión. Valida cooldown, zonas seguras (2.1) y
-- escudo de reaparición, aplica el daño y apunta el golpe para atribuir la muerte (ResetService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatConfig = require(Shared.Config.Combat)
local Texts = require(Shared.Config.Texts)
local ResetRules = require(Shared.Combat.ResetRules)
local Signal = require(Shared.Util.Signal)
local CharacterUtil = require(script.Parent.Parent.Util.CharacterUtil)
local NotifyService = require(script.Parent.NotifyService)
local ZoneService = require(script.Parent.ZoneService)

local CombatService = {}

-- (victim, attacker) tras cada golpe PvP aplicado.
CombatService.hit = Signal.new() :: Signal.Signal<Player, Player>

local lastAttack: { [Player]: number } = {}
local lastHit: { [Player]: ResetRules.Hit } = {}

function CombatService.lastHit(player: Player): ResetRules.Hit?
	return lastHit[player]
end

-- Olvida el último golpe (la muerte ya se resolvió: un combat log posterior no la repite).
function CombatService.clearHit(player: Player)
	lastHit[player] = nil
end

function CombatService.isShielded(player: Player): boolean
	local untilTime = player:GetAttribute(CombatConfig.ShieldAttribute)
	return type(untilTime) == "number" and workspace:GetServerTimeNow() < untilTime
end

local function inSafeZone(root: BasePart): boolean
	return ZoneService.isSafePosition(root.Position)
end

-- ¿Hay línea de visión entre los dos personajes? (nada más en medio)
local function lineOfSight(from: BasePart, to: BasePart, ignore: { Instance }): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	-- Solo tapa lo sólido: los volúmenes invisibles (Bounds, JobZone) no cortan la visión.
	params.RespectCanCollide = true
	return workspace:Raycast(from.Position, to.Position - from.Position, params) == nil
end

-- Objetivo elegido por el servidor (el cliente no puede decir a quién pega): el más cercano al que se
-- puede dañar. Devuelve también si había alguien al alcance protegido por una zona segura.
local function findTarget(attacker: Player, root: BasePart): (Player?, BasePart?, boolean)
	local best: Player?, bestRoot: BasePart?, bestDistance = nil, nil, math.huge
	local attackerSafe = inSafeZone(root)
	local blockedBySafeZone = false
	local look = root.CFrame.LookVector
	for _, other in Players:GetPlayers() do
		local otherRoot = if other ~= attacker then CharacterUtil.rootPart(other) else nil
		if otherRoot then
			local offset = otherRoot.Position - root.Position
			local distance = offset.Magnitude
			local facing = distance > 0 and look:Dot(offset.Unit) >= CombatConfig.ConeDot
			local ignore = { attacker.Character :: Instance, other.Character :: Instance }
			local candidate = distance <= CombatConfig.Range
				and distance < bestDistance
				and facing
				and lineOfSight(root, otherRoot, ignore)
			if candidate then
				local victimSafe = inSafeZone(otherRoot)
				if ResetRules.canDamage(attackerSafe, victimSafe, CombatService.isShielded(other)) then
					best, bestRoot, bestDistance = other, otherRoot, distance
				elseif attackerSafe or victimSafe then
					blockedBySafeZone = true
				end
			end
		end
	end
	return best, bestRoot, blockedBySafeZone
end

function CombatService.attack(attacker: Player)
	local now = os.clock()
	if now - (lastAttack[attacker] or 0) < CombatConfig.Cooldown then
		return
	end
	local root = CharacterUtil.rootPart(attacker)
	if not root then
		return
	end
	lastAttack[attacker] = now
	-- Atacar quita el propio escudo de reaparición.
	attacker:SetAttribute(CombatConfig.ShieldAttribute, nil)
	local victim, victimRoot, blocked = findTarget(attacker, root)
	if not victim or not victimRoot then
		if blocked then
			NotifyService.send(attacker, "Info", Texts.Combat.SafeZoneBlocked)
		end
		return
	end
	local character = victim.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	lastHit[victim] = { attackerId = attacker.UserId, at = os.clock() }
	humanoid:TakeDamage(CombatConfig.Damage)
	CombatService.hit.fire(victim, attacker)
end

local function giveTool(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack or backpack:FindFirstChild(Texts.Combat.ToolName) then
		return
	end
	local tool = Instance.new("Tool")
	tool.Name = Texts.Combat.ToolName
	tool.ToolTip = Texts.Combat.ToolTip
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	tool.Activated:Connect(function()
		-- Solo cuenta si la herramienta está equipada por su dueño.
		if tool.Parent == player.Character then
			CombatService.attack(player)
		end
	end)
	tool.Parent = backpack
end

function CombatService.init() end

function CombatService.start()
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function()
			-- Escudo de reaparición y golpes viejos olvidados.
			lastHit[player] = nil
			player:SetAttribute(
				CombatConfig.ShieldAttribute,
				workspace:GetServerTimeNow() + CombatConfig.RespawnShieldSeconds
			)
			task.defer(giveTool, player)
		end)
		if player.Character then
			task.defer(giveTool, player)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		lastAttack[player] = nil
		-- lastHit se limpia después: ResetService lo consulta al salir (combat log).
		task.defer(function()
			lastHit[player] = nil
		end)
	end)
end

return CombatService
