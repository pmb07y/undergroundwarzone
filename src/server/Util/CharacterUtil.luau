--!strict
-- Helpers de servidor sobre el personaje y volúmenes: posición fiable (personaje vivo), distancias y
-- "¿está dentro de esta Part?". Los usan JobService y los módulos de trabajo.

local CharacterUtil = {}

-- HumanoidRootPart del personaje vivo, o nil (sin personaje, muerto o cargando).
function CharacterUtil.rootPart(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

function CharacterUtil.distanceTo(player: Player, target: BasePart): number
	local root = CharacterUtil.rootPart(player)
	return if root then (root.Position - target.Position).Magnitude else math.huge
end

-- ¿Está la posición dentro del volumen de la Part (en su espacio local, admite giros)?
function CharacterUtil.insidePart(part: BasePart, position: Vector3): boolean
	local localPos = part.CFrame:PointToObjectSpace(position)
	local half = part.Size / 2
	return math.abs(localPos.X) <= half.X and math.abs(localPos.Y) <= half.Y and math.abs(localPos.Z) <= half.Z
end

-- La Part más cercana al jugador de una lista, o nil si la lista está vacía o no hay personaje.
function CharacterUtil.nearest(player: Player, parts: { BasePart }): BasePart?
	local best: BasePart?, bestDistance = nil, math.huge
	for _, part in parts do
		local distance = CharacterUtil.distanceTo(player, part)
		if distance < bestDistance then
			best, bestDistance = part, distance
		end
	end
	return best
end

return CharacterUtil
