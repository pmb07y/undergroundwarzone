--!strict
-- Reseteo por muerte, exactamente la tabla 2.2 del diseño: al morir, el servidor mira dónde estaba el
-- personaje (zona segura o calle) y el rango. Solo en la calle y con rango ≥ Ranks.ResetFromRank se
-- hace el reseteo total (fullReset). Atribuye el asesino por el último golpe PvP reciente, apunta
-- muertes, kills y resets en stats y en el log. Protecciones: anti-abuso por atacante, aviso al salir
-- a la calle con rango alto y combat log (salir del juego en la calle tras recibir daño = muerte).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatConfig = require(Shared.Config.Combat)
local DataConfig = require(Shared.Config.Data)
local RanksConfig = require(Shared.Config.Ranks)
local StudioConfig = require(Shared.Config.Studio)
local Texts = require(Shared.Config.Texts)
local ResetRules = require(Shared.Combat.ResetRules)
local PlayerDataSchema = require(Shared.Data.PlayerDataSchema)
local Signal = require(Shared.Util.Signal)
local AvatarService = require(script.Parent.AvatarService)
local BuffService = require(script.Parent.BuffService)
local CombatService = require(script.Parent.CombatService)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local NotifyService = require(script.Parent.NotifyService)
local PassiveIncomeService = require(script.Parent.PassiveIncomeService)
local PlotService = require(script.Parent.PlotService)
local ZoneService = require(script.Parent.ZoneService)

local ResetService = {}

-- (player, reason) tras un reseteo total.
ResetService.didReset = Signal.new() :: Signal.Signal<Player, string>

-- victimUserId → killerUserId → os.clock() del último reseteo que le causó (anti-abuso).
local resetsBy: { [number]: { [number]: number } } = {}

local function log(message: string)
	print(`[Reset] {message}`)
end

type Mutate = (fn: (data: PlayerDataSchema.PlayerData) -> ()) -> boolean

-- Efectos del reseteo fuera de los datos: buffs, bonus, parcela limpia y ropa.
local function afterWipe(player: Player, reason: string, leaving: boolean)
	BuffService.clear(player)
	PassiveIncomeService.clearBonus(player)
	-- Si se está yendo (combat log), la parcela la libera PlotService: reasignarla ahora se la daría
	-- a alguien que ya no está.
	if not leaving and player.Parent ~= nil then
		-- Después de borrar los datos: la parcela nueva se dibuja sin GPUs. Con el personaje muerto, el
		-- teletransporte y la ropa los aplica el respawn (CharacterAdded).
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local alive = humanoid ~= nil and humanoid.Health > 0
		PlotService.resetPlot(player, alive)
		if alive then
			task.spawn(AvatarService.refresh, player)
		end
	end
	ResetService.didReset.fire(player, reason)
end

-- Reseteo total (dinero, fama y rango iniciales; sin ropa, GPUs ni mejoras) y parcela limpia.
function ResetService.fullReset(player: Player, reason: string): boolean
	local defaults = PlayerDataSchema.defaults(DataConfig)
	local before, after = 0, 0
	if
		not DataService.update(player, function(data)
			before = data.money
			ResetRules.wipe(data, defaults)
			after = data.money
		end)
	then
		return false
	end
	EconomyService.recordExternal(player, after - before, after, `Reset:{reason}`)
	afterWipe(player, reason, false)
	return true
end

-- Quita del registro anti-abuso lo que ya caducó (no crece sin límite).
local function pruneResets(now: number)
	for victimId, byKiller in resetsBy do
		for killerId, at in byKiller do
			if now - at >= CombatConfig.SameAttackerResetCooldown then
				byKiller[killerId] = nil
			end
		end
		if next(byKiller) == nil then
			resetsBy[victimId] = nil
		end
	end
end

-- Decide y aplica el resultado de una muerte (o de un combat log). `mutate` cambia los datos del
-- jugador: DataService.update en vida, o directamente los datos que se van a guardar al salir.
local function resolveDeath(
	player: Player,
	data: PlayerDataSchema.PlayerData,
	inSafeZone: boolean,
	source: string,
	mutate: Mutate
): ResetRules.Outcome
	local now = os.clock()
	pruneResets(now)
	-- La muerte se resuelve una sola vez: un combat log en la pantalla de muerte no la repite.
	local lastHit = CombatService.lastHit(player)
	CombatService.clearHit(player)
	-- El combat log atribuye con su propia ventana (más larga): quien huye no esquiva el anti-abuso.
	local window = if source == "CombatLog" then CombatConfig.CombatLogSeconds else CombatConfig.AttributionSeconds
	local killerId = ResetRules.killer(lastHit, now, window)
	local killer = if killerId then Players:GetPlayerByUserId(killerId) else nil
	local byKiller = resetsBy[player.UserId]
	local lastByKiller = if killerId and byKiller then byKiller[killerId] else nil
	local rank = data.rank
	local outcome, why = ResetRules.decide(inSafeZone, rank, RanksConfig.ResetFromRank, lastByKiller, now, CombatConfig)
	local defaults = PlayerDataSchema.defaults(DataConfig)
	local moneyBefore, moneyAfter = data.money, data.money
	local applied = mutate(function(mutable)
		mutable.stats.deaths += 1
		if outcome == "FullReset" then
			moneyBefore = mutable.money
			ResetRules.wipe(mutable, defaults)
			moneyAfter = mutable.money
		end
	end)
	if applied then
		EconomyService.recordExternal(player, moneyAfter - moneyBefore, moneyAfter, `Reset:{source}`)
	end
	if killer and killer ~= player then
		DataService.update(killer, function(mutable)
			mutable.stats.kills += 1
		end)
	end
	log(`{source} user={player.UserId} rank={rank} safe={inSafeZone} killer={killerId or "-"} -> {outcome} ({why})`)
	if outcome == "FullReset" and applied then
		if killerId then
			resetsBy[player.UserId] = byKiller or {}
			resetsBy[player.UserId][killerId] = now
		end
		afterWipe(player, `{source}:{why}`, source == "CombatLog")
		NotifyService.send(player, "Danger", string.format(Texts.Reset.FullReset, rank))
	elseif why == "AbuseCooldown" then
		NotifyService.send(player, "Info", Texts.Reset.AbuseProtected)
	end
	return outcome
end

local function onDied(player: Player, character: Model)
	-- Posición en el momento de la muerte (el atributo se actualiza cada medio segundo).
	local root = character:FindFirstChild("HumanoidRootPart")
	local inSafeZone = if root and root:IsA("BasePart")
		then ZoneService.isSafePosition(root.Position)
		else ZoneService.isSafe(player)
	local data = DataService.get(player)
	if data then
		resolveDeath(player, data, inSafeZone, "Death", function(fn)
			return DataService.update(player, fn)
		end)
	end
end

-- Aviso al salir a la calle con rango que se pierde al morir. Solo al pasar de zona segura a calle
-- (no al entrar al juego en el spawn de calle) y como mucho uno cada StreetWarningCooldown.
local lastWarning: { [Player]: number } = {}
local seenSafe: { [Player]: boolean } = {}

local function onZoneChanged(player: Player, safe: boolean)
	if safe then
		seenSafe[player] = true
		return
	end
	local data = DataService.get(player)
	local now = os.clock()
	if
		seenSafe[player]
		and data
		and data.rank >= RanksConfig.ResetFromRank
		and now - (lastWarning[player] or -math.huge) >= CombatConfig.StreetWarningCooldown
	then
		lastWarning[player] = now
		NotifyService.send(player, "Danger", string.format(Texts.Reset.StreetWarning, data.rank))
	end
end

function ResetService.init() end

function ResetService.start()
	local function onPlayer(player: Player)
		local function watch(character: Model)
			local humanoid = character:WaitForChild("Humanoid", StudioConfig.CharacterWaitSeconds)
			if humanoid and humanoid:IsA("Humanoid") then
				humanoid.Died:Once(function()
					onDied(player, character)
				end)
			end
		end
		player.CharacterAdded:Connect(watch)
		if player.Character then
			task.spawn(watch, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	ZoneService.safeZoneChanged.connect(onZoneChanged)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastWarning[player] = nil
		seenSafe[player] = nil
	end)
	-- Combat log: se decide antes de guardar los datos de quien se va.
	-- La sesión ya no está en DataService.get: se cambian directamente los datos que se van a guardar.
	DataService.releasing.connect(function(player: Player, data: PlayerDataSchema.PlayerData)
		-- Cerrar el servidor no es huir de un combate.
		if DataService.isShuttingDown() then
			return
		end
		-- Posición en vivo si el personaje sigue ahí (el atributo va con medio segundo de retraso).
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local inSafeZone = if root and root:IsA("BasePart")
			then ZoneService.isSafePosition(root.Position)
			else ZoneService.isSafe(player)
		local lastHit = CombatService.lastHit(player)
		if ResetRules.combatLogged(inSafeZone, lastHit, os.clock(), CombatConfig.CombatLogSeconds) then
			resolveDeath(player, data, false, "CombatLog", function(fn)
				fn(data)
				return true
			end)
		end
	end)
end

return ResetService
