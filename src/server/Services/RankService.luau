--!strict
-- Rango 1–5 derivado de la fama y de las GPUs colocadas (RankRules). Sube solo; el único camino para
-- bajarlo es el reseteo total (Fase 6), que reescribe los datos con los valores iniciales.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RanksConfig = require(Shared.Config.Ranks)
local Texts = require(Shared.Config.Texts)
local RankRules = require(Shared.Economy.RankRules)
local Signal = require(Shared.Util.Signal)
local DataService = require(script.Parent.DataService)
local FameService = require(script.Parent.FameService)
local NotifyService = require(script.Parent.NotifyService)

local RankService = {}

-- (player, newRank, oldRank)
RankService.rankChanged = Signal.new() :: Signal.Signal<Player, number, number>

function RankService.getRank(player: Player): number
	local data = DataService.get(player)
	return if data then data.rank else 1
end

-- Recalcula el rango. Se llama solo al cargar y al ganar fama; quien cambie las GPUs colocadas
-- (StudioService, Fase 3/5) debe llamarlo también, porque los rangos 3–5 exigen GPUs.
function RankService.refresh(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local oldRank = data.rank
	local newRank = RankRules.next(oldRank, data.fame, #data.gpus, RanksConfig)
	if newRank == oldRank then
		return
	end
	if not DataService.update(player, function(mutable)
		mutable.rank = newRank
	end) then
		return
	end
	NotifyService.send(
		player,
		"Success",
		string.format(Texts.Ranks.RankUp, newRank, RankRules.name(newRank, RanksConfig))
	)
	RankService.rankChanged.fire(player, newRank, oldRank)
end

function RankService.init() end

function RankService.start()
	DataService.loaded.connect(function(player: Player)
		RankService.refresh(player)
	end)
	FameService.fameChanged.connect(function(player: Player)
		RankService.refresh(player)
	end)
end

return RankService
