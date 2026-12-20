--!strict
-- ProximityPrompt estándar de las tareas de los trabajos (distancia común de Config/Jobs).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local JobsConfig = require(Shared.Config.Jobs)

local JobPrompt = {}

function JobPrompt.create(
	part: BasePart,
	actionText: string,
	objectText: string,
	holdDuration: number,
	lineOfSight: boolean?
): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.HoldDuration = holdDuration
	prompt.MaxActivationDistance = JobsConfig.Common.PromptDistance
	prompt.RequiresLineOfSight = lineOfSight == true
	prompt.Parent = part
	return prompt
end

return JobPrompt
