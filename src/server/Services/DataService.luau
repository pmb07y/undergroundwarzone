--!strict
-- Datos persistentes del jugador sobre DataStoreService con session locking propio (ver SessionLock).
-- Carga al entrar (migra y sanea), autosave periódico, guardado al salir y en BindToClose.
-- Es el único módulo que escribe en el DataStore de jugadores; el resto de servicios cambian datos
-- con DataService.update, que además replica el estado visible al cliente.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DataConfig = require(Shared.Config.Data)
local Texts = require(Shared.Config.Texts)
local PlayerDataSchema = require(Shared.Data.PlayerDataSchema)
local Signal = require(Shared.Util.Signal)

local DataFolder = script.Parent.Parent.Data
local DataReplicator = require(DataFolder.DataReplicator)
local Migrations = require(DataFolder.Migrations)
local PlayerStore = require(DataFolder.PlayerStore)
local SessionLock = require(DataFolder.SessionLock)

export type PlayerData = PlayerDataSchema.PlayerData

type Session = {
	player: Player,
	owner: SessionLock.Owner,
	data: PlayerData,
	-- os.clock() hasta el que ya se sumó el tiempo jugado.
	lastAccounted: number,
	saving: boolean,
	-- Otro servidor tomó el lock: esta sesión ya no puede escribir.
	lost: boolean,
}

local DataService = {}

-- (player, data) al terminar de cargar. Los servicios que dependen de datos se enganchan aquí.
DataService.loaded = Signal.new() :: Signal.Signal<Player, PlayerData>
-- (player, data) justo antes del guardado final al salir: último momento para cambiar datos.
DataService.releasing = Signal.new() :: Signal.Signal<Player, PlayerData>

local sessions: { [Player]: Session } = {}
local loading: { [Player]: boolean } = {}
-- Guardados finales en curso por UserId: una nueva carga del mismo jugador espera a que terminen.
local pendingReleases: { [number]: number } = {}
local shuttingDown = false
local jobId = if game.JobId ~= "" then game.JobId else "studio"

local KICK_MESSAGES: { [PlayerStore.LoadResult]: string } = {
	Locked = Texts.Data.Locked,
	LoadFailed = Texts.Data.LoadFailed,
	FutureVersion = Texts.Data.FutureVersion,
}

local function kick(player: Player, message: string)
	if player.Parent ~= nil then
		player:Kick(message)
	end
end

local function accountTime(session: Session)
	-- Solo segundos enteros; el resto se queda para el siguiente guardado.
	local whole = math.floor(os.clock() - session.lastAccounted)
	session.data.stats.timePlayed += whole
	session.lastAccounted += whole
end

local function commit(session: Session, release: boolean): boolean
	if session.lost then
		return false
	end
	accountTime(session)
	local status = PlayerStore.commit(session.player.UserId, session.owner, session.data :: any, release)
	if status == "LockLost" then
		session.lost = true
		warn(`[DataService] {session.player.UserId} perdió el lock: otro servidor tiene sus datos`)
		kick(session.player, Texts.Data.LockLost)
	end
	return status == "Saved" or status == "Released"
end

local function releaseSession(session: Session)
	local userId = session.player.UserId
	pendingReleases[userId] = (pendingReleases[userId] or 0) + 1
	-- Un fallo de otro servicio en su último cambio no puede impedir el guardado.
	local ok, err = pcall(DataService.releasing.fire, session.player, session.data)
	if not ok then
		warn(`[DataService] error en releasing de {userId}: {err}`)
	end
	commit(session, true)
	local remaining = pendingReleases[userId] - 1
	pendingReleases[userId] = if remaining > 0 then remaining else nil
end

local function waitForPendingRelease(userId: number)
	local deadline = os.clock() + DataConfig.PendingReleaseTimeout
	while pendingReleases[userId] and os.clock() < deadline do
		task.wait(0.2)
	end
end

local function loadPlayer(player: Player)
	if shuttingDown then
		kick(player, Texts.Data.ShuttingDown)
		return
	end
	loading[player] = true
	waitForPendingRelease(player.UserId)
	local owner: SessionLock.Owner = { jobId = jobId, sessionId = HttpService:GenerateGUID(false) }
	local raw, result = PlayerStore.acquire(player.UserId, owner, function()
		return player.Parent ~= nil
	end)
	if result ~= "Acquired" then
		loading[player] = nil
		local message = KICK_MESSAGES[result]
		if message then
			kick(player, message)
		end
		return
	end

	local migrated, migrateError = nil, nil
	if raw then
		migrated, migrateError = Migrations.migrate(raw, Migrations.LIST, PlayerDataSchema.CURRENT_VERSION)
	end
	if raw and not migrated then
		-- Se suelta el lock sin tocar lo guardado: mejor no jugar que corromper datos.
		warn(`[DataService] migración fallida de {player.UserId}: {migrateError}`)
		PlayerStore.commit(player.UserId, owner, nil, true)
		loading[player] = nil
		kick(player, if migrateError == "FutureVersion" then Texts.Data.FutureVersion else Texts.Data.LoadFailed)
		return
	end

	local session: Session = {
		player = player,
		owner = owner,
		data = PlayerDataSchema.sanitize(migrated, DataConfig),
		lastAccounted = os.clock(),
		saving = false,
		lost = false,
	}
	loading[player] = nil
	if player.Parent == nil or shuttingDown then
		-- Se fue (o cierra el servidor) mientras cargaba: se guarda lo migrado y se suelta el lock.
		releaseSession(session)
		return
	end
	sessions[player] = session
	DataReplicator.attach(player, session.data)
	DataService.loaded.fire(player, session.data)
end

local function onPlayerRemoving(player: Player)
	local session = sessions[player]
	DataReplicator.detach(player)
	if session then
		sessions[player] = nil
		releaseSession(session)
	end
end

local function autosaveLoop()
	while not shuttingDown do
		task.wait(DataConfig.AutosaveInterval)
		for _, session in sessions do
			if not session.saving then
				task.spawn(function()
					session.saving = true
					commit(session, false)
					session.saving = false
				end)
			end
		end
	end
end

local function onClose()
	shuttingDown = true
	for player, session in sessions do
		sessions[player] = nil
		task.spawn(releaseSession, session)
	end
	local deadline = os.clock() + DataConfig.ShutdownTimeout
	while (next(pendingReleases) ~= nil or next(loading) ~= nil) and os.clock() < deadline do
		task.wait(0.1)
	end
end

-- ¿Se está cerrando el servidor? (las salidas de BindToClose no son decisión del jugador)
function DataService.isShuttingDown(): boolean
	return shuttingDown
end

-- Datos cargados del jugador, o nil si aún no están. Solo lectura: para cambiar algo usa update().
function DataService.get(player: Player): PlayerData?
	local session = sessions[player]
	return if session and not session.lost then session.data else nil
end

-- Espera a que carguen los datos (o a que el jugador se vaya / pase el tiempo). Puede hacer yield.
function DataService.waitFor(player: Player, timeout: number?): PlayerData?
	local deadline = os.clock() + (timeout or DataConfig.PendingReleaseTimeout)
	while player.Parent ~= nil and os.clock() < deadline do
		local data = DataService.get(player)
		if data then
			return data
		end
		task.wait(0.1)
	end
	return DataService.get(player)
end

-- Único camino para cambiar datos: aplica el cambio y lo replica al cliente. El mutador no debe hacer
-- yield. Devuelve false si los datos no están cargados (el cambio no se aplica).
function DataService.update(player: Player, mutator: (data: PlayerData) -> ()): boolean
	local session = sessions[player]
	if not session or session.lost then
		return false
	end
	mutator(session.data)
	DataReplicator.changed(player, session.data)
	return true
end

-- Guarda ya (sin soltar el lock). Para momentos críticos como compras caras. Puede hacer yield.
function DataService.saveNow(player: Player): boolean
	local session = sessions[player]
	if not session then
		return false
	end
	return commit(session, false)
end

function DataService.init()
	DataReplicator.init(DataService.get)
end

function DataService.start()
	-- Sin store nadie puede cargar: cada jugador será expulsado con LoadFailed en vez de jugar sin guardar.
	local kind = PlayerStore.open()
	print(`[DataService] store: {kind or "no disponible"}`)
	DataReplicator.start()
	game:BindToClose(onClose)
	Players.PlayerAdded:Connect(loadPlayer)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(loadPlayer, player)
	end
	task.spawn(autosaveLoop)
end

return DataService
