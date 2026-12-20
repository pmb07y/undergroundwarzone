--!strict
-- Modelos de GPU generados por código, uno por tipo de Config/Gpus, en ServerStorage.Assets.Gpus.<id>.
-- StudioService los clona sobre los slots del rack. Una carcasa, una franja de neón y ventiladores.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.MapLayoutConfig)
local GpusConfig = require(Shared.Config.Gpus)
local Parts = require(script.Parent.Parts)

local GpuModels = {}

local Style = Config.GpuModel

-- Carpeta de modelos de GPU (la crea si no existe).
function GpuModels.folder(): Instance
	local assets = Parts.container(ServerStorage, Style.assetsFolder)
	return Parts.container(assets, Style.gpusFolder)
end

local function buildModel(parent: Instance, gpuType: GpusConfig.GpuType)
	if not Parts.claim(parent, gpuType.id, `Assets/Gpus/{gpuType.id}`) then
		return
	end
	local model = Parts.model(parent, gpuType.id, nil, { GpuType = gpuType.id })
	local caseSize = Parts.vec3(Style.caseSize)
	-- Origen en la base: el modelo se coloca con PivotTo sobre la cara superior del slot.
	local case = Parts.part(model, {
		name = "Case",
		size = caseSize,
		cframe = CFrame.new(0, caseSize.Y / 2, 0),
		color = Parts.color(gpuType.color),
		material = Parts.material(Style.caseMaterial),
		decoration = true,
	})
	model.PrimaryPart = case
	model.WorldPivot = CFrame.new()
	local glow = Parts.part(model, {
		name = "Glow",
		size = Parts.vec3(Style.stripSize),
		cframe = CFrame.new(0, caseSize.Y * Style.stripHeightRatio, -caseSize.Z / 2),
		color = Parts.color(gpuType.glowColor),
		material = Parts.material(Style.glowMaterial),
		canCollide = false,
		decoration = true,
	})
	-- Las piezas con Glow se apagan cuando las GPUs están en pausa.
	glow:SetAttribute("Glow", true)
	local fanSize = Parts.vec3(Style.fanSize)
	for index = 1, Style.fans do
		local z = (index - (Style.fans + 1) / 2) * (caseSize.Z / Style.fans)
		local fan = Parts.part(model, {
			name = `Fan_{index}`,
			size = fanSize,
			cframe = CFrame.new(caseSize.X / 2 + fanSize.X / 2, caseSize.Y / 2, z),
			color = Parts.color(gpuType.glowColor),
			material = Parts.material(Style.glowMaterial),
			canCollide = false,
			decoration = true,
		})
		fan:SetAttribute("Glow", true)
	end
end

function GpuModels.build()
	local folder = GpuModels.folder()
	for _, gpuType in GpusConfig.Types do
		buildModel(folder, gpuType)
	end
end

-- Modelo de un tipo, o nil si no existe.
function GpuModels.get(gpuType: string): Model?
	local assets = ServerStorage:FindFirstChild(Style.assetsFolder)
	local folder = assets and assets:FindFirstChild(Style.gpusFolder)
	local model = folder and folder:FindFirstChild(gpuType)
	return if model and model:IsA("Model") then model else nil
end

return GpuModels
