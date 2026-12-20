--!strict
-- Señalización con SurfaceGui: nombre de cada solar/local, número de parcela (PlotService pondrá
-- el dueño en el subtítulo) y carteles "CALLE · PvP" en los accesos a la plaza.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.MapLayoutConfig)
local Texts = require(Shared.Config.Texts)
local Parts = require(script.Parent.Parts)

local Signage = {}

local Style = Config.SignStyle

local function addLabel(parent: Instance, name: string, text: string, color: Color3, top: number, height: number)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0, top)
	label.Size = UDim2.fromScale(1, height)
	label.Font = Parts.font(Style.font)
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.Parent = parent
end

-- Cartel con poste. base = punto del suelo; facing = hacia dónde mira la cara con el texto.
function Signage.sign(
	parent: Instance,
	name: string,
	base: Vector3,
	facing: Vector3,
	title: string,
	subtitle: string?,
	titleColor: Color3?
): Model
	local model = Parts.model(parent, name, { "Sign" })
	local boardSize = Parts.vec3(Style.boardSize)
	Parts.part(model, {
		name = "Post",
		size = Vector3.new(Style.postWidth, Style.postHeight, Style.postWidth),
		cframe = CFrame.new(base + Vector3.yAxis * (Style.postHeight / 2)),
		color = Parts.color(Style.postColor),
		material = Parts.material(Style.material),
		decoration = true,
	})
	local boardCenter = base + Vector3.yAxis * (Style.postHeight + boardSize.Y / 2)
	local board = Parts.part(model, {
		name = "Board",
		size = boardSize,
		cframe = CFrame.lookAt(boardCenter, boardCenter + facing),
		color = Parts.color(Style.boardColor),
		material = Parts.material(Style.material),
		decoration = true,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Display"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	-- Sin influencia de la luz: de noche el cartel se lee igual.
	gui.LightInfluence = 0
	gui.Parent = board
	local textColor = titleColor or Parts.color(Style.textColor)
	if subtitle then
		addLabel(gui, "Title", title, textColor, 0, 0.6)
		addLabel(gui, "Subtitle", subtitle, Parts.color(Style.subtitleColor), 0.6, 0.4)
	else
		addLabel(gui, "Title", title, textColor, 0, 1)
	end
	return model
end

local function lotTitle(lot: Config.Lot): string
	if lot.lotType == "Plot" then
		return string.format(Texts.Map.PlotLot, lot.plotIndex or 0)
	elseif lot.lotType == "Job" then
		return Texts.Map.JobLots[lot.jobId or ""] or lot.id
	end
	return Texts.Map.ShopLot
end

-- Subtítulo del cartel de cada solar según lo que ya funciona.
local function lotSubtitle(lot: Config.Lot): string
	if lot.lotType == "Job" then
		return Texts.Map.JobOpen
	elseif lot.lotType == "Shop" then
		return Texts.Map.ShopOpen
	end
	return Texts.Map.ComingSoon
end

local function buildLotSigns(folders: { [string]: Instance })
	for _, lot in Config.Lots do
		local name = `Sign_{lot.id}`
		local folder = folders[lot.folder]
		if Parts.claim(folder, name, `{lot.folder}/{name}`) then
			local facing = Parts.facing(lot.facing)
			local halfDepth = if facing.X ~= 0 then lot.size.x / 2 else lot.size.z / 2
			local base = Parts.at(lot.center, Config.Heights.lotTop) + facing * (halfDepth - Style.inset)
			local sign = Signage.sign(folder, name, base, facing, lotTitle(lot), lotSubtitle(lot))
			sign:SetAttribute("LotId", lot.id)
		end
	end
end

local function buildStreetSigns(streets: Instance)
	local color = Parts.color(Style.pvpTextColor)
	for _, sign in Config.StreetSigns do
		if Parts.claim(streets, sign.name, `Streets/{sign.name}`) then
			local base = Parts.at(sign.center, Config.Heights.sidewalkTop)
			Signage.sign(streets, sign.name, base, Parts.facing(sign.facing), Texts.Map.StreetPvp, nil, color)
		end
	end
end

function Signage.build(folders: { [string]: Instance })
	buildLotSigns(folders)
	buildStreetSigns(folders.Streets)
end

return Signage
