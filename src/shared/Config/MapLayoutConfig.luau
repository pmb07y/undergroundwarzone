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

-- Marca "ZONA SEGURA" en el suelo, junto al borde frontal de cada solar seguro (parcelas y trabajos).
-- Es una placa fina sin colisión con el texto encima; el borde de neón del solar ya marca el límite.
Config.SafeZoneMark = {
	size = v3(14, 0.1, 3),
	-- Distancia desde el borde frontal del solar hacia dentro (centro de la placa).
	inset = 2,
	color = rgb(80, 220, 120),
	material = "Neon",
	transparency = 0.6,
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

-- Locales de trabajo, en coordenadas locales de su solar (x = derecha, z = hacia el frente, que mira
-- a la Avenue_EW). Cada local tiene una JobZone (zona segura) que cubre todo el solar y un JobClockIn.
export type Box = { name: string, offset: Vec2, size: Vec3, color: RGB, material: string, bottom: number? }

Config.JobSiteStyle = {
	zoneHeight = 30,
	-- Grosor de suelos interiores (local, obra, parque, casas) y altura de las manchas sobre ellos.
	floorThickness = 0.2,
	-- Bloque de fichaje; su posición está en el clockIn de cada local.
	clockIn = { size = v3(3, 5, 3), color = rgb(80, 220, 120), material = "Neon" },
	wallHeight = 14,
	wallThickness = 1,
	wallColor = rgb(44, 40, 52),
	wallMaterial = "Brick",
	taskColor = rgb(255, 210, 60),
}

Config.FastFood = {
	-- Edificio: muros al fondo y a los lados; frente de cristal con hueco de entrada.
	building = { offset = v2(0, -15), size = v2(80, 60) },
	entranceWidth = 12,
	glassColor = rgb(120, 200, 255),
	glassTransparency = 0.6,
	floor = { color = rgb(200, 60, 60), material = "SmoothPlastic" },
	counter = {
		name = "Counter",
		offset = v2(0, -2),
		size = v3(40, 4, 3),
		color = rgb(240, 240, 240),
		material = "Marble",
	},
	kitchen = {
		name = "Kitchen",
		offset = v2(-10, -38),
		size = v3(40, 4, 8),
		color = rgb(150, 150, 160),
		material = "DiamondPlate",
	},
	friesStation = {
		name = "FriesStation",
		offset = v2(20, -30),
		size = v3(6, 4, 5),
		color = rgb(255, 200, 40),
		material = "Neon",
	},
	clockIn = v2(-30, 20),
}

Config.Construction = {
	fenceHeight = 7,
	fenceThickness = 0.6,
	fenceColor = rgb(255, 140, 0),
	fenceMaterial = "DiamondPlate",
	gateWidth = 16,
	ground = { color = rgb(110, 90, 60), material = "Ground" },
	pickups = { v2(-55, -35), v2(-55, 15) },
	dropoffs = { v2(55, -35), v2(55, 15) },
	pointSize = v3(6, 1, 6),
	pickupColor = rgb(60, 160, 255),
	dropoffColor = rgb(255, 120, 40),
	pointMaterial = "Neon",
	-- Pilas de material junto a los puntos de recogida (decoración).
	pile = { size = v3(4, 2, 4), layers = 3, color = rgb(160, 120, 80), material = "WoodPlanks", gap = 6 },
	-- Material que lleva el jugador (soldado al personaje).
	-- offset: posición respecto al HumanoidRootPart (delante del pecho, como si se llevara en brazos).
	carry = { size = v3(2, 1.2, 3), color = rgb(160, 120, 80), material = "WoodPlanks", offset = v3(0, 0.5, -1.5) },
	scaffold = { offset = v2(0, -40), size = v3(30, 20, 6), color = rgb(90, 90, 100), material = "Metal" },
	clockIn = v2(0, 42),
}

Config.Gardening = {
	ground = { color = rgb(40, 110, 50), material = "Grass" },
	-- Rejilla de parches de césped (la Part es el césped que se corta).
	patchGrid = { columns = 4, rows = 3, spacing = v2(18, 18), origin = v2(0, -8) },
	patchSize = v3(8, 0.8, 8),
	patchColor = rgb(60, 200, 70),
	cutColor = rgb(120, 140, 60),
	patchMaterial = "LeafyGrass",
	-- Altura del parche cortado (fracción de la altura normal).
	cutHeightRatio = 0.25,
	trees = { v2(-40, -40), v2(40, -40), v2(-40, 30), v2(40, 30) },
	trunk = { size = v3(2, 10, 2), color = rgb(90, 60, 40), material = "Wood" },
	canopy = { size = v3(10, 8, 10), color = rgb(30, 120, 40), material = "Grass" },
	benches = { v2(-20, 38), v2(20, 38) },
	bench = { size = v3(8, 1.5, 2.5), color = rgb(120, 80, 50), material = "WoodPlanks" },
	clockIn = v2(0, 42),
}

Config.HouseCleaning = {
	-- Casas en Map.Houses (House_1..N), en fila dentro del solar.
	houses = { v2(-50, -12), v2(0, -12), v2(50, -12) },
	houseSize = v2(36, 40),
	wallHeight = 12,
	doorWidth = 6,
	doorHeight = 9,
	floor = { color = rgb(180, 160, 130), material = "WoodPlanks" },
	wallColor = rgb(230, 220, 200),
	wallMaterial = "Plastic",
	-- Rejilla de manchas de suciedad dentro de cada casa (Spot_N).
	spotGrid = { columns = 4, rows = 2, spacing = v2(7, 12), origin = v2(0, -4) },
	spotSize = v3(4, 0.2, 4),
	spotColor = rgb(70, 55, 35),
	spotMaterial = "Slate",
	clockIn = v2(0, 45),
}

-- Tienda de la plaza (solar ShopLot, mira a la plaza): un mostrador por ShopId al fondo, con su
-- cartel detrás, y la LeanStation pública (zona de encuentro) en un lateral delantero.
Config.Shops = {
	counters = {
		{ shopId = "Clothes", offset = v2(-20, -3), color = rgb(255, 80, 160) },
		{ shopId = "Tech", offset = v2(0, -3), color = rgb(80, 200, 255) },
		{ shopId = "Drinks", offset = v2(20, -3), color = rgb(170, 60, 255) },
	},
	counterSize = v3(12, 4, 3),
	counterColor = rgb(30, 28, 36),
	counterMaterial = "Marble",
	-- Franja de neón sobre el mostrador, del color de la tienda.
	trimHeight = 0.3,
	trimMaterial = "Neon",
	-- El cartel de cada mostrador queda detrás, a esta distancia (studs) del mostrador.
	-- (Los mostradores van adelantados para que los carteles queden lejos de los carteles PvP del borde
	-- de la plaza.)
	signGap = 3,
	leanStation = { offset = v2(22, 5), size = v3(3, 3.2, 3), color = rgb(60, 20, 90), material = "Glass" },
}

Config.Contract = {
	PlotCount = 16,
	JobIds = { "FastFood", "Construction", "Gardening", "HouseCleaning" },
	ShopIds = { "Clothes", "Tech", "Drinks" },
	-- Separación mínima entre solares (studs).
	MinLotGap = 8,
	RequiredTags = {
		StreetSpawn = 1,
		ReservedLot = 21,
		StreetLight = 1,
		MixingDesk = 16,
		-- 16 de los estudios + 1 pública en la plaza.
		LeanStation = 17,
		ShopCounter = 3,
		JobZone = 4,
		JobClockIn = 4,
		FriesStation = 1,
		MaterialPickup = 2,
		MaterialDropoff = 2,
		GrassPatch = 8,
	} :: { [string]: number },
	-- Hijos obligatorios de piezas concretas ("Carpeta/Pieza"), por si se sustituyen a mano.
	PieceRequirements = {
		["Streets/Plaza"] = { "Monument" },
	} :: { [string]: { string } },
	-- Mínimos del contrato de los trabajos.
	MinHouses = 3,
	MinDirtSpots = 6,
	MinPickupDropoffDistance = 40,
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
