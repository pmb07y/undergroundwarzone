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
local holdBegan: { [Player]: { [Spot]: number } } = {}
local random = Random.new()

local function showSpot(spot: Spot, visible: boolean)
	spot.part.Transparency = if visible then 0 else 1
	spot.prompt.Enabled = visible
end

local function assignHouse(player: Player)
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
		NotifyService.send(player, "Info", Texts.Jobs.NoHouseFree)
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
function HouseCleaningJob.finish(player: Player, reason: string)
	local house = houseOf[player]
	if not house then
		return
	end
	houseOf[player] = nil
	holdBegan[player] = nil
	house.owner = nil
	house.cooldownUntil = os.clock() + Rules.HouseCooldown
	for spot in house.pending do
		showSpot(spot, false)
	end
	house.pending = {}
	local complete = house.done >= house.total
	local inTime = os.clock() - house.startedAt <= Rules.TimeLimit
	local money = JobRules.housePay(house.done, house.total, inTime, Rules.SpotPay, Rules.CompletionBonus)
	if money > 0 and player.Parent ~= nil then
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
				assignHouse(other)
			end
		end
	end)
	if reason ~= "Abandoned" then
		assignHouse(player)
	end
end

local function onTriggered(player: Player, spot: Spot)
	local began = holdBegan[player] and holdBegan[player][spot]
	if holdBegan[player] then
		holdBegan[player][spot] = nil
	end
	local house = houseOf[player]
	if not house or spotHouse[spot] ~= house or not house.pending[spot] then
		NotifyService.send(player, "Info", Texts.Jobs.NotYourTask)
		return
	end
	if not JobService.checkTask(player, JOB_ID, spot.part) then
		return
	end
	if not JobRules.validHold(began, os.clock(), Rules.HoldSeconds, JobsConfig.Common.HoldTolerance) then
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
	assignHouse(player)
end

-- Fichar la salida (o salir de la zona, morir, irse): se cobran las manchas hechas, sin bonus.
function HouseCleaningJob.onClockOut(player: Player, _reason: string)
	HouseCleaningJob.finish(player, "Abandoned")
	JobService.setTargets(player, JOB_ID, {})
end

function HouseCleaningJob.start()
	local root = workspace:FindFirstChild(MapConfig.RootName)
	local folder = root and root:FindFirstChild("Houses")
	if not folder then
		return
	end
	for index = 1, #MapConfig.HouseCleaning.houses do
		local model = folder:FindFirstChild(`House_{index}`)
		local dirt = model and model:FindFirstChild("DirtSpots")
		if not dirt then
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
					JobService.createPrompt(part, Texts.Jobs.Clean, Texts.Jobs.Names[JOB_ID], Rules.HoldSeconds)
				local spot: Spot = { part = part, prompt = prompt }
				spotHouse[spot] = house
				table.insert(house.spots, spot)
				-- Las manchas solo se ven cuando están asignadas.
				showSpot(spot, false)
				prompt.PromptButtonHoldBegan:Connect(function(player: Player)
					holdBegan[player] = holdBegan[player] or {}
					holdBegan[player][spot] = os.clock()
				end)
				prompt.Triggered:Connect(function(player: Player)
					onTriggered(player, spot)
				end)
			end
		end
		table.insert(houses, house)
	end
end

return HouseCleaningJob
