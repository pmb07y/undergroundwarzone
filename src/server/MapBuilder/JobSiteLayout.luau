--!strict
-- Geometría pura de los locales de trabajo (sin APIs de Roblox): rejillas de parches y manchas,
-- validación del layout y estimación de Parts. La usan JobSites/Park/Houses, MapBuilder y los tests.

export type LayoutInput = typeof(require(game.ReplicatedStorage.Shared.Config.MapLayoutConfig))

type Vec2 = { x: number, z: number }
type Grid = { columns: number, rows: number, spacing: Vec2, origin: Vec2 }

local JobSiteLayout = {}

local function gridOffsets(grid: Grid): { Vec2 }
	local offsets: { Vec2 } = {}
	for row = 1, grid.rows do
		for column = 1, grid.columns do
			table.insert(offsets, {
				x = grid.origin.x + (column - (grid.columns + 1) / 2) * grid.spacing.x,
				z = grid.origin.z + (row - (grid.rows + 1) / 2) * grid.spacing.z,
			})
		end
	end
	return offsets
end

-- Posiciones locales (respecto al centro del solar) de los GrassPatch.
function JobSiteLayout.patchOffsets(input: LayoutInput): { Vec2 }
	return gridOffsets(input.Gardening.patchGrid)
end

-- Posiciones locales (respecto al centro de cada casa) de las manchas Spot_N.
function JobSiteLayout.spotOffsets(input: LayoutInput): { Vec2 }
	return gridOffsets(input.HouseCleaning.spotGrid)
end

local function lotOf(input: LayoutInput, jobId: string): { center: Vec2, size: Vec2 }?
	for _, lot in input.JobLots do
		if lot.jobId == jobId then
			return lot
		end
	end
	return nil
end

-- ¿Cabe el rectángulo (centro, tamaño) dentro del rectángulo contenedor, con `margin` de holgura?
local function inside(offset: Vec2, size: Vec2, container: Vec2, containerCenter: Vec2, margin: number): boolean
	return math.abs(offset.x - containerCenter.x) + size.x / 2 <= container.x / 2 - margin
		and math.abs(offset.z - containerCenter.z) + size.z / 2 <= container.z / 2 - margin
end

local function overlaps(a: Vec2, aSize: Vec2, b: Vec2, bSize: Vec2): boolean
	return math.abs(a.x - b.x) < (aSize.x + bSize.x) / 2 and math.abs(a.z - b.z) < (aSize.z + bSize.z) / 2
end

local function flat(size: { x: number, y: number, z: number }): Vec2
	return { x = size.x, z = size.z }
end

function JobSiteLayout.validate(input: LayoutInput): { string }
	local errors: { string } = {}
	local origin = { x = 0, z = 0 }
	local style = input.JobSiteStyle
	local clockSize = flat(style.clockIn.size)
	local function check(jobId: string, name: string, offset: Vec2, size: Vec2)
		local lot = lotOf(input, jobId)
		if not lot then
			table.insert(errors, `{jobId}: no hay solar en JobLots`)
		elseif not inside(offset, size, lot.size, origin, 0) then
			table.insert(errors, `{jobId}: {name} se sale del solar`)
		end
	end

	-- FastFood: edificio, piezas interiores dentro del edificio, fichaje y estación.
	local fastFood = input.FastFood
	check("FastFood", "edificio", fastFood.building.offset, fastFood.building.size)
	check("FastFood", "fichaje", fastFood.clockIn, clockSize)
	if overlaps(fastFood.clockIn, clockSize, fastFood.building.offset, fastFood.building.size) then
		table.insert(errors, "FastFood: el fichaje se solapa con el edificio")
	end
	for _, piece in { fastFood.counter, fastFood.kitchen, fastFood.friesStation } do
		if
			not inside(
				piece.offset,
				flat(piece.size),
				fastFood.building.size,
				fastFood.building.offset,
				style.wallThickness
			)
		then
			table.insert(errors, `FastFood: {piece.name} se sale del edificio`)
		end
	end

	-- Construction: puntos dentro de la valla y a la distancia mínima del contrato.
	local construction = input.Construction
	local pointSize = flat(construction.pointSize)
	check("Construction", "fichaje", construction.clockIn, clockSize)
	check("Construction", "andamio", construction.scaffold.offset, flat(construction.scaffold.size))
	for index, pickup in construction.pickups do
		check("Construction", `Pickup_{index}`, pickup, pointSize)
		for dropIndex, dropoff in construction.dropoffs do
			local distance = math.sqrt((pickup.x - dropoff.x) ^ 2 + (pickup.z - dropoff.z) ^ 2)
			if distance < input.Contract.MinPickupDropoffDistance then
				table.insert(errors, `Construction: Pickup_{index} y Dropoff_{dropIndex} demasiado cerca`)
			end
		end
	end
	for index, dropoff in construction.dropoffs do
		check("Construction", `Dropoff_{index}`, dropoff, pointSize)
	end
	-- Pilas junto a cada pickup: dentro de la valla y sin pisar puntos ni andamio.
	local pileSize = flat(construction.pile.size)
	local scaffoldSize = flat(construction.scaffold.size)
	for index, pickup in construction.pickups do
		local pile = { x = pickup.x - construction.pile.gap, z = pickup.z }
		local lot = lotOf(input, "Construction")
		if lot and not inside(pile, pileSize, lot.size, origin, construction.fenceThickness) then
			table.insert(errors, `Construction: la pila {index} pisa la valla`)
		end
		if
			overlaps(pile, pileSize, pickup, pointSize)
			or overlaps(pile, pileSize, construction.scaffold.offset, scaffoldSize)
		then
			table.insert(errors, `Construction: la pila {index} se solapa con un punto o el andamio`)
		end
	end

	-- Gardening: parches dentro del solar, sin solaparse con árboles; mínimo de parches del contrato.
	local gardening = input.Gardening
	local patches = JobSiteLayout.patchOffsets(input)
	local patchSize = flat(gardening.patchSize)
	if #patches < (input.Contract.RequiredTags.GrassPatch or 0) then
		table.insert(errors, `Gardening: {#patches} parches (< contrato)`)
	end
	check("Gardening", "fichaje", gardening.clockIn, clockSize)
	for index, patch in patches do
		check("Gardening", `Patch_{index}`, patch, patchSize)
		for treeIndex, tree in gardening.trees do
			if overlaps(patch, patchSize, tree, flat(gardening.canopy.size)) then
				table.insert(errors, `Gardening: Patch_{index} se solapa con el árbol {treeIndex}`)
			end
		end
	end
	for index, tree in gardening.trees do
		check("Gardening", `árbol {index}`, tree, flat(gardening.canopy.size))
	end
	for index, bench in gardening.benches do
		check("Gardening", `banco {index}`, bench, flat(gardening.bench.size))
		if overlaps(bench, flat(gardening.bench.size), gardening.clockIn, clockSize) then
			table.insert(errors, `Gardening: el banco {index} tapa el fichaje`)
		end
	end

	-- HouseCleaning: casas dentro del solar y sin solaparse; manchas dentro de cada casa.
	local cleaning = input.HouseCleaning
	if #cleaning.houses < input.Contract.MinHouses then
		table.insert(errors, `HouseCleaning: {#cleaning.houses} casas (< {input.Contract.MinHouses})`)
	end
	check("HouseCleaning", "fichaje", cleaning.clockIn, clockSize)
	for index, house in cleaning.houses do
		check("HouseCleaning", `House_{index}`, house, cleaning.houseSize)
		if overlaps(cleaning.clockIn, clockSize, house, cleaning.houseSize) then
			table.insert(errors, `HouseCleaning: el fichaje se solapa con House_{index}`)
		end
		for other = index + 1, #cleaning.houses do
			if overlaps(house, cleaning.houseSize, cleaning.houses[other], cleaning.houseSize) then
				table.insert(errors, `HouseCleaning: House_{index} y House_{other} se solapan`)
			end
		end
	end
	local spots = JobSiteLayout.spotOffsets(input)
	if #spots < input.Contract.MinDirtSpots then
		table.insert(errors, `HouseCleaning: {#spots} manchas por casa (< {input.Contract.MinDirtSpots})`)
	end
	for index, spot in spots do
		if not inside(spot, flat(cleaning.spotSize), cleaning.houseSize, origin, style.wallThickness) then
			table.insert(errors, `HouseCleaning: Spot_{index} se sale de la casa`)
		end
	end
	return errors
end

-- Parts que generan los 4 locales (zona + fichaje + contenido). Debe cuadrar con JobSites/Park/Houses.
function JobSiteLayout.partsEstimate(input: LayoutInput): number
	local perSite = 2 -- JobZone + JobClockIn
	-- Suelo + 3 muros + 2 cristales + mostrador + cocina + estación.
	local fastFood = 1 + 3 + 2 + 3
	local construction = 1 -- suelo
		+ 5 -- valla
		+ #input.Construction.pickups * (1 + input.Construction.pile.layers)
		+ #input.Construction.dropoffs
		+ 1 -- andamio
	local gardening = 1 + #JobSiteLayout.patchOffsets(input) + #input.Gardening.trees * 2 + #input.Gardening.benches
	-- Por casa: suelo + 5 muros + dintel + manchas.
	local cleaning = #input.HouseCleaning.houses * (1 + 5 + 1 + #JobSiteLayout.spotOffsets(input))
	return 4 * perSite + fastFood + construction + gardening + cleaning
end

return JobSiteLayout
