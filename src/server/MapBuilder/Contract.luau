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
local SafeZones = require(script.Parent.SafeZones)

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

local function insideZone(part: Instance, zone: BasePart): boolean
	if not part:IsA("BasePart") then
		return false
	end
	local localPos = zone.CFrame:PointToObjectSpace(part.Position)
	local half = zone.Size / 2
	return math.abs(localPos.X) <= half.X and math.abs(localPos.Y) <= half.Y and math.abs(localPos.Z) <= half.Z
end

local function insideAny(part: Instance, zones: { BasePart }?): boolean
	for _, zone in zones or {} do
		if insideZone(part, zone) then
			return true
		end
	end
	return false
end

-- Trabajos: al menos una JobZone por JobId; JobClockIn, FriesStation, puntos de obra, parches y manchas
-- dentro de una JobZone de su trabajo; distancias y mínimos del contrato. En modelos manuales, warn.
local function checkJobs(root: Instance, kept: { Parts.KeptPiece }, errors: { string })
	local function report(instance: Instance?, message: string)
		for _, piece in kept do
			if instance and (instance == piece.instance or instance:IsDescendantOf(piece.instance)) then
				warn(`[MapBuilder] modelo manual: {message}`)
				return
			end
		end
		table.insert(errors, message)
	end
	local zones: { [string]: { BasePart } } = {}
	for _, zone in taggedUnder(root, "JobZone") do
		local jobId = zone:GetAttribute("JobId")
		if zone:IsA("BasePart") and type(jobId) == "string" then
			zones[jobId] = zones[jobId] or {}
			table.insert(zones[jobId], zone)
		end
	end
	for _, jobId in Config.Contract.JobIds do
		if not zones[jobId] then
			table.insert(errors, `falta la JobZone de {jobId}`)
		end
	end
	for _, tag in { "JobClockIn", "FriesStation", "MaterialPickup", "MaterialDropoff", "GrassPatch" } do
		for _, part in taggedUnder(root, tag) do
			local jobId = part:GetAttribute("JobId")
			if type(jobId) ~= "string" or not insideAny(part, zones[jobId]) then
				report(part, `{part:GetFullName()} ({tag}) no está dentro de una JobZone de su JobId`)
			end
		end
	end
	local minDistance = Config.Contract.MinPickupDropoffDistance
	for _, pickup in taggedUnder(root, "MaterialPickup") do
		for _, dropoff in taggedUnder(root, "MaterialDropoff") do
			if pickup:IsA("BasePart") and dropoff:IsA("BasePart") then
				local distance = (pickup.Position - dropoff.Position).Magnitude
				if distance < minDistance then
					report(
						pickup,
						`{pickup.Name} y {dropoff.Name} están a {math.floor(distance)} studs (< {minDistance})`
					)
				end
			end
		end
	end
	local houses = root:FindFirstChild("Houses")
	for index = 1, Config.Contract.MinHouses do
		local house = houses and houses:FindFirstChild(`House_{index}`)
		local spots = house and house:FindFirstChild("DirtSpots")
		if not house or not spots then
			report(house, `falta Map.Houses.House_{index} con DirtSpots`)
			continue
		end
		local count = 0
		for _, spot in spots:GetChildren() do
			if spot:IsA("BasePart") and string.match(spot.Name, "^Spot_%d+$") then
				count += 1
				if not insideAny(spot, zones.HouseCleaning) then
					report(spot, `{spot:GetFullName()} no está dentro de la JobZone de HouseCleaning`)
				end
			end
		end
		if count < Config.Contract.MinDirtSpots then
			report(house, `{house:GetFullName()} tiene {count} manchas (mínimo {Config.Contract.MinDirtSpots})`)
		end
	end
end

-- Tienda: un ShopCounter por ShopId y una LeanStation pública (Public = true).
local function checkShops(root: Instance, errors: { string })
	local found: { [string]: boolean } = {}
	for _, counter in taggedUnder(root, "ShopCounter") do
		local shopId = counter:GetAttribute("ShopId")
		if counter:IsA("BasePart") and type(shopId) == "string" then
			found[shopId] = true
		end
	end
	for _, shopId in Config.Contract.ShopIds do
		if not found[shopId] then
			table.insert(errors, `falta el ShopCounter {shopId}`)
		end
	end
	-- Los mostradores están en la plaza (zona de encuentro).
	local plaza = Config.Plaza
	for _, counter in taggedUnder(root, "ShopCounter") do
		if counter:IsA("BasePart") then
			local dx = math.abs(counter.Position.X - plaza.center.x)
			local dz = math.abs(counter.Position.Z - plaza.center.z)
			if dx > plaza.size.x / 2 or dz > plaza.size.z / 2 then
				table.insert(errors, `{counter:GetFullName()} no está en la plaza`)
			end
		end
	end
	-- Cada LeanStation es pública (Public = true) o de un estudio (PlotIndex 1..N), nunca las dos cosas;
	-- exactamente una pública.
	local publicCount = 0
	for _, station in taggedUnder(root, "LeanStation") do
		local isPublic = station:GetAttribute("Public") == true
		local plotIndex = station:GetAttribute("PlotIndex")
		local isPrivate = type(plotIndex) == "number" and plotIndex >= 1 and plotIndex <= Config.Contract.PlotCount
		if isPublic then
			publicCount += 1
		end
		if isPublic == isPrivate then
			table.insert(errors, `{station:GetFullName()} debe tener Public = true o un PlotIndex válido (no ambos)`)
		end
	end
	if publicCount ~= 1 then
		table.insert(errors, `hay {publicCount} LeanStation públicas (debe haber 1)`)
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
	checkJobs(root, kept, errors)
	checkShops(root, errors)
	SafeZones.validate(root, errors)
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
