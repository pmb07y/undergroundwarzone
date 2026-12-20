--!strict
-- Orquestador del mapa. build() llama a cada constructor en orden, mide tiempo y Parts y valida el contrato.
-- Desde la barra de comandos de Studio (modo edición):
--   require(game.ServerScriptService.Server.MapBuilder.MapBuilder).preview()
--   require(game.ServerScriptService.Server.MapBuilder.MapBuilder).clear()

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.MapLayoutConfig)
local RanksConfig = require(Shared.Config.Ranks)
local Contract = require(script.Parent.Contract)
local GpuModels = require(script.Parent.GpuModels)
local JobSiteLayout = require(script.Parent.JobSiteLayout)
local JobSites = require(script.Parent.JobSites)
local LayoutMath = require(script.Parent.LayoutMath)
local Lighting = require(script.Parent.Lighting)
local Lots = require(script.Parent.Lots)
local Parts = require(script.Parent.Parts)
local PlotLayout = require(script.Parent.PlotLayout)
local Plots = require(script.Parent.Plots)
local SafeZones = require(script.Parent.SafeZones)
local ShopLayout = require(script.Parent.ShopLayout)
local Shops = require(script.Parent.Shops)
local Signage = require(script.Parent.Signage)
local Streets = require(script.Parent.Streets)

export type BuildReport = {
	partCount: number,
	milliseconds: number,
}

type Builder = { build: (folders: { [string]: Instance }) -> () }

-- Orden de construcción: primero el suelo y las calles; la señalización al final porque se apoya en todo.
local BUILDERS: { { name: string, builder: Builder } } = {
	{ name = "Streets", builder = Streets },
	{ name = "Lots", builder = Lots },
	{ name = "Plots", builder = Plots },
	{ name = "JobSites", builder = JobSites },
	{ name = "Shops", builder = Shops },
	{ name = "SafeZones", builder = SafeZones },
	{ name = "Lighting", builder = Lighting },
	{ name = "Signage", builder = Signage },
}

local MapBuilder = {}

local function countParts(root: Instance): number
	local count = 0
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			count += 1
		end
	end
	return count
end

local function fail(title: string, errors: { string })
	error(`[MapBuilder] {title}:\n  - {table.concat(errors, "\n  - ")}`, 0)
end

function MapBuilder.build(): BuildReport
	local startedAt = os.clock()
	local layoutErrors = LayoutMath.validateLayout(Config)
	local maxSlots = RanksConfig.List[#RanksConfig.List].gpuSlots
	for _, message in PlotLayout.validate(Config, maxSlots) do
		table.insert(layoutErrors, message)
	end
	for _, message in JobSiteLayout.validate(Config) do
		table.insert(layoutErrors, message)
	end
	for _, message in ShopLayout.validate(Config) do
		table.insert(layoutErrors, message)
	end
	-- Presupuesto estimado antes de construir (ciudad + parcelas + locales); build() cuenta luego las reales.
	local estimate = LayoutMath.estimateParts(Config)
		+ Config.Contract.PlotCount * PlotLayout.partsPerPlot(Config)
		+ JobSiteLayout.partsEstimate(Config)
		+ ShopLayout.partsEstimate(Config)
		+ SafeZones.partsEstimate(Config)
	if estimate > Config.PartBudget then
		table.insert(layoutErrors, `presupuesto de Parts estimado superado: {estimate} > {Config.PartBudget}`)
	end
	if #layoutErrors > 0 then
		fail("MapLayoutConfig no es válido", layoutErrors)
	end

	Parts.resetKept()
	local root = Parts.container(workspace, Config.RootName)
	local folders: { [string]: Instance } = {}
	for _, folderName in Config.Folders do
		folders[folderName] = Parts.container(root, folderName)
	end
	for _, entry in BUILDERS do
		entry.builder.build(folders)
	end
	GpuModels.build()

	local partCount = countParts(root)
	if partCount > Config.PartBudget then
		fail("presupuesto de Parts superado", { `{partCount} > {Config.PartBudget}` })
	end
	local contractErrors = Contract.validate(root, Parts.keptPieces())
	if #contractErrors > 0 then
		fail("el mapa no cumple el contrato", contractErrors)
	end

	local milliseconds = math.floor((os.clock() - startedAt) * 1000)
	print(`[MapBuilder] mapa generado: {partCount} Parts en {milliseconds} ms`)
	return { partCount = partCount, milliseconds = milliseconds }
end

-- Vista previa en modo edición: igual que build(), para ver el mapa sin pulsar Play.
function MapBuilder.preview(): BuildReport
	return MapBuilder.build()
end

local function clearGenerated(container: Instance)
	for _, child in container:GetChildren() do
		if child:GetAttribute("ManualModel") == true then
			continue
		end
		if child:GetAttribute("Generated") == true then
			child:Destroy()
		elseif child:GetAttribute("MapContainer") == true then
			clearGenerated(child)
			if #child:GetChildren() == 0 then
				child:Destroy()
			end
		end
	end
end

-- Borra todo lo generado y conserva los modelos hechos a mano.
function MapBuilder.clear()
	local root = workspace:FindFirstChild(Config.RootName)
	if root then
		clearGenerated(root)
		if root:GetAttribute("MapContainer") == true and #root:GetChildren() == 0 then
			root:Destroy()
		end
	end
	local ServerStorage = game:GetService("ServerStorage")
	local assets = ServerStorage:FindFirstChild(Config.GpuModel.assetsFolder)
	if assets then
		clearGenerated(assets)
	end
	Lighting.clear()
	print("[MapBuilder] mapa generado borrado")
end

return MapBuilder
