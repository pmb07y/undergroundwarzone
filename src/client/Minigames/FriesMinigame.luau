--!strict
-- UI del minijuego "Papas a la bolsa". Dibuja la secuencia que manda el servidor, mueve la bolsa entre
-- carriles (A/D, flechas, mando o tocando un carril) y, cuando una papa llega abajo con la bolsa en su
-- carril, reporta { index, t }. El servidor decide si cuenta; aquí solo hay animación.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Texts = require(Shared.Config.Texts)
local UiConfig = require(Shared.Config.Ui)
local FriesLogic = require(Shared.Jobs.FriesLogic)
local MinigameRemotes = require(Shared.Minigames.MinigameRemotes)

local FriesMinigame = {}

local MINIGAME = FriesLogic.Type
local Events = MinigameRemotes.Events
local ACTION = "FriesMoveBag"
local Style = UiConfig.Fries

type Fry = { lane: number, appearAt: number, burnt: boolean }
type Params = { fries: { Fry }, lanes: number, fallTime: number, duration: number }

local request: ((minigameType: string, action: string, payload: unknown) -> ())? = nil
local notifier: ((text: string) -> ())? = nil
local gui: ScreenGui? = nil
local running = false

local function rgb(color: { r: number, g: number, b: number }): Color3
	return Color3.fromRGB(color.r, color.g, color.b)
end

local function parseParams(raw: unknown): Params?
	if type(raw) ~= "table" then
		return nil
	end
	local params = raw :: { [string]: unknown }
	if type(params.fries) ~= "table" or type(params.lanes) ~= "number" or type(params.fallTime) ~= "number" then
		return nil
	end
	local fries: { Fry } = {}
	for _, item in params.fries :: { unknown } do
		if type(item) ~= "table" then
			return nil
		end
		local fry = item :: { [string]: unknown }
		if type(fry.lane) ~= "number" or type(fry.appearAt) ~= "number" or type(fry.burnt) ~= "boolean" then
			return nil
		end
		table.insert(
			fries,
			{ lane = fry.lane :: number, appearAt = fry.appearAt :: number, burnt = fry.burnt :: boolean }
		)
	end
	local duration = if type(params.duration) == "number" then params.duration :: number else 0
	return { fries = fries, lanes = params.lanes :: number, fallTime = params.fallTime :: number, duration = duration }
end

local function close()
	running = false
	ContextActionService:UnbindAction(ACTION)
	local current = gui
	gui = nil
	if current then
		current:Destroy()
	end
end

local function label(parent: Instance, text: string, position: UDim2, size: UDim2): TextLabel
	local textLabel = Instance.new("TextLabel")
	textLabel.BackgroundTransparency = 1
	textLabel.Position = position
	textLabel.Size = size
	textLabel.Font = Enum.Font.GothamBlack
	textLabel.TextScaled = true
	textLabel.TextColor3 = rgb(Style.textColor)
	textLabel.Text = text
	textLabel.Parent = parent
	return textLabel
end

local function run(params: Params)
	close()
	running = true
	local screen = Instance.new("ScreenGui")
	screen.Name = "FriesMinigame"
	screen.DisplayOrder = UiConfig.MinigameDisplayOrder
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	gui = screen
	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(Style.panelSize.x, Style.panelSize.y)
	panel.BackgroundColor3 = rgb(Style.panelColor)
	panel.ClipsDescendants = true
	panel.Parent = screen
	label(
		panel,
		Texts.Jobs.FriesTitle,
		UDim2.fromScale(0, 0),
		UDim2.fromScale(1, Style.headerHeight * Style.titleShare)
	)
	label(
		panel,
		Texts.Jobs.FriesHint,
		UDim2.fromScale(0, Style.headerHeight * Style.titleShare),
		UDim2.fromScale(1, Style.headerHeight * (1 - Style.titleShare))
	)

	local lanes = math.max(1, params.lanes)
	local laneWidth = 1 / lanes
	local bagLane = math.ceil(lanes / 2)
	for lane = 1, lanes do
		-- Cada carril es un botón: tocarlo mueve la bolsa ahí (táctil y ratón).
		local button = Instance.new("TextButton")
		button.Text = ""
		button.AutoButtonColor = false
		button.BackgroundColor3 = rgb(Style.laneColor)
		button.BackgroundTransparency = if lane % 2 == 0
			then Style.laneTransparency.even
			else Style.laneTransparency.odd
		button.Position = UDim2.fromScale((lane - 1) * laneWidth, Style.headerHeight)
		button.Size = UDim2.fromScale(laneWidth, 1 - Style.headerHeight)
		button.Parent = panel
		button.Activated:Connect(function()
			bagLane = lane
		end)
	end
	local bag = Instance.new("Frame")
	bag.AnchorPoint = Vector2.new(0.5, 1)
	bag.Size = UDim2.fromScale(Style.bagSize.x, Style.bagSize.y)
	bag.BackgroundColor3 = rgb(Style.bagColor)
	bag.ZIndex = 3
	bag.Parent = panel
	local bagCorner = Instance.new("UICorner")
	bagCorner.Parent = bag
	local function laneX(lane: number): number
		return (lane - 0.5) * laneWidth
	end

	ContextActionService:BindAction(
		ACTION,
		function(_name, state: Enum.UserInputState, input: InputObject)
			if state ~= Enum.UserInputState.Begin then
				return Enum.ContextActionResult.Pass
			end
			local key = input.KeyCode
			if key == Enum.KeyCode.A or key == Enum.KeyCode.Left or key == Enum.KeyCode.DPadLeft then
				bagLane = math.max(1, bagLane - 1)
			else
				bagLane = math.min(lanes, bagLane + 1)
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		Enum.KeyCode.A,
		Enum.KeyCode.D,
		Enum.KeyCode.Left,
		Enum.KeyCode.Right,
		Enum.KeyCode.DPadLeft,
		Enum.KeyCode.DPadRight
	)

	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local startedAt = os.clock()
	local function squash()
		bag.Size = UDim2.fromScale(Style.bagSize.x * Style.squashScale.x, Style.bagSize.y * Style.squashScale.y)
		TweenService:Create(bag, TweenInfo.new(Style.squashTime, Enum.EasingStyle.Back), {
			Size = UDim2.fromScale(Style.bagSize.x, Style.bagSize.y),
		}):Play()
	end

	for index, fry in params.fries do
		task.delay(fry.appearAt, function()
			if not running or gui ~= screen then
				return
			end
			local piece = Instance.new("Frame")
			piece.AnchorPoint = Vector2.new(0.5, 1)
			piece.Size = UDim2.fromScale(Style.frySize.x, Style.frySize.y)
			piece.Position = UDim2.fromScale(laneX(fry.lane), Style.headerHeight)
			piece.BackgroundColor3 = rgb(if fry.burnt then Style.burntColor else Style.fryColor)
			piece.ZIndex = 2
			piece.Parent = panel
			local fall = TweenService:Create(piece, TweenInfo.new(params.fallTime, Enum.EasingStyle.Linear), {
				Position = UDim2.fromScale(laneX(fry.lane), 1 - Style.bagSize.y / 2),
			})
			fall:Play()
			fall.Completed:Wait()
			if not running or gui ~= screen then
				return
			end
			if bagLane == fry.lane then
				local reporter = request
				if reporter then
					reporter(MINIGAME, FriesLogic.Actions.Catch, { index = index, t = os.clock() - startedAt })
				end
				squash()
				piece:Destroy()
			else
				-- Fallada: rebota hacia un lado y desaparece (toque de meme).
				local side = if fry.lane <= lanes / 2 then -1 else 1
				TweenService:Create(piece, TweenInfo.new(Style.bounceTime, Enum.EasingStyle.Bounce), {
					Position = UDim2.fromScale(laneX(fry.lane) + side * laneWidth / 2, 1),
					Rotation = side * Style.bounceRotation,
					BackgroundTransparency = 1,
				}):Play()
				task.delay(Style.bounceTime, function()
					piece:Destroy()
				end)
			end
		end)
	end

	-- Red de seguridad: si no llega ni Result ni Ended (p. ej. se pierde la conexión), se cierra solo.
	task.delay(params.duration + Style.resultSeconds + Style.safetyCloseSeconds, function()
		if gui == screen then
			close()
		end
	end)
	task.spawn(function()
		while running and gui == screen do
			bag.Position = UDim2.fromScale(laneX(bagLane), 1)
			task.wait()
		end
	end)
end

local function showResult(payload: unknown)
	local screen = gui
	if not screen or type(payload) ~= "table" then
		return
	end
	local result = payload :: { [string]: unknown }
	local accuracy = if type(result.accuracy) == "number" then result.accuracy :: number else 0
	local paid = if type(result.paid) == "number" then result.paid :: number else 0
	running = false
	local text = string.format(Texts.Jobs.FriesPaid, math.floor(accuracy * 100), paid)
	local position, size = Style.resultPosition, Style.resultSize
	label(screen, text, UDim2.fromScale(position.x, position.y), UDim2.fromScale(size.x, size.y))
	task.delay(Style.resultSeconds, function()
		if gui == screen then
			close()
		end
	end)
end

function FriesMinigame.onEvent(event: string, payload: unknown)
	if event == Events.Started and type(payload) == "table" then
		local params = parseParams((payload :: { [string]: unknown }).params)
		if params then
			run(params)
		end
	elseif event == FriesLogic.Events.Result then
		showResult(payload)
	elseif event == Events.Rejected and type(payload) == "table" then
		local reason = (payload :: { [string]: unknown }).reason
		local notify = notifier
		if notify and type(reason) == "string" then
			notify(Texts.Minigames.Rejected[reason] or Texts.Minigames.Rejected.Default)
		end
	elseif event == Events.Ended then
		-- Si terminó sin resultado (cancelado, muerte...), se cierra ya; si hubo resultado, lo cierra él.
		if running then
			close()
		end
	end
end

-- Boot.client conecta aquí el envío de intenciones y los avisos locales.
function FriesMinigame.setup(
	requester: (minigameType: string, action: string, payload: unknown) -> (),
	notify: (text: string) -> ()
)
	request = requester
	notifier = notify
end

return FriesMinigame
