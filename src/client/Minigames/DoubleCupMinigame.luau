--!strict
-- UI de "servir la bebida": un vaso vertical con la zona verde que manda el servidor. Mantener pulsado
-- (espacio, clic/toque en el botón o botón A del mando) llena el vaso a la velocidad de la sesión;
-- al soltar se envía Release. Se reportan los instantes { t }; el servidor decide el resultado.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Texts = require(Shared.Config.Texts)
local UiConfig = require(Shared.Config.Ui)
local DoubleCupLogic = require(Shared.Minigames.DoubleCupLogic)
local MinigameRemotes = require(Shared.Minigames.MinigameRemotes)

local DoubleCupMinigame = {}

local TYPE = DoubleCupLogic.Type
local ACTION = "DoubleCupPour"
local Style = UiConfig.DoubleCup
local Layout = Style.layout
local Events = MinigameRemotes.Events

local request: ((minigameType: string, action: string, payload: unknown) -> ())? = nil
local notifier: ((text: string) -> ())? = nil
local gui: ScreenGui? = nil
local connections: { RBXScriptConnection } = {}
-- ¿Llegó el resultado de la sesión abierta? (si no, Ended cierra al momento)
local hasResult = false

local function rgb(color: { r: number, g: number, b: number }): Color3
	return Color3.fromRGB(color.r, color.g, color.b)
end

local function close()
	ContextActionService:UnbindAction(ACTION)
	for _, current in connections do
		current:Disconnect()
	end
	table.clear(connections)
	local screen = gui
	gui = nil
	if screen then
		screen:Destroy()
	end
end

local function parseParams(raw: unknown): DoubleCupLogic.Params?
	if type(raw) ~= "table" then
		return nil
	end
	local params = raw :: { [string]: unknown }
	local greenStart, greenEnd, speed = params.greenStart, params.greenEnd, params.speed
	if type(greenStart) ~= "number" or type(greenEnd) ~= "number" or type(speed) ~= "number" or speed <= 0 then
		return nil
	end
	return { greenStart = greenStart, greenEnd = greenEnd, speed = speed }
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

local function run(params: DoubleCupLogic.Params)
	close()
	hasResult = false
	local startedAt = os.clock()
	local pressedAt: number? = nil
	local released = false
	local function report(action: string)
		local reporter = request
		if reporter then
			reporter(TYPE, action, { t = os.clock() - startedAt })
		end
	end
	local function press()
		if not pressedAt and not released then
			pressedAt = os.clock()
			report(DoubleCupLogic.Actions.Press)
		end
	end
	local function release()
		if pressedAt and not released then
			released = true
			report(DoubleCupLogic.Actions.Release)
		end
	end

	local screen = Instance.new("ScreenGui")
	screen.Name = "DoubleCupMinigame"
	screen.DisplayOrder = UiConfig.MinigameDisplayOrder
	screen.ResetOnSpawn = false
	gui = screen
	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(Style.panelSize.x, Style.panelSize.y)
	panel.BackgroundColor3 = rgb(Style.panelColor)
	panel.Parent = screen
	label(panel, Texts.DoubleCup.Title, UDim2.fromScale(0, 0), UDim2.fromScale(1 - Layout.cancel.w, Layout.textHeight))
	label(panel, Texts.DoubleCup.Hint, UDim2.fromScale(0, Layout.textHeight), UDim2.fromScale(1, Layout.textHeight))
	-- El vaso ocupa la parte central; 0 % abajo, 100 % arriba.
	local cup = Instance.new("Frame")
	cup.Position = UDim2.fromScale(Layout.cup.x, Layout.cup.y)
	cup.Size = UDim2.fromScale(Layout.cup.w, Layout.cup.h)
	cup.BackgroundColor3 = rgb(Style.cupColor)
	cup.ClipsDescendants = true
	cup.Parent = panel
	local green = Instance.new("Frame")
	green.AnchorPoint = Vector2.new(0, 1)
	green.Position = UDim2.fromScale(0, 1 - params.greenStart / 100)
	green.Size = UDim2.fromScale(1, (params.greenEnd - params.greenStart) / 100)
	green.BackgroundColor3 = rgb(Style.greenColor)
	green.BackgroundTransparency = Style.greenTransparency
	green.ZIndex = 3
	green.Parent = cup
	local liquid = Instance.new("Frame")
	liquid.AnchorPoint = Vector2.new(0, 1)
	liquid.Position = UDim2.fromScale(0, 1)
	liquid.Size = UDim2.fromScale(1, 0)
	liquid.BackgroundColor3 = rgb(Style.liquidColor)
	liquid.ZIndex = 2
	liquid.Parent = cup
	local hold = Instance.new("TextButton")
	hold.Position = UDim2.fromScale(Layout.button.x, Layout.button.y)
	hold.Size = UDim2.fromScale(Layout.button.w, Layout.button.h)
	hold.BackgroundColor3 = rgb(Style.buttonColor)
	hold.Font = Enum.Font.GothamBlack
	hold.TextScaled = true
	hold.TextColor3 = rgb(Style.textColor)
	hold.Text = Texts.DoubleCup.Hold
	hold.Parent = panel
	-- Ratón y táctil: el botón; teclado y mando: espacio / A.
	hold.MouseButton1Down:Connect(press)
	-- Soltar el ratón o el dedo en cualquier parte de la pantalla cuenta (no solo sobre el botón).
	table.insert(
		connections,
		UserInputService.InputEnded:Connect(function(input: InputObject)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
				release()
			end
		end)
	)
	local cancel = Instance.new("TextButton")
	cancel.AnchorPoint = Vector2.new(1, 0)
	cancel.Position = UDim2.fromScale(1, 0)
	cancel.Size = UDim2.fromScale(Layout.cancel.w, Layout.cancel.h)
	cancel.BackgroundColor3 = rgb(Style.panelColor)
	cancel.Font = Enum.Font.GothamBold
	cancel.TextScaled = true
	cancel.TextColor3 = rgb(Style.textColor)
	cancel.Text = Texts.DoubleCup.Cancel
	cancel.Parent = panel
	cancel.Activated:Connect(function()
		-- Antes de servir no se gasta carga; después, cancelar la pierde (el servidor lo decide).
		local reporter = request
		if reporter and not released then
			reporter(TYPE, MinigameRemotes.Actions.Cancel, nil)
		end
	end)
	ContextActionService:BindAction(ACTION, function(_name, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			press()
		elseif state == Enum.UserInputState.End then
			release()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)

	local stepped = RunService.RenderStepped:Connect(function()
		local held = if pressedAt and not released then os.clock() - pressedAt else nil
		if held then
			local level = math.min(100, held * params.speed)
			liquid.Size = UDim2.fromScale(1, level / 100)
		end
	end)
	table.insert(connections, stepped)
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function showResult(payload: unknown)
	local screen = gui
	if not screen or type(payload) ~= "table" then
		return
	end
	hasResult = true
	local grade = (payload :: { [string]: unknown }).grade
	-- Solo el titular: el detalle del buff llega como notificación del servidor.
	local headline = if type(grade) == "string" then Texts.DoubleCup.Headlines[grade] else nil
	if headline then
		label(
			screen,
			headline,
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

function DoubleCupMinigame.onEvent(event: string, payload: unknown)
	if event == Events.Started and type(payload) == "table" then
		local params = parseParams((payload :: { [string]: unknown }).params)
		if params then
			run(params)
		end
	elseif event == DoubleCupLogic.Events.Result then
		showResult(payload)
	elseif event == Events.Rejected and type(payload) == "table" then
		local reason = (payload :: { [string]: unknown }).reason
		local notify = notifier
		if notify and type(reason) == "string" then
			notify(Texts.Minigames.Rejected[reason] or Texts.Minigames.Rejected.Default)
		end
	elseif event == Events.Ended then
		-- Sin resultado (cancelado, tiempo agotado): se cierra ya; con resultado, lo cierra showResult.
		if not hasResult then
			close()
		end
	end
end

function DoubleCupMinigame.setup(
	requester: (minigameType: string, action: string, payload: unknown) -> (),
	notify: (text: string) -> ()
)
	request = requester
	notifier = notify
end

return DoubleCupMinigame
