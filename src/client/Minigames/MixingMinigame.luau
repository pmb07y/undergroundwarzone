--!strict
-- UI de la mezcla con EQ: 5 palanquillas verticales (arrastrar con ratón o dedo). Se envían las
-- posiciones como mucho `updatesPerSecond` veces por segundo; el servidor responde con la calidad
-- redondeada y la cercanía de cada banda, que colorea cada palanquilla. La barra de calidad se mueve
-- suavizada entre respuestas. "Terminar mezcla" se activa tras el tiempo mínimo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Texts = require(Shared.Config.Texts)
local UiConfig = require(Shared.Config.Ui)
local MinigameRemotes = require(Shared.Minigames.MinigameRemotes)
local MixingLogic = require(Shared.Minigames.MixingLogic)
local MixingSliders = require(script.Parent.MixingSliders)

local MixingMinigame = {}

type Params = { bands: number, start: number, minSeconds: number, maxSeconds: number, updatesPerSecond: number }

local TYPE = MixingLogic.Type
local Style = UiConfig.Mixing
local Layout = Style.layout
local Events = MinigameRemotes.Events

local request: ((minigameType: string, action: string, payload: unknown) -> ())? = nil
local notifier: ((text: string) -> ())? = nil
local gui: ScreenGui? = nil
local connections: { RBXScriptConnection } = {}
local hasResult = false
-- Estado de la sesión abierta.
local knobs: { Frame } = {}
local targetQuality = 0

local function rgb(color: { r: number, g: number, b: number }): Color3
	return Color3.fromRGB(color.r, color.g, color.b)
end

local function close()
	for _, current in connections do
		current:Disconnect()
	end
	table.clear(connections)
	table.clear(knobs)
	local screen = gui
	gui = nil
	if screen then
		screen:Destroy()
	end
end

local function send(action: string, payload: unknown)
	local reporter = request
	if reporter then
		reporter(TYPE, action, payload)
	end
end

local function parseParams(raw: unknown): Params?
	if type(raw) ~= "table" then
		return nil
	end
	local p = raw :: { [string]: unknown }
	if
		type(p.bands) ~= "number"
		or type(p.start) ~= "number"
		or type(p.minSeconds) ~= "number"
		or type(p.maxSeconds) ~= "number"
		or type(p.updatesPerSecond) ~= "number"
	then
		return nil
	end
	return {
		bands = p.bands :: number,
		start = p.start :: number,
		minSeconds = p.minSeconds :: number,
		maxSeconds = p.maxSeconds :: number,
		updatesPerSecond = math.max(1, p.updatesPerSecond :: number),
	}
end

local function label(parent: Instance, value: string, position: UDim2, size: UDim2): TextLabel
	local widget = Instance.new("TextLabel")
	widget.BackgroundTransparency = 1
	widget.Position = position
	widget.Size = size
	widget.Font = Enum.Font.GothamBold
	widget.TextScaled = true
	widget.TextColor3 = rgb(Style.textColor)
	widget.Text = value
	widget.Parent = parent
	return widget
end

local function button(parent: Instance, text: string, position: UDim2, size: UDim2): TextButton
	local widget = Instance.new("TextButton")
	widget.Position = position
	widget.Size = size
	widget.BackgroundColor3 = rgb(Style.buttonColor)
	widget.Font = Enum.Font.GothamBlack
	widget.TextScaled = true
	widget.TextColor3 = rgb(Style.textColor)
	widget.Text = text
	widget.Parent = parent
	return widget
end

local function run(params: Params)
	close()
	hasResult = false
	targetQuality = 0
	local startedAt = os.clock()
	local lastSent = -math.huge

	local screen = Instance.new("ScreenGui")
	screen.Name = "MixingMinigame"
	screen.DisplayOrder = UiConfig.MinigameDisplayOrder
	screen.ResetOnSpawn = false
	gui = screen
	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(Style.panelSize.x, Style.panelSize.y)
	panel.BackgroundColor3 = rgb(Style.panelColor)
	panel.Parent = screen
	label(panel, Texts.Mixing.Title, UDim2.fromScale(0, 0), UDim2.fromScale(1 - Layout.cancel.w, Layout.textHeight))
	label(panel, Texts.Mixing.Hint, UDim2.fromScale(0, Layout.textHeight), UDim2.fromScale(1, Layout.textHeight))

	local sliders = MixingSliders.build(panel, params.bands, params.start, connections)
	knobs = sliders.knobs

	local bar = Instance.new("Frame")
	bar.Position = UDim2.fromScale(Layout.qualityBar.x, Layout.qualityBar.y)
	bar.Size = UDim2.fromScale(Layout.qualityBar.w, Layout.qualityBar.h)
	bar.BackgroundColor3 = rgb(Style.trackColor)
	bar.Parent = panel
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = rgb(Style.qualityColor)
	fill.Parent = bar
	local qualityText = label(bar, string.format(Texts.Mixing.Quality, 0), UDim2.fromScale(0, 0), UDim2.fromScale(1, 1))
	qualityText.ZIndex = 2

	local finish = button(
		panel,
		Texts.Mixing.Finish,
		UDim2.fromScale(Layout.finish.x, Layout.finish.y),
		UDim2.fromScale(Layout.finish.w, Layout.finish.h)
	)
	finish.Activated:Connect(function()
		-- Antes de terminar, las posiciones finales (el servidor puntúa con lo último recibido).
		sliders.takeDirty()
		send(MixingLogic.Actions.Move, table.clone(sliders.positions))
		send(MixingLogic.Actions.Finish, nil)
	end)
	local cancel = button(
		panel,
		Texts.Mixing.Cancel,
		UDim2.fromScale(1 - Layout.cancel.w, 0),
		UDim2.fromScale(Layout.cancel.w, Layout.cancel.h)
	)
	cancel.AnchorPoint = Vector2.new(0, 0)
	cancel.Activated:Connect(function()
		send(MinigameRemotes.Actions.Cancel, nil)
	end)

	local shown = 0
	local interval = 1 / params.updatesPerSecond
	table.insert(
		connections,
		RunService.RenderStepped:Connect(function(dt: number)
			local now = os.clock()
			if now - lastSent >= interval and sliders.takeDirty() then
				lastSent = now
				send(MixingLogic.Actions.Move, table.clone(sliders.positions))
			end
			shown += (targetQuality - shown) * math.min(1, dt * Style.qualitySmoothing)
			fill.Size = UDim2.fromScale(shown / 100, 1)
			qualityText.Text = string.format(Texts.Mixing.Quality, math.round(shown))
			local ready = now - startedAt >= params.minSeconds
			finish.BackgroundColor3 = rgb(if ready then Style.buttonColor else Style.disabledColor)
		end)
	)
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function applyFeedback(payload: unknown)
	if type(payload) ~= "table" then
		return
	end
	local data = payload :: { [string]: unknown }
	if type(data.quality) == "number" then
		targetQuality = math.clamp(data.quality :: number, 0, 100)
	end
	local heat = data.heat
	if type(heat) == "table" then
		for index, knob in knobs do
			local level = (heat :: { unknown })[index]
			local color = if type(level) == "string" then Style.heatColors[level] else nil
			if color then
				knob.BackgroundColor3 = rgb(color)
			end
		end
	end
end

local function showResult(payload: unknown)
	local screen = gui
	if not screen or type(payload) ~= "table" then
		return
	end
	hasResult = true
	-- Con el resultado, el panel deja de enviar y de responder (queda solo a la vista).
	for _, current in connections do
		current:Disconnect()
	end
	table.clear(connections)
	local quality = (payload :: { [string]: unknown }).quality
	if type(quality) == "number" then
		label(
			screen,
			string.format(Texts.Mixing.Quality, quality),
			UDim2.fromScale(Layout.result.x, Layout.result.y),
			UDim2.fromScale(Layout.result.w, Layout.result.h)
		)
	end
	task.delay(Style.resultSeconds, function()
		if gui == screen then
			close()
		end
	end)
end

function MixingMinigame.onEvent(event: string, payload: unknown)
	if event == Events.Started and type(payload) == "table" then
		local params = parseParams((payload :: { [string]: unknown }).params)
		if params then
			run(params)
		end
	elseif event == MixingLogic.Events.Feedback then
		applyFeedback(payload)
	elseif event == MixingLogic.Events.Result then
		showResult(payload)
	elseif event == Events.Rejected and type(payload) == "table" then
		local reason = (payload :: { [string]: unknown }).reason
		local notify = notifier
		if notify and type(reason) == "string" then
			notify(Texts.Minigames.Rejected[reason] or Texts.Minigames.Rejected.Default)
		end
	elseif event == Events.Ended then
		if not hasResult then
			close()
		end
	end
end

function MixingMinigame.setup(
	requester: (minigameType: string, action: string, payload: unknown) -> (),
	notify: (text: string) -> ()
)
	request = requester
	notifier = notify
end

return MixingMinigame
