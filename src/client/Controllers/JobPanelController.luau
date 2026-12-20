--!strict
-- Panel de trabajo (Fase 8): visible solo durante un turno. Muestra el trabajo, qué hay que hacer,
-- las tareas pagadas en el turno, lo ganado en la última hora frente al tope y el botón de salida.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Texts = require(Shared.Config.Texts)
local Theme = require(Shared.Config.Theme)
local UiConfig = require(Shared.Config.Ui)
local JobRemotes = require(Shared.Jobs.JobRemotes)
local HudFormat = require(Shared.Ui.HudFormat)
local Widgets = require(script.Parent.Parent.Ui.Widgets)
local JobController = require(script.Parent.JobController)

local JobPanelController = {}

local T = Texts.JobPanel
local Style = UiConfig.JobPanel

type Refs = { screen: ScreenGui, title: TextLabel, task: TextLabel, done: TextLabel, cap: Widgets.Bar }

local refs: Refs? = nil
local tasksDone = 0

local function build(): Refs
	local screen = Widgets.screen("JobPanel", Style.displayOrder)
	screen.Enabled = false
	local panel = Widgets.panel(screen, "Panel")
	panel.AnchorPoint = Vector2.new(1, 0.5)
	panel.Position = UDim2.new(1, -Style.margin, Style.verticalPosition, 0)
	panel.Size = UDim2.fromOffset(Style.width, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	Widgets.padding(panel)
	Widgets.list(panel)
	local title = Widgets.label(panel, "", "Text", Theme.Fonts.Title)
	local task = Widgets.label(panel, "", "Muted")
	task.AutomaticSize = Enum.AutomaticSize.Y
	local done = Widgets.label(panel, "")
	local cap = Widgets.bar(panel, "Money")
	local clockOut = Widgets.button(panel, T.ClockOut, JobController.clockOut, "Danger")
	for order, item in { title, task, done, cap.frame, clockOut } :: { GuiObject } do
		item.LayoutOrder = order
	end
	return { screen = screen, title = title, task = task, done = done, cap = cap }
end

local function onShift(jobId: string?)
	local ui = refs
	if not ui then
		return
	end
	ui.screen.Enabled = jobId ~= nil
	if not jobId then
		return
	end
	tasksDone = 0
	ui.title.Text = string.format(T.Title, Texts.Jobs.Names[jobId] or Texts.Jobs.UnknownJob)
	ui.task.Text = T.Tasks[jobId] or ""
	ui.done.Text = string.format(T.Done, tasksDone)
	ui.cap.set(0, "")
end

local function onProgress(payload: { [string]: unknown }, first: boolean)
	local ui = refs
	local earned, cap, paid = payload.earned, payload.cap, payload.paid
	if not ui or type(earned) ~= "number" or type(cap) ~= "number" or cap <= 0 then
		return
	end
	-- El primer progreso llega al fichar; los siguientes, con cada tarea (solo cuentan las pagadas).
	if not first and type(paid) == "number" and paid > 0 then
		tasksDone += 1
	end
	ui.done.Text = string.format(T.Done, tasksDone)
	ui.cap.set(earned / cap, string.format(T.Cap, HudFormat.number(earned), HudFormat.number(cap)))
end

function JobPanelController.init() end

function JobPanelController.start()
	refs = build()
	local awaitingFirst = false
	JobController.shiftChanged.connect(function(jobId: string?)
		awaitingFirst = jobId ~= nil
		onShift(jobId)
	end)
	JobRemotes.update().OnClientEvent:Connect(function(event: unknown, payload: unknown)
		if event == JobRemotes.Events.Progress and type(payload) == "table" then
			onProgress(payload :: { [string]: unknown }, awaitingFirst)
			awaitingFirst = false
		end
	end)
end

return JobPanelController
