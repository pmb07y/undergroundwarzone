--!strict
-- Calles, aceras, plaza central (zona de encuentro), pasos de cebra, suelo, límites y SpawnLocation.
-- Todo esto es calle: zona PvP, sin volúmenes seguros.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.MapLayoutConfig)
local LayoutMath = require(script.Parent.LayoutMath)
local Parts = require(script.Parent.Parts)

local Streets = {}

local Heights = Config.Heights

local function buildGround(folder: Instance)
	local ground = Config.Ground
	if Parts.claim(folder, "Ground", "Streets/Ground") then
		Parts.slab(
			folder,
			"Ground",
			{ x = 0, z = 0 },
			ground.size,
			Heights.groundTop,
			ground.thickness,
			ground.color,
			ground.material
		)
	end
end

local function buildBoundary(folder: Instance)
	local size = Config.Ground.size
	local boundary = Config.Boundary
	local t = boundary.thickness
	local walls = {
		{ name = "Boundary_N", center = { x = 0, z = -size.z / 2 + t / 2 }, size = { x = size.x, z = t } },
		{ name = "Boundary_S", center = { x = 0, z = size.z / 2 - t / 2 }, size = { x = size.x, z = t } },
		{ name = "Boundary_W", center = { x = -size.x / 2 + t / 2, z = 0 }, size = { x = t, z = size.z } },
		{ name = "Boundary_E", center = { x = size.x / 2 - t / 2, z = 0 }, size = { x = t, z = size.z } },
	}
	for _, wall in walls do
		if Parts.claim(folder, wall.name, `Props/{wall.name}`) then
			Parts.wall(
				folder,
				wall.name,
				wall.center,
				wall.size,
				Heights.groundTop,
				boundary.height,
				boundary.color,
				boundary.material
			)
		end
	end
end

local function buildRoads(folder: Instance)
	local style = Config.RoadStyle
	for _, road in Config.Roads do
		if Parts.claim(folder, road.name, `Streets/{road.name}`) then
			local part = Parts.slab(
				folder,
				road.name,
				road.center,
				road.size,
				Heights.roadTop,
				Heights.roadThickness,
				style.color,
				style.material
			)
			Parts.mark(part, { "Road" })
		end
		for _, sidewalk in LayoutMath.sidewalks(road, style.sidewalkWidth) do
			if Parts.claim(folder, sidewalk.name, `Streets/{sidewalk.name}`) then
				Parts.slab(
					folder,
					sidewalk.name,
					sidewalk.center,
					sidewalk.size,
					Heights.sidewalkTop,
					Heights.sidewalkThickness,
					style.sidewalkColor,
					style.sidewalkMaterial
				)
			end
		end
	end
end

local function buildPlaza(folder: Instance)
	local plaza = Config.Plaza
	if not Parts.claim(folder, plaza.name, `Streets/{plaza.name}`) then
		return
	end
	local model = Parts.model(folder, plaza.name, { "MeetingZone" })
	Parts.slab(
		model,
		"Floor",
		plaza.center,
		plaza.size,
		Heights.sidewalkTop,
		Heights.sidewalkThickness,
		plaza.color,
		plaza.material
	)
	local monument = Parts.model(model, "Monument")
	local baseSize = Parts.vec3(plaza.monumentBaseSize)
	Parts.part(monument, {
		name = "Base",
		size = baseSize,
		cframe = CFrame.new(Parts.at(plaza.center, Heights.sidewalkTop + baseSize.Y / 2)),
		color = Parts.color(plaza.monumentBaseColor),
		material = Parts.material(plaza.monumentBaseMaterial),
	})
	local pillarSize = Parts.vec3(plaza.monumentSize)
	Parts.part(monument, {
		name = "Pillar",
		size = pillarSize,
		cframe = CFrame.new(Parts.at(plaza.center, Heights.sidewalkTop + baseSize.Y + pillarSize.Y / 2)),
		color = Parts.color(plaza.monumentColor),
		material = Parts.material(plaza.monumentMaterial),
	})
end

local function buildCrosswalks(folder: Instance)
	local style = Config.CrosswalkStyle
	local color = Parts.color(style.color)
	local material = Parts.material(Config.RoadStyle.material)
	for _, crosswalk in Config.Crosswalks do
		if Parts.claim(folder, crosswalk.name, `Streets/{crosswalk.name}`) then
			local model = Parts.model(folder, crosswalk.name)
			for _, stripe in LayoutMath.crosswalkStripes(Config, crosswalk) do
				Parts.part(model, {
					name = stripe.name,
					size = Vector3.new(stripe.size.x, Heights.stripeThickness, stripe.size.z),
					cframe = CFrame.new(Parts.at(stripe.center, Heights.stripeTop - Heights.stripeThickness / 2)),
					color = color,
					material = material,
					canCollide = false,
					decoration = true,
				})
			end
		end
	end
end

local function buildSpawns(folder: Instance)
	local style = Config.SpawnStyle
	for _, spawn in Config.StreetSpawns do
		if Parts.claim(folder, spawn.name, `Streets/{spawn.name}`) then
			local size = Parts.vec3(spawn.size)
			local location = Instance.new("SpawnLocation")
			location.Name = spawn.name
			location.Anchored = true
			location.Neutral = true
			location.Duration = style.forceFieldDuration
			location.Size = size
			location.CFrame = CFrame.new(Parts.at(spawn.center, Heights.sidewalkTop + size.Y / 2))
			location.Color = Parts.color(style.color)
			location.Material = Parts.material(style.material)
			location.Transparency = style.transparency
			location.TopSurface = Enum.SurfaceType.Smooth
			Parts.mark(location, { "StreetSpawn" })
			location.Parent = folder
		end
	end
end

function Streets.build(folders: { [string]: Instance })
	local streets = folders.Streets
	buildGround(streets)
	buildBoundary(folders.Props)
	buildRoads(streets)
	buildPlaza(streets)
	buildCrosswalks(streets)
	buildSpawns(streets)
end

return Streets
