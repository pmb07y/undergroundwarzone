--!strict
-- Asigna a cada jugador una parcela libre de Plot_1..16 al entrar y la libera al salir.
-- Pone el atributo AssignedPlot (índice, 0 = sin parcela), escribe el dueño en el cartel y
-- teletransporta al jugador al Spawn de su parcela al aparecer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapConfig = require(Shared.Config.MapLayoutConfig)
local StudioConfig = require(Shared.Config.Studio)
local Texts = require(Shared.Config.Texts)
local Signal = require(Shared.Util.Signal)
local NotifyService = require(script.Parent.NotifyService)

local PlotService = {}

-- (player, plot) al asignar una parcela (también tras resetPlot).
PlotService.plotAssigned = Signal.new() :: Signal.Signal<Player, Model>
-- (player, plot) al liberarla.
PlotService.plotReleased = Signal.new() :: Signal.Signal<Player, Model>

local ATTRIBUTE = "AssignedPlot"

local plots: { [number]: Model } = {}
local owners: { [number]: Player } = {}
local plotOf: { [Player]: number } = {}
-- Jugadores sin parcela (servidor lleno), por orden de llegada: reciben la primera que se libere.
local waiting: { Player } = {}

local function plotsFolder(): Instance?
	local root = workspace:FindFirstChild(MapConfig.RootName)
	return root and root:FindFirstChild("Plots")
end

local function setSign(index: number, owner: Player?)
	local folder = plotsFolder()
	local sign = folder and folder:FindFirstChild(`Sign_Plot_{index}`)
	local subtitle = sign and sign:FindFirstChild("Subtitle", true)
	if subtitle and subtitle:IsA("TextLabel") then
		subtitle.Text = if owner then string.format(Texts.Map.PlotOwner, owner.DisplayName) else Texts.Map.PlotFree
	end
end

function PlotService.getPlot(player: Player): Model?
	local index = plotOf[player]
	return if index then plots[index] else nil
end

function PlotService.getPlotIndex(player: Player): number?
	return plotOf[player]
end

function PlotService.getOwner(index: number): Player?
	return owners[index]
end

function PlotService.getSpawnCFrame(player: Player): CFrame?
	local plot = PlotService.getPlot(player)
	local spawnPart = plot and plot:FindFirstChild("Spawn")
	if spawnPart and spawnPart:IsA("BasePart") then
		return spawnPart.CFrame + Vector3.yAxis * StudioConfig.TeleportHeight
	end
	return nil
end

function PlotService.teleportHome(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", StudioConfig.CharacterWaitSeconds)
	if not root then
		return
	end
	if character.Parent == nil then
		character.AncestryChanged:Wait()
	end
	-- Un frame más: el motor coloca primero al personaje en el SpawnLocation y lo pisaría.
	task.wait()
	-- El destino se calcula tras las esperas (un resetPlot puede haber cambiado la parcela).
	local target = PlotService.getSpawnCFrame(player)
	if target and player.Character == character and character.Parent ~= nil then
		character:PivotTo(target)
	end
end

local function assign(player: Player, avoid: number?): number?
	local chosen: number? = nil
	for index = 1, #plots do
		if not owners[index] and index ~= avoid then
			chosen = index
			break
		end
	end
	-- Si la única libre es la que se quiere evitar, se reutiliza (ya está vacía).
	if not chosen and avoid and not owners[avoid] then
		chosen = avoid
	end
	if not chosen then
		player:SetAttribute(ATTRIBUTE, 0)
		if not table.find(waiting, player) then
			table.insert(waiting, player)
		end
		NotifyService.send(player, "Warning", Texts.Studio.NoPlot)
		return nil
	end
	owners[chosen] = player
	plotOf[player] = chosen
	plots[chosen]:SetAttribute("OwnerUserId", player.UserId)
	player:SetAttribute(ATTRIBUTE, chosen)
	setSign(chosen, player)
	PlotService.plotAssigned.fire(player, plots[chosen])
	return chosen
end

local function release(player: Player)
	local index = plotOf[player]
	if not index then
		return
	end
	plotOf[player] = nil
	owners[index] = nil
	local plot = plots[index]
	plot:SetAttribute("OwnerUserId", nil)
	setSign(index, nil)
	PlotService.plotReleased.fire(player, plot)
end

-- Da la parcela libre al primero de la cola (si sigue en el servidor) y lo lleva a ella.
local function serveQueue()
	while #waiting > 0 do
		local candidate = table.remove(waiting, 1) :: Player
		if candidate.Parent ~= nil and not plotOf[candidate] then
			if assign(candidate, nil) then
				NotifyService.send(candidate, "Success", Texts.Studio.PlotFreed)
				task.spawn(PlotService.teleportHome, candidate)
			end
			return
		end
	end
end

local function onPlayerRemoving(player: Player)
	local position = table.find(waiting, player)
	if position then
		table.remove(waiting, position)
	end
	local hadPlot = plotOf[player] ~= nil
	release(player)
	if hadPlot then
		serveQueue()
	end
end

-- Vacía la parcela del jugador y le reasigna una limpia (otra si hay libre). Lo usa el reseteo total.
-- IMPORTANTE: quien llama debe borrar ANTES los datos (GPUs, mejoras): al asignar la parcela nueva se
-- dibuja lo que haya en los datos. Los visuales de la vieja se borran al liberarla.
-- `teleport` = false si el personaje está muerto: al reaparecer ya se le lleva a la parcela nueva.
function PlotService.resetPlot(player: Player, teleport: boolean?)
	local previous = plotOf[player]
	release(player)
	assign(player, previous)
	NotifyService.send(player, "Danger", Texts.Studio.PlotReset)
	if teleport ~= false then
		task.spawn(PlotService.teleportHome, player)
	end
end

local function onPlayerAdded(player: Player)
	-- En el bucle inicial de start() un jugador puede haberse ido ya: no se le asigna nada.
	if player.Parent == nil then
		return
	end
	assign(player, nil)
	player.CharacterAdded:Connect(function()
		if StudioConfig.RespawnAtPlot then
			-- Diferido: el personaje acaba de aparecer en el SpawnLocation de la calle.
			task.defer(PlotService.teleportHome, player)
		end
	end)
	if player.Character then
		task.spawn(PlotService.teleportHome, player)
	end
end

function PlotService.init()
	local folder = plotsFolder()
	if not folder then
		error("[PlotService] no existe workspace.Map.Plots")
	end
	for index = 1, MapConfig.Contract.PlotCount do
		local plot = folder:FindFirstChild(`Plot_{index}`)
		if not plot or not plot:IsA("Model") then
			error(`[PlotService] falta workspace.Map.Plots.Plot_{index}`)
		end
		plots[index] = plot
		setSign(index, nil)
	end
end

function PlotService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return PlotService
