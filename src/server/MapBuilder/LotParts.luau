--!strict
-- Helpers para construir dentro de un solar en sus coordenadas locales (x = derecha, z = frente).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.MapLayoutConfig)
local Parts = require(script.Parent.Parts)
local PlotLayout = require(script.Parent.PlotLayout)

local LotParts = {}

export type Options = { canCollide: boolean?, decoration: boolean?, transparency: number? }

-- CFrame en un punto local del solar, a la altura `y`, mirando al frente del solar.
function LotParts.frame(lot: Config.Lot, offset: Config.Vec2, y: number): CFrame
	local world = PlotLayout.toWorld(lot.center, lot.facing, offset)
	local position = Vector3.new(world.x, y, world.z)
	return CFrame.lookAt(position, position + Parts.facing(lot.facing))
end

-- Caja apoyada en `bottom`, en coordenadas locales del solar.
function LotParts.box(
	parent: Instance,
	lot: Config.Lot,
	name: string,
	offset: Config.Vec2,
	size: Vector3,
	bottom: number,
	color: Config.RGB,
	material: string,
	options: Options?
): Part
	return Parts.part(parent, {
		name = name,
		size = size,
		cframe = LotParts.frame(lot, offset, bottom + size.Y / 2),
		color = Parts.color(color),
		material = Parts.material(material),
		canCollide = options and options.canCollide,
		decoration = options and options.decoration,
		transparency = options and options.transparency,
	})
end

-- Volumen invisible que cubre todo el solar (JobZone / SafeZone): no choca, no toca y se consulta.
function LotParts.volume(parent: Instance, lot: Config.Lot, name: string, height: number, bottom: number): Part
	local part = LotParts.box(
		parent,
		lot,
		name,
		{ x = 0, z = 0 },
		Vector3.new(lot.size.x, height, lot.size.z),
		bottom,
		Config.JobSiteStyle.clockIn.color,
		Config.PlotStudio.boundsMaterial,
		{ canCollide = false, transparency = 1 }
	)
	part.CanTouch = false
	part.CastShadow = false
	part.CanQuery = true
	return part
end

-- Cuatro muros alrededor de un rectángulo local, con un hueco centrado en el muro frontal.
function LotParts.walls(
	parent: Instance,
	lot: Config.Lot,
	prefix: string,
	center: Config.Vec2,
	size: Config.Vec2,
	height: number,
	thickness: number,
	gapWidth: number,
	bottom: number,
	color: Config.RGB,
	material: string
)
	local hx, hz = size.x / 2, size.z / 2
	local segment = (size.x - gapWidth) / 2
	type Piece = { name: string, offset: Config.Vec2, size: Vector3 }
	local pieces: { Piece } = {
		{
			name = "Back",
			offset = { x = center.x, z = center.z - hz + thickness / 2 },
			size = Vector3.new(size.x, height, thickness),
		},
		{
			name = "Left",
			offset = { x = center.x - hx + thickness / 2, z = center.z },
			size = Vector3.new(thickness, height, size.z),
		},
		{
			name = "Right",
			offset = { x = center.x + hx - thickness / 2, z = center.z },
			size = Vector3.new(thickness, height, size.z),
		},
		{
			name = "FrontL",
			offset = { x = center.x - gapWidth / 2 - segment / 2, z = center.z + hz - thickness / 2 },
			size = Vector3.new(segment, height, thickness),
		},
		{
			name = "FrontR",
			offset = { x = center.x + gapWidth / 2 + segment / 2, z = center.z + hz - thickness / 2 },
			size = Vector3.new(segment, height, thickness),
		},
	}
	for _, piece in pieces do
		LotParts.box(parent, lot, `{prefix}_{piece.name}`, piece.offset, piece.size, bottom, color, material)
	end
end

return LotParts
