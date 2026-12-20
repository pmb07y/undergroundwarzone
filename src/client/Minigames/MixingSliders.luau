--!strict
-- Las 5 palanquillas de la mezcla: pistas verticales que se arrastran con ratón o dedo (0 abajo, 1
-- arriba). Guarda las posiciones y marca si cambiaron desde el último envío.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Texts = require(Shared.Config.Texts)
local UiConfig = require(Shared.Config.Ui)

local MixingSliders = {}

export type Sliders = {
	knobs: { Frame },
	positions: { number },
	-- Devuelve si hubo cambios desde la última llamada (y los da por enviados).
	takeDirty: () -> boolean,
}

local Style = UiConfig.Mixing
local Layout = Style.layout

local function rgb(color: { r: number, g: number, b: number }): Color3
	return Color3.fromRGB(color.r, color.g, color.b)
end

local function bandLabel(parent: Instance, value: string, position: UDim2, size: UDim2)
	local widget = Instance.new("TextLabel")
	widget.BackgroundTransparency = 1
	widget.Position = position
	widget.Size = size
	widget.Font = Enum.Font.GothamBold
	widget.TextScaled = true
	widget.TextColor3 = rgb(Style.textColor)
	widget.Text = value
	widget.Parent = parent
end

function MixingSliders.build(
	parent: Instance,
	bands: number,
	start: number,
	connections: { RBXScriptConnection }
): Sliders
	local knobs: { Frame } = {}
	local positions: { number } = {}
	for index = 1, bands do
		positions[index] = start
	end
	local dirty = false
	local dragging: { track: Frame, index: number, input: InputObject }? = nil
	local area = Instance.new("Frame")
	area.BackgroundTransparency = 1
	area.Position = UDim2.fromScale(Layout.sliders.x, Layout.sliders.y)
	area.Size = UDim2.fromScale(Layout.sliders.w, Layout.sliders.h)
	area.Parent = parent
	local column = 1 / bands
	local function setKnob(index: number)
		knobs[index].Position = UDim2.fromScale(0.5, 1 - positions[index])
	end
	local function moveTo(screenY: number)
		local current = dragging
		if not current then
			return
		end
		local track = current.track
		local value = 1 - (screenY - track.AbsolutePosition.Y) / math.max(1, track.AbsoluteSize.Y)
		positions[current.index] = math.clamp(value, 0, 1)
		setKnob(current.index)
		dirty = true
	end
	for index = 1, bands do
		local track = Instance.new("Frame")
		track.AnchorPoint = Vector2.new(0.5, 0)
		track.Position = UDim2.fromScale(column * (index - 0.5), 0)
		track.Size = UDim2.fromScale(column * Layout.trackWidth, Layout.trackHeight)
		track.BackgroundColor3 = rgb(Style.trackColor)
		track.Active = true
		track.Parent = area
		local knob = Instance.new("Frame")
		knob.AnchorPoint = Vector2.new(0.5, 0.5)
		knob.Size = UDim2.fromScale(Layout.knobWidth, Layout.knobHeight)
		knob.BackgroundColor3 = rgb(Style.heatColors.Cold)
		knob.Parent = track
		knobs[index] = knob
		setKnob(index)
		bandLabel(
			area,
			Texts.Mixing.Bands[index] or "",
			UDim2.fromScale(column * (index - 1), Layout.bandLabelY),
			UDim2.fromScale(column, Layout.bandLabelHeight)
		)
		track.InputBegan:Connect(function(input: InputObject)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
				-- Se recuerda qué dedo (o el ratón) arrastra: otros dedos (joystick, saltar) no lo mueven.
				dragging = { track = track, index = index, input = input }
				moveTo(input.Position.Y)
			end
		end)
	end
	local function isMouseDrag(current: { input: InputObject }): boolean
		return current.input.UserInputType == Enum.UserInputType.MouseButton1
	end
	table.insert(
		connections,
		UserInputService.InputChanged:Connect(function(input: InputObject)
			local current = dragging
			if not current then
				return
			end
			local mouseMove = input.UserInputType == Enum.UserInputType.MouseMovement and isMouseDrag(current)
			if mouseMove or input == current.input then
				moveTo(input.Position.Y)
			end
		end)
	)
	table.insert(
		connections,
		UserInputService.InputEnded:Connect(function(input: InputObject)
			local current = dragging
			if not current then
				return
			end
			local mouseUp = input.UserInputType == Enum.UserInputType.MouseButton1 and isMouseDrag(current)
			if mouseUp or input == current.input then
				dragging = nil
			end
		end)
	)

	return {
		knobs = knobs,
		positions = positions,
		takeDirty = function(): boolean
			local was = dirty
			dirty = false
			return was
		end,
	}
end

return MixingSliders
