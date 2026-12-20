--!strict
-- Validación del contrato de mapa en runtime (ver docs/MAP_CONTRACT.md): cuenta tags y comprueba hijos
-- obligatorios. Los errores hacen fallar build(); lo que falta en modelos hechos a mano se avisa con warn.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.MapLayoutConfig)
local GpusConfig = require(Shared.Config.Gpus)
local GpuModels = require(script.Parent.GpuModels)
local Parts = require(script.Parent.Parts)

local Contract = {}

local function taggedUnder(root: Instance, tag: string): { Instance }
	local result = {}
	for _, instance in CollectionService:GetTagged(tag) do
		if instance:IsDescendantOf(root) then
			table.insert(result, instance)
		end
	end
	return result
end

local function checkLots(root: Instance, errors: { string })
	local plots = 0
	local shops = 0
	local jobs: { [string]: number } = {}
	for _, lot in taggedUnder(root, "ReservedLot") do
		local lotType = lot:GetAttribute("LotType")
		if lotType == "Plot" then
			plots += 1
		elseif lotType == "Shop" then
			shops += 1
		elseif lotType == "Job" then
			local jobId = lot:GetAttribute("JobId")
			if type(jobId) == "string" then
				jobs[jobId] = (jobs[jobId] or 0) + 1
			else
				table.insert(errors, `{lot:GetFullName()} no tiene atributo JobId`)
			end
		end
	end
	if plots ~= Config.Contract.PlotCount then
		table.insert(errors, `solares de parcela: {plots}, se esperaban {Config.Contract.PlotCount}`)
	end
	if shops < 1 then
		table.insert(errors, "falta el solar de la tienda")
	end
	for _, jobId in Config.Contract.JobIds do
		if jobs[jobId] ~= 1 then
			table.insert(errors, `el trabajo {jobId} debe tener 1 solar (tiene {jobs[jobId] or 0})`)
		end
	end
end

-- Cada Plot_N con sus hijos obligatorios. Si falta algo en uno hecho a mano, solo se avisa.
local function checkPlots(root: Instance, kept: { Parts.KeptPiece }, errors: { string })
	local manual: { [Instance]: boolean } = {}
	for _, piece in kept do
		manual[piece.instance] = true
	end
	local plots = root:FindFirstChild("Plots")
	for index = 1, Config.Contract.PlotCount do
		local plot = plots and plots:FindFirstChild(`Plot_{index}`)
		if not plot then
			table.insert(errors, `falta Map.Plots.Plot_{index}`)
			continue
		end
		for _, childName in Config.Contract.PlotChildren do
			if not plot:FindFirstChild(childName, true) then
				local message = `{plot:GetFullName()} no tiene {childName}`
				if manual[plot] then
					warn(`[MapBuilder] modelo manual: {message}`)
				else
					table.insert(errors, message)
				end
			end
		end
		local problems: { string } = {}
		local slots = plot:FindFirstChild("GpuSlots")
		if slots then
			for slotIndex = 1, Config.PlotStudio.gpuRack.slots do
				if not slots:FindFirstChild(`Slot_{slotIndex}`) then
					table.insert(problems, `{plot:GetFullName()}.GpuSlots no tiene Slot_{slotIndex}`)
				end
			end
		end
		local bounds = plot:FindFirstChild("Bounds")
		local spawnPart = plot:FindFirstChild("Spawn")
		if bounds and bounds:IsA("BasePart") and spawnPart and spawnPart:IsA("BasePart") then
			local localPos = bounds.CFrame:PointToObjectSpace(spawnPart.Position)
			local half = bounds.Size / 2
			if math.abs(localPos.X) > half.X or math.abs(localPos.Y) > half.Y or math.abs(localPos.Z) > half.Z then
				table.insert(problems, `{plot:GetFullName()}.Spawn está fuera de Bounds`)
			end
		end
		if plots and not plots:FindFirstChild(`Sign_Plot_{index}`) then
			table.insert(problems, `falta Map.Plots.Sign_Plot_{index}`)
		end
		for _, message in problems do
			if manual[plot] then
				warn(`[MapBuilder] modelo manual: {message}`)
			else
				table.insert(errors, message)
			end
		end
	end
	for _, gpuType in GpusConfig.Types do
		if not GpuModels.get(gpuType.id) then
			table.insert(errors, `falta el modelo de GPU {gpuType.id} en ServerStorage`)
		end
	end
end

function Contract.validate(root: Instance, kept: { Parts.KeptPiece }): { string }
	local errors: { string } = {}
	for _, folderName in Config.Folders do
		if not root:FindFirstChild(folderName) then
			table.insert(errors, `falta la carpeta {root.Name}.{folderName}`)
		end
	end
	for tag, minimum in Config.Contract.RequiredTags do
		local count = #taggedUnder(root, tag)
		if count < minimum then
			table.insert(errors, `tag {tag}: {count} instancias, mínimo {minimum}`)
		end
	end
	for _, spawn in taggedUnder(root, "StreetSpawn") do
		if not spawn:IsA("SpawnLocation") then
			table.insert(errors, `{spawn:GetFullName()} tiene tag StreetSpawn pero no es SpawnLocation`)
		end
	end
	checkLots(root, errors)
	checkPlots(root, kept, errors)
	for _, piece in kept do
		local required = Config.Contract.PieceRequirements[piece.path]
		if required then
			for _, childName in required do
				if not piece.instance:FindFirstChild(childName, true) then
					warn(`[MapBuilder] el modelo manual {piece.path} no tiene el hijo obligatorio {childName}`)
				end
			end
		end
	end
	return errors
end

return Contract
