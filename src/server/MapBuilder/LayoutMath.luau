--!strict
-- Geometría pura del layout (sin APIs de Roblox): la usan los constructores y los tests de lune.
-- Trabaja en el plano XZ; las alturas las pone cada constructor.

-- Solo se usa en anotaciones de tipo (se borran al compilar): por eso lune puede cargar este módulo
-- sin Roblox y pasarle MapLayoutConfig directamente.
export type LayoutInput = typeof(require(game.ReplicatedStorage.Shared.Config.MapLayoutConfig))

type Vec2 = { x: number, z: number }
type Road = { name: string, center: Vec2, size: Vec2 }
type Crosswalk = { name: string, center: Vec2, roadAlongX: boolean }

export type Rect = { minX: number, maxX: number, minZ: number, maxZ: number }
export type Placement = { name: string, center: Vec2, size: Vec2 }
export type LightPlacement = { name: string, position: Vec2, toward: Vec2 }

-- Parts por elemento, para estimar el presupuesto antes de construir.
local PARTS_PER = {
	ground = 1,
	boundary = 4,
	plaza = 3,
	streetLight = 3,
	lot = 5,
	sign = 2,
	spawn = 1,
}

local LayoutMath = {}

function LayoutMath.rect(center: Vec2, size: Vec2): Rect
	return {
		minX = center.x - size.x / 2,
		maxX = center.x + size.x / 2,
		minZ = center.z - size.z / 2,
		maxZ = center.z + size.z / 2,
	}
end

function LayoutMath.expand(rect: Rect, amount: number): Rect
	return {
		minX = rect.minX - amount,
		maxX = rect.maxX + amount,
		minZ = rect.minZ - amount,
		maxZ = rect.maxZ + amount,
	}
end

-- Solape estricto: tocarse en el borde no cuenta.
function LayoutMath.overlaps(a: Rect, b: Rect): boolean
	return a.minX < b.maxX and b.minX < a.maxX and a.minZ < b.maxZ and b.minZ < a.maxZ
end

function LayoutMath.contains(rect: Rect, point: Vec2): boolean
	return point.x >= rect.minX and point.x <= rect.maxX and point.z >= rect.minZ and point.z <= rect.maxZ
end

function LayoutMath.containsRect(outer: Rect, inner: Rect): boolean
	return inner.minX >= outer.minX
		and inner.maxX <= outer.maxX
		and inner.minZ >= outer.minZ
		and inner.maxZ <= outer.maxZ
end

function LayoutMath.isAlongX(road: Road): boolean
	return road.size.x >= road.size.z
end

-- Dos aceras por calle, pegadas a cada lado de la calzada.
function LayoutMath.sidewalks(road: Road, sidewalkWidth: number): { Placement }
	local result: { Placement } = {}
	local alongX = LayoutMath.isAlongX(road)
	local halfWidth = (if alongX then road.size.z else road.size.x) / 2
	local offset = halfWidth + sidewalkWidth / 2
	for index, side in { -1, 1 } do
		local center = if alongX
			then { x = road.center.x, z = road.center.z + side * offset }
			else { x = road.center.x + side * offset, z = road.center.z }
		local size = if alongX then { x = road.size.x, z = sidewalkWidth } else { x = sidewalkWidth, z = road.size.z }
		table.insert(result, { name = `Sidewalk_{road.name}_{index}`, center = center, size = size })
	end
	return result
end

-- Franjas de un paso de cebra: paralelas al tráfico y repartidas a lo ancho de la calzada.
function LayoutMath.crosswalkStripes(input: LayoutInput, crosswalk: Crosswalk): { Placement }
	local roadWidth = input.RoadStyle.width
	local style = input.CrosswalkStyle
	local step = style.stripeWidth + style.stripeGap
	local count = math.floor((roadWidth + style.stripeGap) / step)
	local span = count * style.stripeWidth + (count - 1) * style.stripeGap
	local first = -span / 2 + style.stripeWidth / 2
	local result: { Placement } = {}
	for index = 1, count do
		local offset = first + (index - 1) * step
		local center = if crosswalk.roadAlongX
			then { x = crosswalk.center.x, z = crosswalk.center.z + offset }
			else { x = crosswalk.center.x + offset, z = crosswalk.center.z }
		local size = if crosswalk.roadAlongX
			then { x = style.depth, z = style.stripeWidth }
			else { x = style.stripeWidth, z = style.depth }
		table.insert(result, { name = `Stripe_{index}`, center = center, size = size })
	end
	return result
end

-- Farolas a lo largo de cada calle, alternando acera. Se omiten en cruces y en la plaza.
function LayoutMath.streetLightPositions(input: LayoutInput): { LightPlacement }
	local style = input.StreetLightStyle
	local sidewalkWidth = input.RoadStyle.sidewalkWidth
	local plazaRect = LayoutMath.rect(input.Plaza.center, input.Plaza.size)
	local result: { LightPlacement } = {}
	for _, road in input.Roads do
		local alongX = LayoutMath.isAlongX(road)
		local length = if alongX then road.size.x else road.size.z
		local halfWidth = (if alongX then road.size.z else road.size.x) / 2
		local offset = halfWidth + sidewalkWidth - style.inset
		local count = math.floor(length / style.spacing)
		for index = 1, count do
			local along = -length / 2 + (index - 0.5) * style.spacing
			local side = if index % 2 == 0 then 1 else -1
			local position = if alongX
				then { x = road.center.x + along, z = road.center.z + side * offset }
				else { x = road.center.x + side * offset, z = road.center.z + along }
			local blocked = LayoutMath.contains(plazaRect, position)
			for _, other in input.Roads do
				if other ~= road then
					local otherRect = LayoutMath.expand(LayoutMath.rect(other.center, other.size), sidewalkWidth)
					if LayoutMath.contains(otherRect, position) then
						blocked = true
					end
				end
			end
			if not blocked then
				local toward = if alongX then { x = 0, z = -side } else { x = -side, z = 0 }
				table.insert(result, { name = `StreetLight_{road.name}_{index}`, position = position, toward = toward })
			end
		end
	end
	return result
end

function LayoutMath.estimateParts(input: LayoutInput): number
	local total = PARTS_PER.ground + PARTS_PER.boundary + PARTS_PER.plaza
	total += #input.Roads * 3
	for _, crosswalk in input.Crosswalks do
		total += #LayoutMath.crosswalkStripes(input, crosswalk)
	end
	total += #input.StreetSpawns * PARTS_PER.spawn
	total += #LayoutMath.streetLightPositions(input) * PARTS_PER.streetLight
	total += #input.Lots * (PARTS_PER.lot + PARTS_PER.sign)
	total += #input.StreetSigns * PARTS_PER.sign
	return total
end

local function checkCounts(input: LayoutInput, errors: { string })
	local ids: { [string]: boolean } = {}
	local plotIndexes: { [number]: boolean } = {}
	local jobCounts: { [string]: number } = {}
	local shops = 0
	for _, lot in input.Lots do
		if ids[lot.id] then
			table.insert(errors, `id de solar duplicado: {lot.id}`)
		end
		ids[lot.id] = true
		if lot.lotType == "Plot" and lot.plotIndex then
			plotIndexes[lot.plotIndex] = true
		elseif lot.lotType == "Job" and lot.jobId then
			jobCounts[lot.jobId] = (jobCounts[lot.jobId] or 0) + 1
		elseif lot.lotType == "Shop" then
			shops += 1
		end
	end
	for index = 1, input.Contract.PlotCount do
		if not plotIndexes[index] then
			table.insert(errors, `falta el solar de Plot_{index}`)
		end
	end
	for _, jobId in input.Contract.JobIds do
		if jobCounts[jobId] ~= 1 then
			table.insert(errors, `el trabajo {jobId} debe tener exactamente 1 solar (tiene {jobCounts[jobId] or 0})`)
		end
	end
	if shops < 1 then
		table.insert(errors, "falta el solar de la tienda")
	end
end

local function checkPlacement(input: LayoutInput, errors: { string })
	local groundRect = LayoutMath.rect({ x = 0, z = 0 }, input.Ground.size)
	local innerGround = LayoutMath.expand(groundRect, -input.Boundary.thickness)
	local plazaRect = LayoutMath.rect(input.Plaza.center, input.Plaza.size)
	local sidewalkWidth = input.RoadStyle.sidewalkWidth
	for index, lot in input.Lots do
		local lotRect = LayoutMath.rect(lot.center, lot.size)
		if not LayoutMath.containsRect(innerGround, lotRect) then
			table.insert(errors, `el solar {lot.id} se sale del suelo`)
		end
		if lot.onPlaza then
			if not LayoutMath.containsRect(plazaRect, lotRect) then
				table.insert(errors, `el solar {lot.id} debe estar dentro de la plaza`)
			end
		else
			if LayoutMath.overlaps(lotRect, plazaRect) then
				table.insert(errors, `el solar {lot.id} pisa la plaza`)
			end
			for _, road in input.Roads do
				local roadRect = LayoutMath.expand(LayoutMath.rect(road.center, road.size), sidewalkWidth)
				if LayoutMath.overlaps(lotRect, roadRect) then
					table.insert(errors, `el solar {lot.id} pisa la calle {road.name}`)
				end
			end
		end
		for otherIndex = index + 1, #input.Lots do
			local other = input.Lots[otherIndex]
			local otherRect = LayoutMath.expand(LayoutMath.rect(other.center, other.size), input.Contract.MinLotGap)
			if LayoutMath.overlaps(lotRect, otherRect) then
				table.insert(
					errors,
					`los solares {lot.id} y {other.id} están a menos de {input.Contract.MinLotGap} studs`
				)
			end
		end
	end
	for _, spawn in input.StreetSpawns do
		if not LayoutMath.contains(plazaRect, spawn.center) then
			table.insert(errors, `el spawn {spawn.name} debe estar en la plaza`)
		end
	end
	for _, sign in input.StreetSigns do
		for _, lot in input.Lots do
			if LayoutMath.contains(LayoutMath.rect(lot.center, lot.size), sign.center) then
				table.insert(errors, `el cartel {sign.name} cae dentro del solar {lot.id}`)
			end
		end
	end
end

-- Devuelve la lista de errores del layout (vacía si es válido).
function LayoutMath.validateLayout(input: LayoutInput): { string }
	local errors: { string } = {}
	checkCounts(input, errors)
	checkPlacement(input, errors)
	local estimate = LayoutMath.estimateParts(input)
	if estimate > input.PartBudget then
		table.insert(errors, `presupuesto de Parts superado: {estimate} > {input.PartBudget}`)
	end
	return errors
end

return LayoutMath
