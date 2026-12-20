--!strict
-- Helpers de construcción: Parts/Models con nombre, tags, atributos y Generated = true,
-- y la regla de respeto a modelos hechos a mano (claim).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.MapLayoutConfig)

type Vec2 = Config.Vec2
type Vec3 = Config.Vec3
type RGB = Config.RGB
type Facing = Config.Facing

export type AttributeValue = string | number | boolean

export type PartSpec = {
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	transparency: number?,
	canCollide: boolean?,
	-- Decoración pequeña: sin Touched ni sombras, por rendimiento.
	decoration: boolean?,
}

export type KeptPiece = { instance: Instance, path: string }

local MATERIALS: { [string]: Enum.Material } = {
	Asphalt = Enum.Material.Asphalt,
	Brick = Enum.Material.Brick,
	CorrodedMetal = Enum.Material.CorrodedMetal,
	DiamondPlate = Enum.Material.DiamondPlate,
	Fabric = Enum.Material.Fabric,
	Glass = Enum.Material.Glass,
	Grass = Enum.Material.Grass,
	Ground = Enum.Material.Ground,
	LeafyGrass = Enum.Material.LeafyGrass,
	Granite = Enum.Material.Granite,
	Concrete = Enum.Material.Concrete,
	Marble = Enum.Material.Marble,
	Metal = Enum.Material.Metal,
	Neon = Enum.Material.Neon,
	Pavement = Enum.Material.Pavement,
	Plastic = Enum.Material.Plastic,
	Slate = Enum.Material.Slate,
	SmoothPlastic = Enum.Material.SmoothPlastic,
	Wood = Enum.Material.Wood,
	WoodPlanks = Enum.Material.WoodPlanks,
}

local FONTS: { [string]: Enum.Font } = {
	GothamBold = Enum.Font.GothamBold,
	GothamBlack = Enum.Font.GothamBlack,
	Arcade = Enum.Font.Arcade,
}

local FACING: { [Facing]: Vector3 } = {
	N = Vector3.new(0, 0, -1),
	S = Vector3.new(0, 0, 1),
	E = Vector3.new(1, 0, 0),
	W = Vector3.new(-1, 0, 0),
}

local Parts = {}

local kept: { KeptPiece } = {}

function Parts.color(value: RGB): Color3
	return Color3.fromRGB(value.r, value.g, value.b)
end

function Parts.material(name: string): Enum.Material
	local material = MATERIALS[name]
	if not material then
		error(`[MapBuilder] material desconocido en MapLayoutConfig: {name}`)
	end
	return material
end

function Parts.font(name: string): Enum.Font
	return FONTS[name] or Enum.Font.GothamBold
end

function Parts.vec3(value: Vec3): Vector3
	return Vector3.new(value.x, value.y, value.z)
end

-- Punto del plano XZ a la altura indicada.
function Parts.at(point: Vec2, y: number): Vector3
	return Vector3.new(point.x, y, point.z)
end

function Parts.facing(facing: Facing): Vector3
	return FACING[facing]
end

function Parts.mark(instance: Instance, tags: { string }?, attributes: { [string]: AttributeValue }?)
	instance:SetAttribute("Generated", true)
	if tags then
		for _, tag in tags do
			CollectionService:AddTag(instance, tag)
		end
	end
	if attributes then
		for key, value in attributes do
			instance:SetAttribute(key, value)
		end
	end
end

-- Carpeta contenedora (Map y sus subcarpetas). No lleva Generated: clear() no la borra entera,
-- para no arrastrar modelos hechos a mano que vivan dentro.
function Parts.container(parent: Instance, name: string): Instance
	local existing = parent:FindFirstChild(name)
	if existing then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder:SetAttribute("MapContainer", true)
	folder.Parent = parent
	return folder
end

-- Decide si se construye una pieza en parent/name:
--   * desactivada en ManualOverrides → no;
--   * existe sin Generated o con ManualModel → se respeta (se valida después);
--   * existe con Generated → se destruye y se regenera.
function Parts.claim(parent: Instance, name: string, path: string): boolean
	local existing = parent:FindFirstChild(name)
	if Config.ManualOverrides[path] then
		if existing then
			table.insert(kept, { instance = existing, path = path })
		end
		return false
	end
	if existing then
		local generated = existing:GetAttribute("Generated") == true
		local manual = existing:GetAttribute("ManualModel") == true
		if manual or not generated then
			table.insert(kept, { instance = existing, path = path })
			return false
		end
		existing:Destroy()
	end
	return true
end

function Parts.keptPieces(): { KeptPiece }
	return table.clone(kept)
end

function Parts.resetKept()
	table.clear(kept)
end

function Parts.model(
	parent: Instance,
	name: string,
	tags: { string }?,
	attributes: { [string]: AttributeValue }?
): Model
	local model = Instance.new("Model")
	model.Name = name
	Parts.mark(model, tags, attributes)
	model.Parent = parent
	return model
end

function Parts.part(parent: Instance, spec: PartSpec): Part
	local part = Instance.new("Part")
	part.Name = spec.name
	part.Anchored = true
	part.Size = spec.size
	part.CFrame = spec.cframe
	part.Color = spec.color
	part.Material = spec.material
	part.Transparency = spec.transparency or 0
	part.CanCollide = if spec.canCollide == nil then true else spec.canCollide
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if spec.decoration then
		part.CanTouch = false
		part.CastShadow = false
	end
	Parts.mark(part)
	part.Parent = parent
	return part
end

-- Losa horizontal (suelo, calzada, acera, solar) dada su cara superior y su grosor.
function Parts.slab(
	parent: Instance,
	name: string,
	center: Vec2,
	size: Vec2,
	top: number,
	thickness: number,
	color: RGB,
	material: string
): Part
	return Parts.part(parent, {
		name = name,
		size = Vector3.new(size.x, thickness, size.z),
		cframe = CFrame.new(center.x, top - thickness / 2, center.z),
		color = Parts.color(color),
		material = Parts.material(material),
	})
end

-- Muro vertical apoyado en el suelo.
function Parts.wall(
	parent: Instance,
	name: string,
	center: Vec2,
	size: Vec2,
	baseY: number,
	height: number,
	color: RGB,
	material: string
): Part
	return Parts.part(parent, {
		name = name,
		size = Vector3.new(size.x, height, size.z),
		cframe = CFrame.new(center.x, baseY + height / 2, center.z),
		color = Parts.color(color),
		material = Parts.material(material),
	})
end

-- Farola: poste, brazo hacia la calzada y lámpara de neón con PointLight.
function Parts.streetLight(parent: Instance, name: string, base: Vector3, toward: Vector3): Model
	local style = Config.StreetLightStyle
	local model = Parts.model(parent, name, { "StreetLight" })
	local poleColor = Parts.color(style.poleColor)
	local poleMaterial = Parts.material(style.poleMaterial)
	local up = Vector3.yAxis
	Parts.part(model, {
		name = "Pole",
		size = Vector3.new(style.poleWidth, style.poleHeight, style.poleWidth),
		cframe = CFrame.new(base + up * (style.poleHeight / 2)),
		color = poleColor,
		material = poleMaterial,
		decoration = true,
	})
	local armCenter = base + up * style.poleHeight + toward * (style.armLength / 2)
	Parts.part(model, {
		name = "Arm",
		size = Vector3.new(style.armThickness, style.armThickness, style.armLength),
		cframe = CFrame.lookAt(armCenter, armCenter + toward),
		color = poleColor,
		material = poleMaterial,
		canCollide = false,
		decoration = true,
	})
	local lampSize = Parts.vec3(style.lampSize)
	local lampCenter = base + up * (style.poleHeight - lampSize.Y / 2) + toward * style.armLength
	local lamp = Parts.part(model, {
		name = "Lamp",
		size = lampSize,
		cframe = CFrame.lookAt(lampCenter, lampCenter + toward),
		color = Parts.color(style.lampColor),
		material = Parts.material(style.lampMaterial),
		canCollide = false,
		decoration = true,
	})
	local light = Instance.new("PointLight")
	light.Color = Parts.color(style.lightColor)
	light.Range = style.lightRange
	light.Brightness = style.lightBrightness
	light.Parent = lamp
	return model
end

return Parts
