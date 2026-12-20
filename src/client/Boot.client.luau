--!strict
-- Único punto de entrada del cliente: arranca los controladores en orden (init de todos, luego start).

local Client = script.Parent
local DataController = require(Client.Controllers.DataController)
local HudController = require(Client.Controllers.HudController)
local JobController = require(Client.Controllers.JobController)
local JobPanelController = require(Client.Controllers.JobPanelController)
local MapController = require(Client.Controllers.MapController)
local MenuController = require(Client.Controllers.MenuController)
local MinigameController = require(Client.Controllers.MinigameController)
local NotificationController = require(Client.Controllers.NotificationController)
local RescueController = require(Client.Controllers.RescueController)
local ResetScreenController = require(Client.Controllers.ResetScreenController)
local ShopController = require(Client.Controllers.ShopController)
local StudioPanelController = require(Client.Controllers.StudioPanelController)

type Controller = {
	init: () -> (),
	start: () -> (),
}

local CONTROLLERS: { { name: string, controller: Controller } } = {
	{ name = "DataController", controller = DataController },
	{ name = "NotificationController", controller = NotificationController },
	{ name = "HudController", controller = HudController },
	{ name = "JobController", controller = JobController },
	{ name = "JobPanelController", controller = JobPanelController },
	{ name = "ShopController", controller = ShopController },
	{ name = "StudioPanelController", controller = StudioPanelController },
	{ name = "MapController", controller = MapController },
	{ name = "RescueController", controller = RescueController },
	{ name = "MenuController", controller = MenuController },
	{ name = "ResetScreenController", controller = ResetScreenController },
	{ name = "MinigameController", controller = MinigameController },
}

-- Minijuegos de cliente: reciben los eventos del servidor a través de MinigameController.
local FriesMinigame = require(Client.Minigames.FriesMinigame)
FriesMinigame.setup(MinigameController.request, function(text: string)
	NotificationController.show("Info", text)
end)
MinigameController.register("Fries", FriesMinigame)
local DoubleCupMinigame = require(Client.Minigames.DoubleCupMinigame)
DoubleCupMinigame.setup(MinigameController.request, function(text: string)
	NotificationController.show("Info", text)
end)
MinigameController.register("DoubleCup", DoubleCupMinigame)
local MixingMinigame = require(Client.Minigames.MixingMinigame)
MixingMinigame.setup(MinigameController.request, function(text: string)
	NotificationController.show("Info", text)
end)
MinigameController.register("Mixing", MixingMinigame)

for _, entry in CONTROLLERS do
	entry.controller.init()
end
for _, entry in CONTROLLERS do
	task.spawn(entry.controller.start)
end
