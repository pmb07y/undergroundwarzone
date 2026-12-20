--!strict
-- Los 4 locales de trabajo sobre sus solares: cada uno es Map.JobSites.<JobId> (Model) con una JobZone
-- (zona segura, cubre todo el solar), un JobClockIn dentro y el contenido propio del trabajo.
-- FastFood y Construction se construyen aquí; Gardening y HouseCleaning en Park.luau y Houses.luau.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.MapLayoutConfig)
local Houses = require(script.Parent.Houses)
local LotParts = require(script.Parent.LotParts)
local Park = require(script.Parent.Park)
local Parts = require(script.Parent.Parts)

local JobSites = {}

local Style = Config.JobSiteStyle
local FLOOR = Config.Heights.lotTop

local function tagged(part: Instance, tag: string, jobId: string): Instance
	CollectionService:AddTag(part, tag)
	part:SetAttribute("JobId", jobId)
	return part
end

local function buildFastFood(model: Model, lot: Config.Lot)
	local cfg = Config.FastFood
	local building = cfg.building
	LotParts.box(
		model,
		lot,
		"Floor",
		building.offset,
		Vector3.new(building.size.x, Config.JobSiteStyle.floorThickness, building.size.z),
		FLOOR,
		cfg.floor.color,
		cfg.floor.material,
		{ decoration = true }
	)
	-- Fondo y lados de ladrillo; el frente es de cristal con el hueco de entrada.
	local hx, hz = building.size.x / 2, building.size.z / 2
	local t = Style.wallThickness
	local walls = {
		{
			name = "Wall_Back",
			offset = { x = building.offset.x, z = building.offset.z - hz + t / 2 },
			size = Vector3.new(building.size.x, Style.wallHeight, t),
		},
		{
			name = "Wall_Left",
			offset = { x = building.offset.x - hx + t / 2, z = building.offset.z },
			size = Vector3.new(t, Style.wallHeight, building.size.z),
		},
		{
			name = "Wall_Right",
			offset = { x = building.offset.x + hx - t / 2, z = building.offset.z },
			size = Vector3.new(t, Style.wallHeight, building.size.z),
		},
	}
	for _, wall in walls do
		LotParts.box(model, lot, wall.name, wall.offset, wall.size, FLOOR, Style.wallColor, Style.wallMaterial)
	end
	local segment = (building.size.x - cfg.entranceWidth) / 2
	for index, side in { -1, 1 } do
		local glass = LotParts.box(
			model,
			lot,
			`Glass_{index}`,
			{ x = building.offset.x + side * (cfg.entranceWidth / 2 + segment / 2), z = building.offset.z + hz - t / 2 },
			Vector3.new(segment, Style.wallHeight, t),
			FLOOR,
			cfg.glassColor,
			"Glass",
			{ transparency = cfg.glassTransparency }
		)
		glass.CastShadow = false
	end
	for _, piece in { cfg.counter, cfg.kitchen } do
		LotParts.box(model, lot, piece.name, piece.offset, Parts.vec3(piece.size), FLOOR, piece.color, piece.material)
	end
	local station = cfg.friesStation
	tagged(
		LotParts.box(
			model,
			lot,
			station.name,
			station.offset,
			Parts.vec3(station.size),
			FLOOR,
			station.color,
			station.material
		),
		"FriesStation",
		"FastFood"
	)
end

local function buildConstruction(model: Model, lot: Config.Lot)
	local cfg = Config.Construction
	LotParts.box(
		model,
		lot,
		"Ground",
		{ x = 0, z = 0 },
		Vector3.new(lot.size.x, Config.JobSiteStyle.floorThickness, lot.size.z),
		FLOOR,
		cfg.ground.color,
		cfg.ground.material,
		{ decoration = true }
	)
	LotParts.walls(
		model,
		lot,
		"Fence",
		{ x = 0, z = 0 },
		lot.size,
		cfg.fenceHeight,
		cfg.fenceThickness,
		cfg.gateWidth,
		FLOOR,
		cfg.fenceColor,
		cfg.fenceMaterial
	)
	local pointSize = Parts.vec3(cfg.pointSize)
	for index, offset in cfg.pickups do
		local point =
			LotParts.box(model, lot, `Pickup_{index}`, offset, pointSize, FLOOR, cfg.pickupColor, cfg.pointMaterial)
		tagged(point, "MaterialPickup", "Construction")
		point:SetAttribute("PointIndex", index)
		-- Pila de material junto al punto (decoración).
		local pile = cfg.pile
		for layer = 1, pile.layers do
			LotParts.box(
				model,
				lot,
				`Pile_{index}_{layer}`,
				{ x = offset.x - pile.gap, z = offset.z },
				Parts.vec3(pile.size),
				FLOOR + (layer - 1) * pile.size.y,
				pile.color,
				pile.material,
				{ decoration = true }
			)
		end
	end
	for index, offset in cfg.dropoffs do
		local point =
			LotParts.box(model, lot, `Dropoff_{index}`, offset, pointSize, FLOOR, cfg.dropoffColor, cfg.pointMaterial)
		tagged(point, "MaterialDropoff", "Construction")
		point:SetAttribute("PointIndex", index)
	end
	local scaffold = cfg.scaffold
	LotParts.box(
		model,
		lot,
		"Scaffold",
		scaffold.offset,
		Parts.vec3(scaffold.size),
		FLOOR,
		scaffold.color,
		scaffold.material
	)
end

-- Las casas de limpieza (Map.Houses) son piezas propias: se construyen aparte, aunque el local
-- HouseCleaning se haya sustituido por un modelo manual.
local SITE_BUILDERS: { [string]: (model: Model, lot: Config.Lot) -> () } = {
	FastFood = buildFastFood,
	Construction = buildConstruction,
	Gardening = Park.build,
}

local CLOCK_IN_OFFSETS: { [string]: Config.Vec2 } = {
	FastFood = Config.FastFood.clockIn,
	Construction = Config.Construction.clockIn,
	Gardening = Config.Gardening.clockIn,
	HouseCleaning = Config.HouseCleaning.clockIn,
}

local function buildSite(folders: { [string]: Instance }, lot: Config.Lot)
	local jobId = lot.jobId :: string
	local folder = folders.JobSites
	if not Parts.claim(folder, jobId, `JobSites/{jobId}`) then
		return
	end
	local model = Parts.model(folder, jobId, { "JobSite" }, { JobId = jobId })
	tagged(LotParts.volume(model, lot, "JobZone", Style.zoneHeight, FLOOR), "JobZone", jobId)
	local clock = Style.clockIn
	tagged(
		LotParts.box(
			model,
			lot,
			"JobClockIn",
			CLOCK_IN_OFFSETS[jobId],
			Parts.vec3(clock.size),
			FLOOR,
			clock.color,
			clock.material
		),
		"JobClockIn",
		jobId
	)
	local builder = SITE_BUILDERS[jobId]
	if builder then
		builder(model, lot)
	end
end

function JobSites.build(folders: { [string]: Instance })
	for _, lot in Config.Lots do
		if lot.lotType == "Job" and lot.jobId then
			buildSite(folders, lot)
			if lot.jobId == "HouseCleaning" then
				Houses.build(folders.Houses, lot)
			end
		end
	end
end

return JobSites
