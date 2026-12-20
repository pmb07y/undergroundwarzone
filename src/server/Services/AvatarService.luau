--!strict
-- Ropa del jugador: parte de la HumanoidDescription de su avatar de Roblox (pedida y cacheada una vez)
-- y sobrescribe los huecos con la ropa equipada (Shop/Wardrobe). Se aplica en el servidor, así que la
-- ven todos, y se reaplica al aparecer, al cargar los datos y al cambiar de ropa. Las aplicaciones de
-- un jugador van en serie (ApplyDescriptionAsync hace yield): si llegan varias, solo se aplica la última.
-- Nota: el sombrero de la tienda sustituye a todos los sombreros del avatar (hueco HatAccessory).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ShopConfig = require(Shared.Config.Shop)
local StudioConfig = require(Shared.Config.Studio)
local DataRemotes = require(Shared.Data.DataRemotes)
local Wardrobe = require(Shared.Shop.Wardrobe)
local DataService = require(script.Parent.DataService)

local AvatarService = {}

-- false = se intentó y falló (no se repite la petición web).
local baseDescriptions: { [Player]: HumanoidDescription | false } = {}
local running: { [Player]: boolean } = {}
local pending: { [Player]: boolean } = {}

local function baseFor(player: Player): HumanoidDescription?
	local cached = baseDescriptions[player]
	if cached ~= nil then
		return if cached then cached else nil
	end
	local ok, description = pcall(function()
		return Players:GetHumanoidDescriptionFromUserIdAsync(math.max(1, player.UserId))
	end)
	if player.Parent == nil then
		return nil
	end
	baseDescriptions[player] = if ok and description then description else false
	return if ok then description else nil
end

local function applyOnce(player: Player)
	local data = DataService.get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not humanoid then
		return
	end
	local base = baseFor(player)
	local description = if base then base:Clone() else humanoid:GetAppliedDescription()
	local overrides = Wardrobe.overrides(data.equippedClothes, ShopConfig)
	-- Sin base fiable, los huecos que gestiona la tienda se vacían (si no, quitar una prenda no la quita).
	local function pick<T>(value: T?, original: T, empty: T): T
		if value ~= nil then
			return value
		end
		return if base then original else empty
	end
	description.HatAccessory = pick(overrides.HatAccessory, description.HatAccessory, "")
	description.FaceAccessory = pick(overrides.FaceAccessory, description.FaceAccessory, "")
	description.NeckAccessory = pick(overrides.NeckAccessory, description.NeckAccessory, "")
	description.Shirt = pick(overrides.Shirt, description.Shirt, 0)
	description.Pants = pick(overrides.Pants, description.Pants, 0)
	description.GraphicTShirt = pick(overrides.GraphicTShirt, description.GraphicTShirt, 0)
	if player.Parent == nil or humanoid.Parent == nil then
		return
	end
	local ok, err = pcall(function()
		humanoid:ApplyDescriptionAsync(description)
	end)
	if not ok then
		warn(`[Avatar] no se pudo aplicar la ropa de {player.UserId}: {err}`)
	end
end

-- Reaplica la ropa equipada al personaje actual. Hace yield: llamar con task.spawn.
function AvatarService.refresh(player: Player)
	if player.Parent == nil then
		return
	end
	if running[player] then
		pending[player] = true
		return
	end
	running[player] = true
	repeat
		pending[player] = nil
		applyOnce(player)
	until not pending[player] or player.Parent == nil
	running[player] = nil
	pending[player] = nil
end

-- Espera (con plazo) a que Roblox cargue la apariencia por defecto, para no pisarla después.
local function waitForAppearance(player: Player)
	local deadline = os.clock() + ShopConfig.AppearanceWaitSeconds
	while not player:HasAppearanceLoaded() and player.Parent ~= nil and os.clock() < deadline do
		task.wait()
	end
end

function AvatarService.init() end

function AvatarService.start()
	local function onCharacter(player: Player, character: Model)
		character:WaitForChild("Humanoid", StudioConfig.CharacterWaitSeconds)
		waitForAppearance(player)
		if player.Character == character and player.Parent ~= nil then
			AvatarService.refresh(player)
		end
	end
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(character: Model)
			onCharacter(player, character)
		end)
		if player.Character then
			task.spawn(onCharacter, player, player.Character)
		end
		-- Si el personaje apareció antes de cargar los datos, se reaplica al cargarlos.
		player:GetAttributeChangedSignal(DataRemotes.Attributes.DataLoaded):Connect(function()
			if player:GetAttribute(DataRemotes.Attributes.DataLoaded) == true then
				AvatarService.refresh(player)
			end
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		baseDescriptions[player] = nil
		running[player] = nil
		pending[player] = nil
	end)
end

return AvatarService
