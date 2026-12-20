--!strict
-- Framework de minijuegos (servidor). Patrón común a todos los minijuegos:
-- sesión creada por el servidor, parámetros aleatorios del servidor, tiempo medido en servidor
-- con tolerancia de latencia y resultado calculado en servidor. El cliente solo envía intenciones.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MinigamesConfig = require(Shared.Config.Minigames)
local MinigameRemotes = require(Shared.Minigames.MinigameRemotes)
local MinigameTypes = require(Shared.Types.MinigameTypes)
local Net = require(Shared.Net.Net)
local Maid = require(Shared.Util.Maid)
local SessionRegistry = require(script.Parent.SessionRegistry)

export type Session = SessionRegistry.Session
export type EndReason = MinigameTypes.EndReason

export type MinigameHandler = {
	-- Validaciones propias (distancia, zona, turno...). Opcional.
	canStart: ((player: Player) -> (boolean, string?))?,
	-- Prepara el estado secreto y devuelve los parámetros públicos para el cliente.
	onStart: (player: Player, session: Session) -> unknown,
	-- Acción del cliente; el payload llega sin validar y el minijuego debe comprobarlo.
	onAction: (player: Player, session: Session, action: string, payload: unknown) -> (),
	onEnd: (player: Player, session: Session, reason: EndReason) -> (),
}

local SessionConfig = MinigamesConfig.Session

local SessionManager = {}

local handlers: { [string]: MinigameHandler } = {}
local registry = SessionRegistry.new(SessionConfig.DefaultCooldown, SessionConfig.Cooldowns)
local playerMaids: { [Player]: Maid.Maid } = {}
local updateRemote: RemoteEvent? = nil

local function now(): number
	return os.clock()
end

function SessionManager.register(minigameType: string, handler: MinigameHandler)
	if handlers[minigameType] then
		error(`[SessionManager] minijuego duplicado: {minigameType}`)
	end
	handlers[minigameType] = handler
end

function SessionManager.send(player: Player, minigameType: string, event: string, payload: unknown)
	local remote = updateRemote
	-- Sin enviar a jugadores que ya se fueron (FireClient lanzaría un error).
	if remote and player.Parent ~= nil then
		remote:FireClient(player, minigameType, event, payload)
	end
end

function SessionManager.getSession(player: Player): Session?
	return SessionRegistry.get(registry, player.UserId)
end

-- Segundos transcurridos desde el inicio de la sesión, medidos en el servidor.
function SessionManager.elapsed(session: Session): number
	return now() - session.startedAt
end

function SessionManager.withinWindow(reported: number, windowStart: number, windowEnd: number): boolean
	return SessionRegistry.withinWindow(reported, windowStart, windowEnd, SessionConfig.LatencyTolerance)
end

function SessionManager.startSession(player: Player, minigameType: string): (Session?, string?)
	local handler = handlers[minigameType]
	if not handler then
		return nil, "UnknownMinigame"
	end
	local ok, reason = SessionRegistry.canStart(registry, player.UserId, minigameType, now())
	if not ok then
		return nil, reason
	end
	if handler.canStart then
		local allowed, why = handler.canStart(player)
		if not allowed then
			return nil, why or "NotAllowed"
		end
	end
	local session = SessionRegistry.start(registry, player.UserId, minigameType, now())
	local params = handler.onStart(player, session)
	SessionManager.send(player, minigameType, MinigameRemotes.Events.Started, { id = session.id, params = params })
	return session, nil
end

function SessionManager.endSession(player: Player, reason: EndReason)
	local session = SessionRegistry.finish(registry, player.UserId, now())
	if not session then
		return
	end
	local handler = handlers[session.minigameType]
	if handler then
		handler.onEnd(player, session, reason)
	end
	SessionManager.send(
		player,
		session.minigameType,
		MinigameRemotes.Events.Ended,
		{ id = session.id, reason = reason }
	)
end

local function onRequest(player: Player, args: { unknown })
	local minigameType = args[1] :: string
	local action = args[2] :: string
	local payload = args[3]
	if action == MinigameRemotes.Actions.Start then
		local _, reason = SessionManager.startSession(player, minigameType)
		if reason then
			SessionManager.send(player, minigameType, MinigameRemotes.Events.Rejected, { reason = reason })
		end
		return
	end
	local session = SessionManager.getSession(player)
	-- Solo se aceptan acciones de la sesión activa y del mismo tipo.
	if not session or session.minigameType ~= minigameType then
		return
	end
	if action == MinigameRemotes.Actions.Cancel then
		SessionManager.endSession(player, "Cancelled")
		return
	end
	local handler = handlers[minigameType]
	if handler then
		handler.onAction(player, session, action, payload)
	end
end

local function watchCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		local maid = playerMaids[player]
		if maid then
			maid.give(humanoid.Died:Connect(function()
				SessionManager.endSession(player, "Died")
			end))
		end
	end
end

local function onPlayerAdded(player: Player)
	local maid = Maid.new()
	playerMaids[player] = maid
	maid.give(player.CharacterAdded:Connect(function(character: Model)
		watchCharacter(player, character)
	end))
	if player.Character then
		task.spawn(watchCharacter, player, player.Character)
	end
end

local function onPlayerRemoving(player: Player)
	SessionManager.endSession(player, "Left")
	SessionRegistry.forget(registry, player.UserId)
	local maid = playerMaids[player]
	if maid then
		maid.clean()
		playerMaids[player] = nil
	end
end

local function sweepExpired()
	for _, ownerId in SessionRegistry.expired(registry, now(), SessionConfig.MaxDuration) do
		local player = Players:GetPlayerByUserId(ownerId)
		if player then
			SessionManager.endSession(player, "Timeout")
		else
			SessionRegistry.forget(registry, ownerId)
		end
	end
end

function SessionManager.init()
	updateRemote = MinigameRemotes.update()
	MinigameRemotes.request()
end

function SessionManager.start()
	Net.onServerEvent(
		MinigameRemotes.request(),
		{ bucket = "Minigame", argTypes = { "string", "string", "unknown" } },
		onRequest
	)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	task.spawn(function()
		while true do
			task.wait(SessionConfig.SweepInterval)
			sweepExpired()
		end
	end)
end

return SessionManager
