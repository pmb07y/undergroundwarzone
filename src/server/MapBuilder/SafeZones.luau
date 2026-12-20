--!strict
-- Zonas seguras (sección 2.1): las Bounds de cada parcela y las JobZone de los trabajos ya las crean
-- Plots y JobSites cubriendo todo su solar. Aquí se añade la marca visual "ZONA SEGURA" en el suelo, a
-- la entrada de cada solar seguro (el borde de neón del solar marca el límite). Los carteles
-- "CALLE · PvP" los pone Signage. Las Parts con tag SafeZone (modelos manuales) van en Map.SafeZones.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.MapLayoutConfig)
local Texts = require(Shared.Config.Texts)
local ZonesConfig = require(Shared.Config.Zones)
local LotParts = require(script.Parent.LotParts)
local Parts = require(script.Parent.Parts)
local PlotLayout = require(script.Parent.PlotLayout)

local SafeZones = {}

local Mark = Config.SafeZoneMark

-- ¿Es seguro el solar? Parcelas y trabajos sí; los locales de la plaza (tienda) son calle.
function SafeZones.isSafeLot(lot: Config.Lot): boolean
	return lot.lotType == "Plot" or lot.lotType == "Job"
end

local function mark(parent: Instance, lot: Config.Lot)
	local size = Parts.vec3(Mark.size)
	-- Frente del solar = +z local.
	local offset = { x = 0, z = lot.size.z / 2 - Mark.inset }
	local part = LotParts.box(
		parent,
		lot,
		`SafeMark_{lot.id}`,
		offset,
		size,
		Config.Heights.lotTop + Config.Heights.borderHeight,
		Mark.color,
		Mark.material,
		{ canCollide = false, decoration = true, transparency = Mark.transparency }
	)
	part.CanQuery = false
	part.CanTouch = false
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Parts.font(Config.SignStyle.font)
	label.TextScaled = true
	label.TextColor3 = Parts.color(Config.SignStyle.textColor)
	label.Text = Texts.Map.SafeZone
	label.Parent = gui
end

function SafeZones.build(folders: { [string]: Instance })
	local folder = folders.SafeZones
	for _, lot in Config.Lots do
		if SafeZones.isSafeLot(lot) then
			mark(folder, lot)
		end
	end
end

-- (Misma comprobación que CharacterUtil.insidePart; MapBuilder no depende de Util del servidor.)
local function inside(volume: BasePart, point: Vector3): boolean
	local localPoint = volume.CFrame:PointToObjectSpace(point)
	local half = volume.Size / 2
	return math.abs(localPoint.X) <= half.X and math.abs(localPoint.Y) <= half.Y and math.abs(localPoint.Z) <= half.Z
end

-- Contrato: los volúmenes seguros se pueden consultar (CanQuery, si no ZoneService no los ve) y cubren
-- todo su solar: el centro y las cuatro esquinas (un poco hacia dentro), a la altura de un personaje.
function SafeZones.validate(root: Instance, errors: { string })
	local volumes: { BasePart } = {}
	for _, tag in ZonesConfig.SafeTags do
		for _, part in CollectionService:GetTagged(tag) do
			if part:IsA("BasePart") and part:IsDescendantOf(root) then
				table.insert(volumes, part)
				if not part.CanQuery then
					table.insert(errors, `{part:GetFullName()} ({tag}) tiene CanQuery = false`)
				end
			end
		end
	end
	local y = Config.Heights.lotTop + ZonesConfig.ContractProbeHeight
	local edge = ZonesConfig.ContractEdgeInset
	for _, lot in Config.Lots do
		if not SafeZones.isSafeLot(lot) then
			continue
		end
		local hx, hz = lot.size.x / 2 - edge, lot.size.z / 2 - edge
		for _, offset in
			{ { x = 0, z = 0 }, { x = hx, z = hz }, { x = -hx, z = hz }, { x = hx, z = -hz }, { x = -hx, z = -hz } }
		do
			local world = PlotLayout.toWorld(lot.center, lot.facing, offset)
			local point = Vector3.new(world.x, y, world.z)
			local covered = false
			for _, volume in volumes do
				covered = covered or inside(volume, point)
			end
			if not covered then
				table.insert(
					errors,
					`el solar {lot.id} no está cubierto por una zona segura en ({world.x}, {world.z})`
				)
				break
			end
		end
	end
end

-- Parts que añade (para el presupuesto estimado).
function SafeZones.partsEstimate(input: typeof(Config)): number
	local count = 0
	for _, lot in input.Lots do
		if SafeZones.isSafeLot(lot) then
			count += 1
		end
	end
	return count
end

return SafeZones
