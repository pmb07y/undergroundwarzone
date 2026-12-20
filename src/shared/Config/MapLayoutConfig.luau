--!strict
-- Toda la configuración del mapa. Es un módulo puro (sin APIs de Roblox) para poder validarlo con lune:
-- vectores como { x, y, z }, colores como { r, g, b } (0-255) y materiales/fuentes por nombre.
-- Ejes: Y hacia arriba, "N" = -Z, "S" = +Z, "E" = +X, "W" = -X.

export type Vec2 = { x: number, z: number }
export type Vec3 = { x: number, y: number, z: number }
export type RGB = { r: number, g: number, b: number }
export type Facing = "N" | "S" | "E" | "W"
export type LotType = "Plot" | "Job" | "Shop"

export type Road = { name: string, center: Vec2, size: Vec2 }
export type Crosswalk = { name: string, center: Vec2, roadAlongX: boolean }
export type Lot = {
	id: string,
	lotType: LotType,
	folder: string,
	center: Vec2,
	size: Vec2,
	facing: Facing,
	plotIndex: number?,
	jobId: string?,
	onPlaza: boolean?,
}
export type StreetSign = { name: string, center: Vec2, facing: Facing }
export type Spawn = { name: string, center: Vec2, size: Vec3 }

local function v2(x: number, z: number): Vec2
	return { x = x, z = z }
end

local function v3(x: number, y: number, z: number): Vec3
	return { x = x, y = y, z = z }
end

local function rgb(r: number, g: number, b: number): RGB
	return { r = r, g = g, b = b }
end

local Config = {}

Config.RootName = "Map"
Config.Folders = { "Streets", "Plots", "JobSites", "Houses", "Shops", "SafeZones", "Props" }
-- Presupuesto de Parts de todo el mapa; build() falla si se supera.
Config.PartBudget = 6000
-- Rutas ("Carpeta/Pieza") cuya generación se desactiva para usar un modelo hecho a mano.
Config.ManualOverrides = {} :: { [string]: boolean }

Config.Ground = { size = v2(840, 480), thickness = 4, color = rgb(26, 26, 30), material = "Concrete" }
Config.Boundary = { height = 40, thickness = 4, color = rgb(40, 34, 44), material = "Brick" }

-- Alturas (cara superior) de cada capa para evitar z-fighting entre suelos superpuestos.
Config.Heights = {
	groundTop = 0,
	roadTop = 0.2,
	roadThickness = 1,
	sidewalkTop = 1,
	sidewalkThickness = 1.2,
	lotTop = 0.3,
	lotThickness = 0.4,
	borderHeight = 0.3,
	stripeTop = 0.25,
	stripeThickness = 0.1,
}

Config.RoadStyle = {
	width = 28,
	sidewalkWidth = 8,
	color = rgb(34, 34, 38),
	material = "Asphalt",
	sidewalkColor = rgb(92, 90, 96),
	sidewalkMaterial = "Pavement",
}

-- Red de calles: un rectángulo exterior con una cruz central. Todo es calle (zona PvP).
Config.Roads = {
	{ name = "Avenue_EW", center = v2(0, 0), size = v2(748, 28) },
	{ name = "Avenue_NS", center = v2(0, 0), size = v2(28, 388) },
	{ name = "Street_North", center = v2(0, -180), size = v2(748, 28) },
	{ name = "Street_South", center = v2(0, 180), size = v2(748, 28) },
	{ name = "Street_West", center = v2(-360, 0), size = v2(28, 388) },
	{ name = "Street_East", center = v2(360, 0), size = v2(28, 388) },
} :: { Road }

Config.Plaza = {
	name = "Plaza",
	center = v2(0, 0),
	size = v2(112, 112),
	color = rgb(58, 52, 66),
	material = "Slate",
	monumentSize = v3(6, 24, 6),
	monumentColor = rgb(170, 60, 255),
	monumentMaterial = "Neon",
	monumentBaseSize = v3(14, 2, 14),
	monumentBaseColor = rgb(30, 28, 36),
	monumentBaseMaterial = "Marble",
}

Config.CrosswalkStyle = { depth = 8, stripeWidth = 2, stripeGap = 2, color = rgb(220, 220, 220) }
Config.Crosswalks = {
	{ name = "Crosswalk_NS_North", center = v2(0, -150), roadAlongX = false },
	{ name = "Crosswalk_NS_South", center = v2(0, 150), roadAlongX = false },
	{ name = "Crosswalk_NS_PlazaN", center = v2(0, -70), roadAlongX = false },
	{ name = "Crosswalk_NS_PlazaS", center = v2(0, 70), roadAlongX = false },
	{ name = "Crosswalk_EW_West", center = v2(-330, 0), roadAlongX = true },
	{ name = "Crosswalk_EW_East", center = v2(330, 0), roadAlongX = true },
	{ name = "Crosswalk_EW_PlazaW", center = v2(-70, 0), roadAlongX = true },
	{ name = "Crosswalk_EW_PlazaE", center = v2(70, 0), roadAlongX = true },
} :: { Crosswalk }

Config.StreetSpawns = {
	{ name = "StreetSpawn_1", center = v2(0, -30), size = v3(12, 1, 12) },
} :: { Spawn }
Config.SpawnStyle = { color = rgb(170, 60, 255), material = "Neon", transparency = 0.4, forceFieldDuration = 0 }

Config.StreetLightStyle = {
	spacing = 48,
	-- Distancia desde el borde exterior de la acera hacia la calzada.
	inset = 1.5,
	poleHeight = 14,
	poleWidth = 0.8,
	armLength = 4,
	armThickness = 0.5,
	lampSize = v3(2, 0.6, 1.4),
	poleColor = rgb(24, 24, 28),
	poleMaterial = "Metal",
	lampColor = rgb(255, 214, 150),
	lampMaterial = "Neon",
	lightColor = rgb(255, 196, 130),
	lightRange = 40,
	lightBrightness = 2,
}

Config.Lighting = {
	clockTime = 0.5,
	brightness = 1,
	exposureCompensation = 0,
	ambient = rgb(40, 36, 60),
	outdoorAmbient = rgb(70, 60, 100),
	atmosphere = {
		density = 0.35,
		offset = 0.1,
		color = rgb(120, 100, 160),
		decay = rgb(60, 40, 90),
		glare = 0,
		haze = 1.5,
	},
	bloom = { intensity = 0.8, size = 24, threshold = 1.2 },
	colorCorrection = { brightness = 0, contrast = 0.1, saturation = 0.1, tint = rgb(255, 240, 255) },
}

Config.LotStyle = {
	borderWidth = 1,
	Plot = { color = rgb(40, 36, 52), borderColor = rgb(170, 60, 255) },
	Job = { color = rgb(40, 48, 40), borderColor = rgb(80, 220, 120) },
	Shop = { color = rgb(52, 44, 36), borderColor = rgb(255, 170, 60) },
	material = "SmoothPlastic",
	borderMaterial = "Neon",
}

Config.SignStyle = {
	postHeight = 8,
	postWidth = 0.6,
	boardSize = v3(14, 4, 0.5),
	-- Separación del cartel respecto al borde del solar, hacia dentro.
	inset = 3,
	postColor = rgb(24, 24, 28),
	boardColor = rgb(16, 14, 22),
	textColor = rgb(255, 255, 255),
	subtitleColor = rgb(200, 180, 255),
	pvpTextColor = rgb(255, 80, 80),
	font = "GothamBold",
	material = "SmoothPlastic",
}

Config.StreetSigns = {
	{ name = "PvpSign_West", center = v2(-50, -20), facing = "W" },
	{ name = "PvpSign_East", center = v2(50, 20), facing = "E" },
	{ name = "PvpSign_North", center = v2(20, -50), facing = "N" },
	{ name = "PvpSign_South", center = v2(-20, 50), facing = "S" },
} :: { StreetSign }

-- Solares de parcelas: dos filas por lado de la Avenue_NS, entre la Street_North y la Avenue_EW.
Config.PlotGrid = {
	size = v2(48, 48),
	columnsX = { -298, -230, -162, -94, 94, 162, 230, 298 },
	rows = {
		{ z = -126, facing = "N" :: Facing },
		{ z = -58, facing = "S" :: Facing },
	},
}

Config.JobLots = {
	{ jobId = "FastFood", center = v2(-110, 90), size = v2(100, 100) },
	{ jobId = "Construction", center = v2(-250, 90), size = v2(150, 110) },
	{ jobId = "Gardening", center = v2(110, 90), size = v2(100, 100) },
	{ jobId = "HouseCleaning", center = v2(250, 90), size = v2(150, 110) },
}

Config.ShopLot = { id = "Shop", center = v2(0, 36), size = v2(60, 24) }

-- Estudio dentro de cada parcela. Coordenadas locales de la parcela: x = derecha, z = hacia el frente
-- (el lado que mira a la calle, `facing` del solar); origen en el centro del solar.
Config.PlotStudio = {
	-- Volumen seguro: cubre todo el solar y esta altura por encima del suelo.
	boundsHeight = 40,
	-- Patio delantero sin muro (ahí está el cartel); el muro frontal queda a size/2 − frontYard.
	frontYard = 8,
	wallHeight = 12,
	wallThickness = 1,
	doorWidth = 8,
	doorHeight = 9,
	wallColor = rgb(32, 28, 40),
	wallMaterial = "Brick",
	trimColor = rgb(170, 60, 255),
	trimMaterial = "Neon",
	trimHeight = 0.4,
	spawn = {
		offset = v2(0, 10),
		size = v3(6, 0.4, 6),
		color = rgb(120, 60, 200),
		material = "Neon",
		transparency = 0.5,
	},
	mixingDesk = {
		offset = v2(0, -10),
		size = v3(10, 3.5, 4),
		color = rgb(24, 22, 28),
		material = "Metal",
		screenSize = v3(8, 3, 0.4),
		screenColor = rgb(80, 200, 255),
		screenMaterial = "Neon",
	},
	gpuRack = {
		-- Centro del rack y separación entre slots (a lo largo de x).
		offset = v2(0, -20.5),
		slots = 8,
		spacing = 4,
		slotSize = v3(3, 0.6, 3.4),
		slotColor = rgb(40, 40, 48),
		slotMaterial = "DiamondPlate",
		baseHeight = 1.2,
		-- Fondo extra de la base respecto a los slots.
		baseDepthMargin = 0.6,
		baseColor = rgb(20, 20, 24),
		baseMaterial = "Metal",
	},
	sofa = {
		offset = v2(16, 2),
		seats = 2,
		seatSpacing = 4,
		seatSize = v3(3, 1.2, 3),
		backSize = v3(1, 2.5, 8),
		color = rgb(90, 30, 120),
		material = "Fabric",
	},
	leanStation = {
		offset = v2(16, -7),
		size = v3(3, 3.2, 3),
		color = rgb(60, 20, 90),
		material = "Glass",
	},
	doorFrameColor = rgb(255, 80, 200),
	-- El marco de la puerta sobresale un poco del muro para que se vea por los dos lados.
	doorFrameOverhang = 0.2,
	boundsMaterial = "SmoothPlastic",
}

-- Modelos de GPU generados por código (ServerStorage.Assets.Gpus.<id>). Colores en Config/Gpus.
Config.GpuModel = {
	caseSize = v3(2.4, 1.6, 3),
	stripSize = v3(2.5, 0.2, 0.2),
	fanSize = v3(0.2, 1, 1),
	fans = 2,
	-- Altura de la franja de neón respecto a la carcasa (0–1).
	stripHeightRatio = 0.8,
	caseMaterial = "Metal",
	glowMaterial = "Neon",
	assetsFolder = "Assets",
	gpusFolder = "Gpus",
}

Config.Contract = {
	PlotCount = 16,
	JobIds = { "FastFood", "Construction", "Gardening", "HouseCleaning" },
	-- Separación mínima entre solares (studs).
	MinLotGap = 8,
	RequiredTags = {
		StreetSpawn = 1,
		ReservedLot = 21,
		StreetLight = 1,
		MixingDesk = 16,
		LeanStation = 16,
	} :: { [string]: number },
	-- Hijos obligatorios de piezas concretas ("Carpeta/Pieza"), por si se sustituyen a mano.
	PieceRequirements = {
		["Streets/Plaza"] = { "Monument" },
	} :: { [string]: { string } },
	-- Hijos obligatorios de cada Plot_N (generado o hecho a mano).
	PlotChildren = { "Bounds", "Spawn", "MixingDesk", "GpuSlots", "LeanStation", "Sofa", "Door" },
}

-- Lista plana de solares, derivada de forma determinista de la config anterior.
local function buildLots(): { Lot }
	local lots: { Lot } = {}
	local plotIndex = 0
	for _, row in Config.PlotGrid.rows do
		for _, x in Config.PlotGrid.columnsX do
			plotIndex += 1
			table.insert(lots, {
				id = `Plot_{plotIndex}`,
				lotType = "Plot" :: LotType,
				folder = "Plots",
				center = v2(x, row.z),
				size = Config.PlotGrid.size,
				facing = row.facing,
				plotIndex = plotIndex,
			})
		end
	end
	for _, job in Config.JobLots do
		table.insert(lots, {
			id = job.jobId,
			lotType = "Job" :: LotType,
			folder = "JobSites",
			center = job.center,
			size = job.size,
			facing = "N" :: Facing,
			jobId = job.jobId,
		})
	end
	table.insert(lots, {
		id = Config.ShopLot.id,
		lotType = "Shop" :: LotType,
		folder = "Shops",
		center = Config.ShopLot.center,
		size = Config.ShopLot.size,
		facing = "N" :: Facing,
		onPlaza = true,
	})
	return lots
end

Config.Lots = buildLots()

return Config
