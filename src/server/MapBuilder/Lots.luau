--!strict
-- Solares reservados y marcados en el suelo donde irán las parcelas, los locales de trabajo y la tienda.
-- Las fases siguientes construyen encima (Plot_N, locales, mostradores) y estos marcadores siguen
-- sirviendo como referencia de posición y tamaño.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.MapLayoutConfig)
local Parts = require(script.Parent.Parts)

local Lots = {}

local Heights = Config.Heights

local function buildLot(folder: Instance, lot: Config.Lot)
	local name = `Lot_{lot.id}`
	if not Parts.claim(folder, name, `{lot.folder}/{name}`) then
		return
	end
	local style = Config.LotStyle
	local typeStyle = if lot.lotType == "Plot" then style.Plot elseif lot.lotType == "Job" then style.Job else style.Shop
	local attributes: { [string]: Parts.AttributeValue } = { LotType = lot.lotType, LotId = lot.id }
	if lot.jobId then
		attributes.JobId = lot.jobId
	end
	if lot.plotIndex then
		attributes.PlotIndex = lot.plotIndex
	end
	local model = Parts.model(folder, name, { "ReservedLot" }, attributes)
	Parts.slab(
		model,
		"Slab",
		lot.center,
		lot.size,
		Heights.lotTop,
		Heights.lotThickness,
		typeStyle.color,
		style.material
	)

	-- Franja de color en el borde para que el solar se lea desde lejos.
	local w = style.borderWidth
	local half = { x = lot.size.x / 2, z = lot.size.z / 2 }
	local borders = {
		{
			name = "Border_N",
			center = { x = lot.center.x, z = lot.center.z - half.z + w / 2 },
			size = { x = lot.size.x, z = w },
		},
		{
			name = "Border_S",
			center = { x = lot.center.x, z = lot.center.z + half.z - w / 2 },
			size = { x = lot.size.x, z = w },
		},
		{
			name = "Border_W",
			center = { x = lot.center.x - half.x + w / 2, z = lot.center.z },
			size = { x = w, z = lot.size.z },
		},
		{
			name = "Border_E",
			center = { x = lot.center.x + half.x - w / 2, z = lot.center.z },
			size = { x = w, z = lot.size.z },
		},
	}
	local top = Heights.lotTop + Heights.borderHeight
	for _, border in borders do
		local part = Parts.slab(
			model,
			border.name,
			border.center,
			border.size,
			top,
			Heights.borderHeight,
			typeStyle.borderColor,
			style.borderMaterial
		)
		part.CanCollide = false
		part.CanTouch = false
		part.CastShadow = false
	end
end

function Lots.build(folders: { [string]: Instance })
	for _, lot in Config.Lots do
		buildLot(folders[lot.folder], lot)
	end
end

return Lots
