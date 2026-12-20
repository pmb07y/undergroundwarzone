--!strict
-- Ropa del jugador: parte de la HumanoidDescription de su avatar de Roblox y sobrescribe los huecos
-- con la ropa equipada (Shop/Wardrobe). Se aplica en el servidor con ApplyDescription, así que la ven
-- todos. Se reaplica al aparecer y al cambiar de ropa. Los errores (IDs inválidos) solo avisan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ShopConfig = require(Shared.Config.Shop)
local StudioConfig = require(Shared.Config.Studio)
local Wardrobe = require(Shared.Shop.Wardrobe)
local DataRemotes = require(Shared.Data.DataRemotes)
local DataService = require(script.Parent.DataService)

local AvatarService = {}

local baseDescriptions: { [Player]: HumanoidDescription } = {}
-- Solo la última petición de cada jugador se aplica (ApplyDescription hace yield).
local tokens: { [Player]: number } = {}

local function baseFor(player: Player): HumanoidDescription?
	local cached = baseDescriptions[player]
	if cached then
		return cached
	end
	local ok, description = pcall(function()
		return Players:GetHumanoidDescriptionFromUserIdAsync(math.max(1, player.UserId))
	end)
	if ok and description and player.Parent ~= nil then
		baseDescriptions[player] = description
		return description
	end
	return nil
end

-- Reaplica la ropa equipada al personaje actual. Hace yield: llamar con task.spawn.
function AvatarService.refresh(player: Player)
	local token = (tokens[player] or 0) + 1
	tokens[player] = token
	local data = DataService.get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not humanoid then
		return
	end
	local base = baseFor(player)
	local description = if base then base:Clone() else humanoid:GetAppliedDescription()
	local overrides = Wardrobe.overrides(data.equippedClothes, ShopConfig)
	description.HatAccessory = overrides.HatAccessory or description.HatAccessory
	description.FaceAccessory = overrides.FaceAccessory or description.FaceAccessory
	description.NeckAccessory = overrides.NeckAccessory or description.NeckAccessory
	description.Shirt = overrides.Shirt or description.Shirt
	description.Pants = overrides.Pants or description.Pants
	description.GraphicTShirt = overrides.GraphicTShirt or description.GraphicTShirt
	if tokens[player] ~= token or humanoid.Parent == nil then
		return
	end
	local ok, err = pcall(function()
		humanoid:ApplyDescriptionAsync(description)
	end)
	if not ok then
		warn(`[Avatar] no se pudo aplicar la ropa de {player.UserId}: {err}`)
	end
end

function AvatarService.init() end

function AvatarService.start()
	local function onCharacter(player: Player, character: Model)
		-- Espera al Humanoid y a que Roblox cargue la apariencia por defecto antes de reemplazarla.
		character:WaitForChild("Humanoid", StudioConfig.CharacterWaitSeconds)
		if not player:HasAppearanceLoaded() then
			player.CharacterAppearanceLoaded:Wait()
		end
		if player.Character == character then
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
		tokens[player] = nil
	end)
end

return AvatarService
