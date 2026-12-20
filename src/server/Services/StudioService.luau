--!strict
-- GPUs del estudio: las coloca en los datos (validando rango y slot) y las dibuja en el rack de la
-- parcela del jugador a partir de los datos. Los modelos se clonan de ServerStorage.Assets.Gpus.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GpusConfig = require(Shared.Config.Gpus)
local PlayerAttributes = require(Shared.Config.PlayerAttributes)
local RanksConfig = require(Shared.Config.Ranks)
local Texts = require(Shared.Config.Texts)
local GpuPlacement = require(Shared.Economy.GpuPlacement)
local GpuModels = require(script.Parent.Parent.MapBuilder.GpuModels)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)
local PlotService = require(script.Parent.PlotService)
local RankService = require(script.Parent.RankService)

local StudioService = {}

local VISUALS = "GpuVisuals"

local function clearVisuals(plot: Model)
	local existing = plot:FindFirstChild(VISUALS)
	if existing then
		existing:Destroy()
	end
end

local function setGlow(model: Model, active: boolean)
	-- En pausa el neón se apaga (pasa a plástico) para que se vea de un vistazo.
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part:GetAttribute("Glow") == true then
			part.Material = if active then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
end

-- Redibuja las GPUs del jugador en su parcela según sus datos.
function StudioService.render(player: Player)
	local plot = PlotService.getPlot(player)
	local data = DataService.get(player)
	if not plot then
		return
	end
	clearVisuals(plot)
	if not data then
		return
	end
	local slots = plot:FindFirstChild("GpuSlots")
	if not slots then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = VISUALS
	local paused = player:GetAttribute(PlayerAttributes.GpusPaused) == true
	local rankSlots = (RanksConfig.List[data.rank] or RanksConfig.List[1]).gpuSlots
	for _, entry in data.gpus do
		local slot = slots:FindFirstChild(`Slot_{entry.slot}`)
		local template = GpuModels.get(entry.gpuType)
		if slot and slot:IsA("BasePart") and template then
			local model = template:Clone()
			model.Name = `Gpu_{entry.slot}`
			model:PivotTo(slot.CFrame * CFrame.new(0, slot.Size.Y / 2, 0))
			-- Una GPU en un slot que el rango ya no permite tampoco produce.
			setGlow(model, not paused and entry.slot <= rankSlots)
			model.Parent = folder
		end
	end
	folder.Parent = plot
end

-- Comprueba si se puede colocar una GPU de ese tipo (sin cambiar nada). Devuelve el slot o el motivo.
function StudioService.canPlace(player: Player, gpuType: string): (number?, string?)
	local data = DataService.get(player)
	if not data then
		return nil, "NoData"
	end
	if not PlotService.getPlot(player) then
		return nil, "NoPlot"
	end
	return GpuPlacement.check(data.gpus, data.rank, gpuType, RanksConfig, GpusConfig)
end

-- Coloca una GPU en el primer slot libre. Sin yield: se puede usar dentro de una compra transaccional.
function StudioService.placeGpu(player: Player, gpuType: string): number?
	local slot = StudioService.canPlace(player, gpuType)
	if not slot then
		return nil
	end
	local placed = DataService.update(player, function(data)
		table.insert(data.gpus, { gpuType = gpuType, slot = slot })
	end)
	if not placed then
		return nil
	end
	-- Los efectos van aparte: un error en ellos no puede deshacer una compra ya entregada.
	task.defer(function()
		StudioService.render(player)
		-- Los rangos 3–5 exigen GPUs colocadas.
		RankService.refresh(player)
		local info = GpusConfig.get(gpuType)
		NotifyService.send(
			player,
			"Success",
			string.format(Texts.Studio.GpuPlaced, info and info.displayName or gpuType, slot)
		)
	end)
	return slot
end

function StudioService.init() end

function StudioService.start()
	DataService.loaded.connect(function(player: Player)
		StudioService.render(player)
	end)
	PlotService.plotAssigned.connect(function(player: Player)
		StudioService.render(player)
	end)
	PlotService.plotReleased.connect(function(_player: Player, plot: Model)
		clearVisuals(plot)
	end)
	RankService.rankChanged.connect(function(player: Player)
		StudioService.render(player)
	end)
end

return StudioService
