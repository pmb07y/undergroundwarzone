--!strict
-- Único punto de entrada del servidor: primero construye el mapa y después arranca los servicios en orden.
-- init() de todos antes de start() de ninguno, para que un servicio pueda usar a otro ya inicializado.

local Server = script.Parent
local MapBuilder = require(Server.MapBuilder.MapBuilder)
local DataService = require(Server.Services.DataService)
local EconomyService = require(Server.Services.EconomyService)
local FameService = require(Server.Services.FameService)
local NotifyService = require(Server.Services.NotifyService)
local PassiveIncomeService = require(Server.Services.PassiveIncomeService)
local PlotService = require(Server.Services.PlotService)
local RankService = require(Server.Services.RankService)
local StudioService = require(Server.Services.StudioService)
local SessionManager = require(Server.Minigames.SessionManager)

type Service = {
	init: () -> (),
	start: () -> (),
}

-- DataService primero: el resto de servicios leen datos del jugador.
local SERVICES: { { name: string, service: Service } } = {
	{ name = "DataService", service = DataService },
	{ name = "NotifyService", service = NotifyService },
	{ name = "EconomyService", service = EconomyService },
	{ name = "FameService", service = FameService },
	{ name = "RankService", service = RankService },
	{ name = "PlotService", service = PlotService },
	{ name = "StudioService", service = StudioService },
	{ name = "PassiveIncomeService", service = PassiveIncomeService },
	{ name = "SessionManager", service = SessionManager },
}

MapBuilder.build()

for _, entry in SERVICES do
	entry.service.init()
end
for _, entry in SERVICES do
	task.spawn(entry.service.start)
end

print(`[Boot] servidor listo ({#SERVICES} servicios)`)
