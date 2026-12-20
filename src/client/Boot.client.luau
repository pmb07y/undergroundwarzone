--!strict
-- Único punto de entrada del cliente: arranca los controladores en orden (init de todos, luego start).

local Client = script.Parent
local DataController = require(Client.Controllers.DataController)
local MinigameController = require(Client.Controllers.MinigameController)

type Controller = {
	init: () -> (),
	start: () -> (),
}

local CONTROLLERS: { { name: string, controller: Controller } } = {
	{ name = "DataController", controller = DataController },
	{ name = "MinigameController", controller = MinigameController },
}

for _, entry in CONTROLLERS do
	entry.controller.init()
end
for _, entry in CONTROLLERS do
	task.spawn(entry.controller.start)
end
