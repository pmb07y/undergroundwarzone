--!strict
-- HouseCleaning: el servidor asigna una House_N libre (una casa = un jugador) y K manchas aleatorias
-- de su DirtSpots; solo esas cuentan y solo esas se ven. Cada mancha se limpia con una pulsación
-- mantenida medida en servidor. Todas dentro del tiempo límite = pago + bonus; si se abandona o se
-- acaba el tiempo, solo las hechas. Cada casa tiene cooldown tras usarse.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local JobsConfig = require(Shared.Config.Jobs)
local MapConfig = require(Shared.Config.MapLayoutConfig)
local Texts = require(Shared.Config.Texts)
local JobRules = require(Shared.Jobs.JobRules)
local JobService = require(script.Parent.Parent.Services.JobService)
local HoldTracker = require(script.Parent.HoldTracker)
local NotifyService = require(script.Parent.Parent.Services.NotifyService)

local HouseCleaningJob = {}

local JOB_ID = "HouseCleaning"
local Rules = JobsConfig.HouseCleaning
local Balance = JobsConfig.Balance.HouseCleaning

type Spot = { part: BasePart, prompt: ProximityPrompt }
type House = {
	index: number,
	spots: { Spot },
	owner: Player?,
	pending: { [Spot]: boolean },
	total: number,
	done: number,
	startedAt: number,
	cooldownUntil: number,
	token: number,
}

local houses: { House } = {}
local houseOf: { [Player]: House } = {}
local spotHouse: { [Spot]: House } = {}
local holds = HoldTracker.new(function(player: Player): boolean
	return JobService.isOnShift(player, JOB_ID)
end)
local random = Random.new()

local function showSpot(spot: Spot, visible: boolean)
	spot.part.Transparency = if visible then 0 else 1
	spot.prompt.Enabled = visible
end

local function assignHouse(player: Player, notifyIfNone: boolean)
	if houseOf[player] or not JobService.isOnShift(player, JOB_ID) then
		return
	end
	local now = os.clock()
	local free: { House } = {}
	for _, house in houses do
		if not house.owner and house.cooldownUntil <= now then
			table.insert(free, house)
		end
	end
	if #free == 0 then
		if notifyIfNone then
			NotifyService.send(player, "Info", Texts.Jobs.NoHouseFree)
		end
		JobService.setTargets(player, JOB_ID, {})
		return
	end
	local house = free[random:NextInteger(1, #free)]
	house.owner = player
	house.pending = {}
	house.done = 0
	house.startedAt = now
	house.token += 1
	houseOf[player] = house
	local targets: { BasePart } = {}
	local picks = JobRules.pickDistinct(#house.spots, Rules.SpotsPerHouse, function()
		return random:NextNumber()
	end)
	for _, spotIndex in picks do
		local spot = house.spots[spotIndex]
		house.pending[spot] = true
		showSpot(spot, true)
		table.insert(targets, spot.part)
	end
	house.total = #picks
	JobService.setTargets(player, JOB_ID, targets)
	NotifyService.send(
		player,
		"Info",
		string.format(Texts.Jobs.HouseAssigned, house.index, house.total, Rules.TimeLimit)
	)
	local token = house.token
	task.delay(Rules.TimeLimit, function()
		if house.owner == player and house.token == token then
			HouseCleaningJob.finish(player, "Timeout")
		end
	end)
end

-- Cierra la casa del jugador: paga lo hecho (con bonus si se completó a tiempo) y la libera.
-- Con "Left" (se fue del juego) no se paga: su sesión de datos se está cerrando a la vez (D-049).
function HouseCleaningJob.finish(player: Player, reason: string)
	local house = houseOf[player]
	if not house then
		return
	end
	houseOf[player] = nil
	holds:clear(player)
	house.owner = nil
	house.cooldownUntil = os.clock() + Rules.HouseCooldown
	for spot in house.pending do
		showSpot(spot, false)
	end
	house.pending = {}
	local complete = house.done >= house.total
	local inTime = os.clock() - house.startedAt <= Rules.TimeLimit
	local money = JobRules.housePay(house.done, house.total, inTime, Rules.SpotPay, Rules.CompletionBonus)
	if money > 0 and reason ~= "Left" and player.Parent ~= nil then
		JobService.pay(player, JOB_ID, money, if complete and inTime then Balance.famePerTask else 0)
	end
	if reason == "Timeout" then
		NotifyService.send(player, "Warning", Texts.Jobs.HouseTimeout)
	elseif complete then
		NotifyService.send(player, "Success", Texts.Jobs.HouseDone)
	end
	-- Quien espera una casa la recibe cuando acabe el cooldown de esta.
	task.delay(Rules.HouseCooldown, function()
		for _, other in Players:GetPlayers() do
			if JobService.isOnShift(other, JOB_ID) and not houseOf[other] then
				assignHouse(other, false)
			end
		end
	end)
	if reason == "Done" or reason == "Timeout" then
		assignHouse(player, true)
	end
end

local function onTriggered(player: Player, spot: Spot)
	local held = holds:consume(player, spot, Rules.HoldSeconds, JobsConfig.Common.HoldTolerance)
	local house = houseOf[player]
	if not house or spotHouse[spot] ~= house or not house.pending[spot] then
		NotifyService.send(player, "Info", Texts.Jobs.NotYourTask)
		return
	end
	if not JobService.checkTask(player, JOB_ID, spot.part) then
		return
	end
	if not held then
		return
	end
	house.pending[spot] = nil
	house.done += 1
	showSpot(spot, false)
	JobService.markTask(player)
	if house.done >= house.total then
		HouseCleaningJob.finish(player, "Done")
	end
end

function HouseCleaningJob.init() end

function HouseCleaningJob.onClockIn(player: Player)
	assignHouse(player, true)
end

-- Fichar la salida (o salir de la zona, morir): se cobran las manchas hechas, sin bonus.
function HouseCleaningJob.onClockOut(player: Player, reason: string)
	HouseCleaningJob.finish(player, if reason == "Left" then "Left" else "Abandoned")
	JobService.setTargets(player, JOB_ID, {})
end

function HouseCleaningJob.onPlayerRemoving(player: Player)
	holds:clear(player)
end

-- Sin efecto en este trabajo (contrato de JobService.JobModule).
function HouseCleaningJob.onLeftZone(_player: Player) end

function HouseCleaningJob.start()
	local root = workspace:FindFirstChild(MapConfig.RootName)
	local folder = root and root:FindFirstChild("Houses")
	if not folder then
		return
	end
	-- Por nombre (House_N), no por la config: también valen casas hechas a mano.
	for _, model in folder:GetChildren() do
		local index = tonumber(string.match(model.Name, "^House_(%d+)$"))
		local dirt = model:FindFirstChild("DirtSpots")
		if not index or not dirt then
			continue
		end
		local house: House = {
			index = index,
			spots = {},
			owner = nil,
			pending = {},
			total = 0,
			done = 0,
			startedAt = 0,
			cooldownUntil = 0,
			token = 0,
		}
		for _, part in dirt:GetChildren() do
			if part:IsA("BasePart") then
				local prompt =
					JobService.createPrompt(part, Texts.Jobs.Clean, JobService.jobName(JOB_ID), Rules.HoldSeconds, true)
				local spot: Spot = { part = part, prompt = prompt }
				spotHouse[spot] = house
				table.insert(house.spots, spot)
				-- Las manchas solo se ven cuando están asignadas.
				showSpot(spot, false)
				holds:attach(prompt, spot)
				prompt.Triggered:Connect(function(player: Player)
					onTriggered(player, spot)
				end)
			end
		end
		if #house.spots > 0 then
			table.insert(houses, house)
		end
	end
end

return HouseCleaningJob
