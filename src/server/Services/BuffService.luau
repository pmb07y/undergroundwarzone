--!strict
-- Buffs temporales por jugador (p. ej. "StudioFame" de la bebida): multiplicador + duración, fusionados
-- con BuffLogic (no se acumulan). Viven en memoria del servidor (no se guardan) y se pierden al salir
-- y en el reseteo (Fase 6 llama a clear). Al caducar se limpian solos.
-- Atributos para la UI: Buff_<id> (multiplicador) y Buff_<id>_EndsAt (workspace:GetServerTimeNow()).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlayerAttributes = require(Shared.Config.PlayerAttributes)
local BuffLogic = require(Shared.Minigames.BuffLogic)
local Signal = require(Shared.Util.Signal)

local BuffService = {}

-- (player, buffId, multiplier) al cambiar (multiplier 1 = terminado).
BuffService.changed = Signal.new() :: Signal.Signal<Player, string, number>

local buffs: { [Player]: { [string]: BuffLogic.Buff } } = {}

local function setAttributes(player: Player, buffId: string, buff: BuffLogic.Buff?)
	if player.Parent == nil then
		return
	end
	player:SetAttribute(PlayerAttributes.BuffPrefix .. buffId, if buff then buff.multiplier else nil)
	local endsAt = if buff then workspace:GetServerTimeNow() + (buff.expiresAt - os.clock()) else nil
	player:SetAttribute(PlayerAttributes.BuffPrefix .. buffId .. PlayerAttributes.BuffEndsAtSuffix, endsAt)
end

local function expire(player: Player, buffId: string)
	local byId = buffs[player]
	if byId then
		byId[buffId] = nil
	end
	setAttributes(player, buffId, nil)
	BuffService.changed.fire(player, buffId, 1)
end

function BuffService.apply(player: Player, buffId: string, multiplier: number, seconds: number)
	if multiplier <= 1 or seconds <= 0 or player.Parent == nil then
		return
	end
	local now = os.clock()
	local byId = buffs[player] or {}
	buffs[player] = byId
	local current = byId[buffId]
	local merged = BuffLogic.merge(current, multiplier, seconds, now)
	if merged == current then
		return
	end
	byId[buffId] = merged
	setAttributes(player, buffId, merged)
	BuffService.changed.fire(player, buffId, merged.multiplier)
	-- Caducidad: solo si esta misma entrada sigue activa (otra posterior la habrá sustituido).
	task.delay(merged.expiresAt - now, function()
		local live = buffs[player]
		if live and live[buffId] == merged then
			expire(player, buffId)
		end
	end)
end

-- Multiplicador activo (1 si no hay buff o ya caducó).
function BuffService.multiplier(player: Player, buffId: string): number
	local byId = buffs[player]
	local buff = byId and byId[buffId]
	return if BuffLogic.active(buff, os.clock()) then (buff :: BuffLogic.Buff).multiplier else 1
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
