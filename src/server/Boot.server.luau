--!strict
-- Único punto de entrada del servidor: primero construye el mapa y después arranca los servicios en orden.
-- init() de todos antes de start() de ninguno, para que un servicio pueda usar a otro ya inicializado.

local Server = script.Parent
local MapBuilder = require(Server.MapBuilder.MapBuilder)
local AvatarService = require(Server.Services.AvatarService)
local BuffService = require(Server.Services.BuffService)
local CombatService = require(Server.Services.CombatService)
local DataService = require(Server.Services.DataService)
local EconomyService = require(Server.Services.EconomyService)
local FameService = require(Server.Services.FameService)
local JobService = require(Server.Services.JobService)
local NotifyService = require(Server.Services.NotifyService)
local PassiveIncomeService = require(Server.Services.PassiveIncomeService)
local PlotService = require(Server.Services.PlotService)
local RankService = require(Server.Services.RankService)
local RescueService = require(Server.Services.RescueService)
local ResetService = require(Server.Services.ResetService)
local ShopService = require(Server.Services.ShopService)
local StudioService = require(Server.Services.StudioService)
local ZoneService = require(Server.Services.ZoneService)
local SessionManager = require(Server.Minigames.SessionManager)
local DoubleCupMinigame = require(Server.Minigames.DoubleCupMinigame)
local MixingMinigame = require(Server.Minigames.MixingMinigame)

-- Trabajos: se registran en JobService antes de init() (JobService no los requiere: sin ciclos).
JobService.register("FastFood", require(Server.Jobs.FastFoodJob))
JobService.register("Construction", require(Server.Jobs.ConstructionJob))
JobService.register("Gardening", require(Server.Jobs.GardeningJob))
JobService.register("HouseCleaning", require(Server.Jobs.HouseCleaningJob))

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
	{ name = "ZoneService", service = ZoneService },
	{ name = "BuffService", service = BuffService },
	{ name = "AvatarService", service = AvatarService },
	{ name = "ShopService", service = ShopService },
	{ name = "CombatService", service = CombatService },
	{ name = "ResetService", service = ResetService },
	{ name = "RescueService", service = RescueService },
	{ name = "JobService", service = JobService },
	{ name = "DoubleCupMinigame", service = DoubleCupMinigame },
	{ name = "MixingMinigame", service = MixingMinigame },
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
