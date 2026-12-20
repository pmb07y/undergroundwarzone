--!strict
-- Las 16 parcelas Plot_1..16 (zona segura) sobre sus solares: muros con puerta, Bounds, Spawn, mesa de
-- mezclas (MixingDesk), rack de GPUs (GpuSlots/Slot_N), sofá y zona de bebida (LeanStation).
-- Todas las medidas salen de MapLayoutConfig.PlotStudio; la orientación, del `facing` del solar.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.MapLayoutConfig)
local Parts = require(script.Parent.Parts)
local PlotLayout = require(script.Parent.PlotLayout)

local Plots = {}

local Studio = Config.PlotStudio
local Heights = Config.Heights

type Vec2 = Config.Vec2

local function frame(lot: Config.Lot, offset: Vec2, y: number): CFrame
	local world = PlotLayout.toWorld(lot.center, lot.facing, offset)
	local position = Vector3.new(world.x, y, world.z)
	-- LookVector = frente del solar, así el eje X de la Part es la "derecha" local.
	return CFrame.lookAt(position, position + Parts.facing(lot.facing))
end

local function box(
	parent: Instance,
	lot: Config.Lot,
	name: string,
	offset: Vec2,
	size: Vector3,
	bottom: number,
	color: Config.RGB,
	material: string,
	options: { canCollide: boolean?, decoration: boolean?, transparency: number? }?
): Part
	return Parts.part(parent, {
		name = name,
		size = size,
		cframe = frame(lot, offset, bottom + size.Y / 2),
		color = Parts.color(color),
		material = Parts.material(material),
		canCollide = options and options.canCollide,
		decoration = options and options.decoration,
		transparency = options and options.transparency,
	})
end

local function buildWalls(model: Model, lot: Config.Lot, floor: number)
	local t, h = Studio.wallThickness, Studio.wallHeight
	local half = { x = lot.size.x / 2, z = lot.size.z / 2 }
	local frontZ = PlotLayout.frontWallZ(Config)
	local depth = frontZ + half.z
	local sideZ = (frontZ - half.z) / 2
	local segment = (lot.size.x - Studio.doorWidth) / 2
	local segmentX = Studio.doorWidth / 2 + segment / 2
	local walls = {
		{ name = "Wall_Back", offset = { x = 0, z = -half.z + t / 2 }, size = Vector3.new(lot.size.x, h, t) },
		{ name = "Wall_Left", offset = { x = -half.x + t / 2, z = sideZ }, size = Vector3.new(t, h, depth) },
		{ name = "Wall_Right", offset = { x = half.x - t / 2, z = sideZ }, size = Vector3.new(t, h, depth) },
		{ name = "Wall_FrontL", offset = { x = -segmentX, z = frontZ - t / 2 }, size = Vector3.new(segment, h, t) },
		{ name = "Wall_FrontR", offset = { x = segmentX, z = frontZ - t / 2 }, size = Vector3.new(segment, h, t) },
	}
	for _, wall in walls do
		box(model, lot, wall.name, wall.offset, wall.size, floor, Studio.wallColor, Studio.wallMaterial)
		-- Franja de neón encima de cada muro: el estudio se reconoce de noche.
		box(
			model,
			lot,
			`Trim_{wall.name}`,
			wall.offset,
			Vector3.new(wall.size.X, Studio.trimHeight, wall.size.Z),
			floor + h,
			Studio.trimColor,
			Studio.trimMaterial,
			{ decoration = true }
		)
	end
	local lintelHeight = h - Studio.doorHeight
	box(
		model,
		lot,
		"Wall_Lintel",
		{ x = 0, z = frontZ - t / 2 },
		Vector3.new(Studio.doorWidth, lintelHeight, t),
		floor + Studio.doorHeight,
		Studio.wallColor,
		Studio.wallMaterial
	)
	box(
		model,
		lot,
		"Door",
		{ x = 0, z = frontZ - t / 2 },
		Vector3.new(Studio.doorWidth, Studio.trimHeight, t + Studio.doorFrameOverhang),
		floor + Studio.doorHeight - Studio.trimHeight,
		Studio.doorFrameColor,
		Studio.trimMaterial,
		{ canCollide = false, decoration = true }
	)
end

local function buildRack(model: Model, lot: Config.Lot, floor: number)
	local rack = Studio.gpuRack
	local width = rack.slots * rack.spacing
	box(
		model,
		lot,
		"Rack",
		rack.offset,
		Vector3.new(width, rack.baseHeight, rack.slotSize.z + rack.baseDepthMargin),
		floor,
		rack.baseColor,
		rack.baseMaterial
	)
	local slots = Instance.new("Folder")
	slots.Name = "GpuSlots"
	Parts.mark(slots)
	slots.Parent = model
	for index, offset in PlotLayout.slotOffsets(Config) do
		local slot = box(
			slots,
			lot,
			`Slot_{index}`,
			offset,
			Parts.vec3(rack.slotSize),
			floor + rack.baseHeight,
			rack.slotColor,
			rack.slotMaterial
		)
		slot:SetAttribute("SlotIndex", index)
	end
end

local function buildSofa(model: Model, lot: Config.Lot, floor: number)
	local sofa = Studio.sofa
	local container = Parts.model(model, "Sofa")
	local seatSize = Parts.vec3(sofa.seatSize)
	local _, right = PlotLayout.axes(lot.facing)
	for index = 1, sofa.seats do
		local offset = { x = sofa.offset.x, z = sofa.offset.z + (index - (sofa.seats + 1) / 2) * sofa.seatSpacing }
		local world = PlotLayout.toWorld(lot.center, lot.facing, offset)
		local position = Vector3.new(world.x, floor + seatSize.Y / 2, world.z)
		local seat = Instance.new("Seat")
		seat.Name = `Seat_{index}`
		seat.Anchored = true
		seat.Size = seatSize
		-- El asiento mira hacia el centro del estudio (la "izquierda" local del sofá).
		seat.CFrame = CFrame.lookAt(position, position - Vector3.new(right.x, 0, right.z))
		seat.Color = Parts.color(sofa.color)
		seat.Material = Parts.material(sofa.material)
		seat.TopSurface = Enum.SurfaceType.Smooth
		Parts.mark(seat)
		seat.Parent = container
	end
	box(
		container,
		lot,
		"Back",
		{ x = sofa.offset.x + sofa.seatSize.x / 2 + sofa.backSize.x / 2, z = sofa.offset.z },
		Parts.vec3(sofa.backSize),
		floor,
		sofa.color,
		sofa.material
	)
end

local function buildPlot(folder: Instance, lot: Config.Lot)
	local name = `Plot_{lot.plotIndex}`
	if not Parts.claim(folder, name, `Plots/{name}`) then
		return
	end
	local floor = Heights.lotTop
	local model = Parts.model(folder, name, { "Plot" }, { PlotIndex = lot.plotIndex or 0, LotId = lot.id })

	local bounds = box(
		model,
		lot,
		"Bounds",
		{ x = 0, z = 0 },
		Vector3.new(lot.size.x, Studio.boundsHeight, lot.size.z),
		floor,
		Config.LotStyle.Plot.color,
		Studio.boundsMaterial,
		{ canCollide = false, transparency = 1 }
	)
	bounds.CanTouch = false
	bounds.CastShadow = false
	-- Se consulta con GetPartBoundsInBox / GetPartsInPart (Fase 6).
	bounds.CanQuery = true
	CollectionService:AddTag(bounds, "PlotBounds")

	buildWalls(model, lot, floor)
	local spawnStyle = Studio.spawn
	box(
		model,
		lot,
		"Spawn",
		spawnStyle.offset,
		Parts.vec3(spawnStyle.size),
		floor,
		spawnStyle.color,
		spawnStyle.material,
		{ canCollide = false, decoration = true, transparency = spawnStyle.transparency }
	)

	local desk = Studio.mixingDesk
	local deskPart = box(model, lot, "MixingDesk", desk.offset, Parts.vec3(desk.size), floor, desk.color, desk.material)
	CollectionService:AddTag(deskPart, "MixingDesk")
	deskPart:SetAttribute("PlotIndex", lot.plotIndex or 0)
	box(
		model,
		lot,
		"Screen",
		{ x = desk.offset.x, z = desk.offset.z - desk.size.z / 2 },
		Parts.vec3(desk.screenSize),
		floor + desk.size.y,
		desk.screenColor,
		desk.screenMaterial,
		{ decoration = true }
	)

	buildRack(model, lot, floor)
	buildSofa(model, lot, floor)

	local lean = Studio.leanStation
	local station = box(model, lot, "LeanStation", lean.offset, Parts.vec3(lean.size), floor, lean.color, lean.material)
	CollectionService:AddTag(station, "LeanStation")
	station:SetAttribute("PlotIndex", lot.plotIndex or 0)
end

function Plots.build(folders: { [string]: Instance })
	for _, lot in Config.Lots do
		if lot.lotType == "Plot" then
			buildPlot(folders.Plots, lot)
		end
	end
end

return Plots
