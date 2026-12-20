--!strict
-- Parque de jardinería: césped, rejilla de GrassPatch (la Part es el césped que se corta y vuelve a
-- crecer), árboles y bancos. Lo llama JobSites con el modelo del local ya creado.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.MapLayoutConfig)
local JobSiteLayout = require(script.Parent.JobSiteLayout)
local LotParts = require(script.Parent.LotParts)
local Parts = require(script.Parent.Parts)

local Park = {}

local FLOOR = Config.Heights.lotTop

function Park.build(model: Model, lot: Config.Lot, _folders: { [string]: Instance })
	local cfg = Config.Gardening
	LotParts.box(
		model,
		lot,
		"Lawn",
		{ x = 0, z = 0 },
		Vector3.new(lot.size.x, Config.JobSiteStyle.floorThickness, lot.size.z),
		FLOOR,
		cfg.ground.color,
		cfg.ground.material,
		{ decoration = true }
	)
	local patches = Instance.new("Folder")
	patches.Name = "GrassPatches"
	Parts.mark(patches)
	patches.Parent = model
	for index, offset in JobSiteLayout.patchOffsets(Config) do
		local patch = LotParts.box(
			patches,
			lot,
			`Patch_{index}`,
			offset,
			Parts.vec3(cfg.patchSize),
			FLOOR,
			cfg.patchColor,
			cfg.patchMaterial,
			{ canCollide = false }
		)
		CollectionService:AddTag(patch, "GrassPatch")
		patch:SetAttribute("JobId", "Gardening")
		patch:SetAttribute("PatchIndex", index)
		patch:SetAttribute("State", "Grown")
	end
	for index, offset in cfg.trees do
		LotParts.box(
			model,
			lot,
			`Trunk_{index}`,
			offset,
			Parts.vec3(cfg.trunk.size),
			FLOOR,
			cfg.trunk.color,
			cfg.trunk.material
		)
		LotParts.box(
			model,
			lot,
			`Canopy_{index}`,
			offset,
			Parts.vec3(cfg.canopy.size),
			FLOOR + cfg.trunk.size.y,
			cfg.canopy.color,
			cfg.canopy.material,
			{ decoration = true }
		)
	end
	for index, offset in cfg.benches do
		LotParts.box(
			model,
			lot,
			`Bench_{index}`,
			offset,
			Parts.vec3(cfg.bench.size),
			FLOOR,
			cfg.bench.color,
			cfg.bench.material
		)
	end
end

return Park
