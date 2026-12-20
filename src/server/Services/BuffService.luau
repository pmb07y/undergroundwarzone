--!strict
-- Buffs temporales por jugador (p. ej. "StudioFame" de la bebida): multiplicador + duración. No se
-- acumulan: se queda el multiplicador mayor y la duración que acabe más tarde. Viven en memoria del
-- servidor (no se guardan) y se pierden al salir y en el reseteo (Fase 6 llama a clear).
-- Atributos para la UI: Buff_<id> (multiplicador) y Buff_<id>_EndsAt (workspace:GetServerTimeNow()).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Signal = require(Shared.Util.Signal)

local BuffService = {}

type Buff = { multiplier: number, expiresAt: number }

-- (player, buffId, multiplier) al aplicar (multiplier 1 = terminado).
BuffService.changed = Signal.new() :: Signal.Signal<Player, string, number>

local buffs: { [Player]: { [string]: Buff } } = {}

local function setAttributes(player: Player, buffId: string, buff: Buff?)
	if player.Parent == nil then
		return
	end
	player:SetAttribute(`Buff_{buffId}`, if buff then buff.multiplier else nil)
	local endsAt = if buff then workspace:GetServerTimeNow() + (buff.expiresAt - os.clock()) else nil
	player:SetAttribute(`Buff_{buffId}_EndsAt`, endsAt)
end

function BuffService.apply(player: Player, buffId: string, multiplier: number, seconds: number)
	if multiplier <= 1 or seconds <= 0 then
		return
	end
	local now = os.clock()
	local byId = buffs[player] or {}
	buffs[player] = byId
	local current = byId[buffId]
	local alive = current ~= nil and current.expiresAt > now
	local buff: Buff = {
		multiplier = if alive and current then math.max(current.multiplier, multiplier) else multiplier,
		expiresAt = if alive and current then math.max(current.expiresAt, now + seconds) else now + seconds,
	}
	byId[buffId] = buff
	setAttributes(player, buffId, buff)
	BuffService.changed.fire(player, buffId, buff.multiplier)
end

-- Multiplicador activo (1 si no hay buff o ya caducó).
function BuffService.multiplier(player: Player, buffId: string): number
	local byId = buffs[player]
	local buff = byId and byId[buffId]
	if not buff then
		return 1
	end
	if buff.expiresAt <= os.clock() then
		(byId :: { [string]: Buff })[buffId] = nil
		setAttributes(player, buffId, nil)
		BuffService.changed.fire(player, buffId, 1)
		return 1
	end
	return buff.multiplier
end

function BuffService.clear(player: Player)
	local byId = buffs[player]
	buffs[player] = nil
	for buffId in byId or {} do
		setAttributes(player, buffId, nil)
		BuffService.changed.fire(player, buffId, 1)
	end
end

function BuffService.init() end

function BuffService.start()
	Players.PlayerRemoving:Connect(function(player: Player)
		buffs[player] = nil
	end)
end

return BuffService
