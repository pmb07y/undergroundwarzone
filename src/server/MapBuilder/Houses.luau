--!strict
-- Casas de HouseCleaning en Map.Houses.House_1..N: suelo, muros con puerta y Folder DirtSpots con
-- Spot_N (manchas). La JobZone del local (JobSites.HouseCleaning) cubre todas las casas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.MapLayoutConfig)
local JobSiteLayout = require(script.Parent.JobSiteLayout)
local LotParts = require(script.Parent.LotParts)
local Parts = require(script.Parent.Parts)

local Houses = {}

local FLOOR = Config.Heights.lotTop

local function buildHouse(folder: Instance, lot: Config.Lot, index: number, center: Config.Vec2)
	local name = `House_{index}`
	if not Parts.claim(folder, name, `Houses/{name}`) then
		return
	end
	local cfg = Config.HouseCleaning
	local model = Parts.model(folder, name, { "House" }, { HouseIndex = index, JobId = "HouseCleaning" })
	LotParts.box(
		model,
		lot,
		"Floor",
		center,
		Vector3.new(cfg.houseSize.x, Config.JobSiteStyle.floorThickness, cfg.houseSize.z),
		FLOOR,
		cfg.floor.color,
		cfg.floor.material,
		{ decoration = true }
	)
	LotParts.walls(
		model,
		lot,
		"Wall",
		center,
		cfg.houseSize,
		cfg.wallHeight,
		Config.JobSiteStyle.wallThickness,
		cfg.doorWidth,
		FLOOR,
		cfg.wallColor,
		cfg.wallMaterial
	)
	LotParts.box(
		model,
		lot,
		"Lintel",
		{ x = center.x, z = center.z + cfg.houseSize.z / 2 - Config.JobSiteStyle.wallThickness / 2 },
		Vector3.new(cfg.doorWidth, cfg.wallHeight - cfg.doorHeight, Config.JobSiteStyle.wallThickness),
		FLOOR + cfg.doorHeight,
		cfg.wallColor,
		cfg.wallMaterial
	)
	local spots = Instance.new("Folder")
	spots.Name = "DirtSpots"
	Parts.mark(spots)
	spots.Parent = model
	for spotIndex, offset in JobSiteLayout.spotOffsets(Config) do
		local spot = LotParts.box(
			spots,
			lot,
			`Spot_{spotIndex}`,
			{ x = center.x + offset.x, z = center.z + offset.z },
			Parts.vec3(cfg.spotSize),
			FLOOR + Config.JobSiteStyle.floorThickness,
			cfg.spotColor,
			cfg.spotMaterial,
			{ canCollide = false, decoration = true }
		)
		spot:SetAttribute("SpotIndex", spotIndex)
	end
end

function Houses.build(_model: Model, lot: Config.Lot, folders: { [string]: Instance })
	for index, center in Config.HouseCleaning.houses do
		buildHouse(folders.Houses, lot, index, center)
	end
end

return Houses
