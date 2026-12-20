--!strict
-- Resalta en el cliente los objetivos que el servidor ha asignado al jugador (Highlight local) y
-- permite fichar la salida. No decide nada: el servidor valida todas las tareas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapConfig = require(Shared.Config.MapLayoutConfig)
local UiConfig = require(Shared.Config.Ui)
local JobRemotes = require(Shared.Jobs.JobRemotes)
local Signal = require(Shared.Util.Signal)

local JobController = {}

-- (jobId?) al fichar (jobId) o salir (nil). La UI de la Fase 8 se engancha aquí.
JobController.shiftChanged = Signal.new() :: Signal.Signal<string?>

local highlights: { Highlight } = {}
local requestRemote: RemoteEvent? = nil
local currentJob: string? = nil

local function clearHighlights()
	for _, highlight in highlights do
		highlight:Destroy()
	end
	table.clear(highlights)
end

local function highlight(target: Instance)
	local color = MapConfig.JobSiteStyle.taskColor
	local effect = Instance.new("Highlight")
	effect.Name = "JobTarget"
	effect.FillColor = Color3.fromRGB(color.r, color.g, color.b)
	effect.OutlineColor = effect.FillColor
	effect.FillTransparency = UiConfig.JobHighlight.fillTransparency
	effect.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	effect.Adornee = target
	effect.Parent = target
	table.insert(highlights, effect)
end

function JobController.getJob(): string?
	return currentJob
end

function JobController.clockOut()
	local remote = requestRemote
	if remote then
		remote:FireServer(JobRemotes.Actions.ClockOut)
	end
end

function JobController.init()
	requestRemote = JobRemotes.request()
end

function JobController.start()
	JobRemotes.update().OnClientEvent:Connect(function(event: unknown, payload: unknown)
		if type(event) ~= "string" or type(payload) ~= "table" then
			return
		end
		local data = payload :: { [string]: unknown }
		if event == JobRemotes.Events.ClockedIn and type(data.jobId) == "string" then
			currentJob = data.jobId :: string
			JobController.shiftChanged.fire(currentJob)
		elseif event == JobRemotes.Events.ClockedOut then
			currentJob = nil
			clearHighlights()
			JobController.shiftChanged.fire(nil)
		elseif event == JobRemotes.Events.Targets and type(data.targets) == "table" then
			clearHighlights()
			-- Con StreamingEnabled un objetivo lejano puede llegar como nil: se ignora.
			for _, target in data.targets :: { unknown } do
				if typeof(target) == "Instance" then
					highlight(target :: Instance)
				end
			end
		end
	end)
end

return JobController
