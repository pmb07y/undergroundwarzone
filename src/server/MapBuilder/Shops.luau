--!strict
-- Tienda de la plaza sobre el solar ShopLot: Map.Shops.Shop (Model) con un mostrador por ShopId
-- (Part con tag ShopCounter y atributo ShopId), franja de neón, cartel y la LeanStation pública
-- (tag LeanStation, atributo Public = true). La plaza es calle: aquí no hay zona segura.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.MapLayoutConfig)
local Texts = require(Shared.Config.Texts)
local LotParts = require(script.Parent.LotParts)
local Parts = require(script.Parent.Parts)
local PlotLayout = require(script.Parent.PlotLayout)
local ShopLayout = require(script.Parent.ShopLayout)
local Signage = require(script.Parent.Signage)

local Shops = {}

local FLOOR = Config.Heights.lotTop

local function shopLot(): Config.Lot?
	for _, lot in Config.Lots do
		if lot.lotType == "Shop" then
			return lot
		end
	end
	return nil
end

function Shops.build(folders: { [string]: Instance })
	local lot = shopLot()
	local folder = folders.Shops
	if not lot or not Parts.claim(folder, "Shop", "Shops/Shop") then
		return
	end
	local style = Config.Shops
	local model = Parts.model(folder, "Shop", { "Shop" })
	local size = Parts.vec3(style.counterSize)
	for _, entry in style.counters do
		local counter = LotParts.box(
			model,
			lot,
			`Counter_{entry.shopId}`,
			entry.offset,
			size,
			FLOOR,
			style.counterColor,
			style.counterMaterial
		)
		CollectionService:AddTag(counter, "ShopCounter")
		counter:SetAttribute("ShopId", entry.shopId)
		LotParts.box(
			model,
			lot,
			`Trim_{entry.shopId}`,
			entry.offset,
			Vector3.new(size.X, style.trimHeight, size.Z),
			FLOOR + size.Y,
			entry.color,
			style.trimMaterial,
			{ decoration = true }
		)
		local signOffset = ShopLayout.signOffset(Config, entry.offset)
		local world = PlotLayout.toWorld(lot.center, lot.facing, signOffset)
		Signage.sign(
			model,
			`Sign_{entry.shopId}`,
			Vector3.new(world.x, FLOOR, world.z),
			Parts.facing(lot.facing),
			Texts.Shop.Names[entry.shopId] or entry.shopId,
			nil,
			Parts.color(entry.color)
		)
	end
	local lean = style.leanStation
	local station =
		LotParts.box(model, lot, "LeanStation", lean.offset, Parts.vec3(lean.size), FLOOR, lean.color, lean.material)
	CollectionService:AddTag(station, "LeanStation")
	station:SetAttribute("Public", true)
end

return Shops
