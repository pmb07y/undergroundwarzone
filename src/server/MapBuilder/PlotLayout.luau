--!strict
-- Geometría pura del estudio de cada parcela (sin APIs de Roblox): la usan Plots.luau y los tests.
-- Coordenadas locales: x = derecha, z = hacia el frente (lado que mira a la calle).

export type LayoutInput = typeof(require(game.ReplicatedStorage.Shared.Config.MapLayoutConfig))

type Vec2 = { x: number, z: number }

export type LocalPiece = { name: string, offset: Vec2, size: Vec2 }

local PlotLayout = {}

local FORWARD: { [string]: Vec2 } = {
	N = { x = 0, z = -1 },
	S = { x = 0, z = 1 },
	E = { x = 1, z = 0 },
	W = { x = -1, z = 0 },
}

-- Vectores frente y derecha del solar en el mundo.
function PlotLayout.axes(facing: string): (Vec2, Vec2)
	local forward = FORWARD[facing] or FORWARD.N
	-- Derecha = frente girado 90° (consistente para todas las orientaciones).
	local right = { x = -forward.z, z = forward.x }
	return forward, right
end

function PlotLayout.toWorld(center: Vec2, facing: string, offset: Vec2): Vec2
	local forward, right = PlotLayout.axes(facing)
	return {
		x = center.x + right.x * offset.x + forward.x * offset.z,
		z = center.z + right.z * offset.x + forward.z * offset.z,
	}
end

-- Coordenada z local del muro frontal y mitades del solar.
function PlotLayout.frontWallZ(input: LayoutInput): number
	return input.PlotGrid.size.z / 2 - input.PlotStudio.frontYard
end

-- Posiciones locales de los slots del rack, de izquierda a derecha.
function PlotLayout.slotOffsets(input: LayoutInput): { Vec2 }
	local rack = input.PlotStudio.gpuRack
	local offsets: { Vec2 } = {}
	local first = rack.offset.x - (rack.slots - 1) * rack.spacing / 2
	for index = 1, rack.slots do
		table.insert(offsets, { x = first + (index - 1) * rack.spacing, z = rack.offset.z })
	end
	return offsets
end

-- Piezas del interior con su huella (para comprobar que caben dentro de los muros).
function PlotLayout.interiorPieces(input: LayoutInput): { LocalPiece }
	local studio = input.PlotStudio
	local pieces: { LocalPiece } = {
		{ name = "Spawn", offset = studio.spawn.offset, size = { x = studio.spawn.size.x, z = studio.spawn.size.z } },
		{
			name = "MixingDesk",
			offset = studio.mixingDesk.offset,
			size = { x = studio.mixingDesk.size.x, z = studio.mixingDesk.size.z },
		},
		{
			name = "LeanStation",
			offset = studio.leanStation.offset,
			size = { x = studio.leanStation.size.x, z = studio.leanStation.size.z },
		},
		{
			-- Asientos (centrados en offset) más el respaldo detrás: la huella va de
			-- offset.x − seat/2 a offset.x + seat/2 + respaldo.
			name = "Sofa",
			offset = { x = studio.sofa.offset.x + studio.sofa.backSize.x / 2, z = studio.sofa.offset.z },
			size = { x = studio.sofa.seatSize.x + studio.sofa.backSize.x, z = studio.sofa.backSize.z },
		},
		{
			-- Base del rack: abarca todos los slots (sus slots no se comparan con ella).
			name = "Rack",
			offset = studio.gpuRack.offset,
			size = {
				x = studio.gpuRack.slots * studio.gpuRack.spacing,
				z = studio.gpuRack.slotSize.z + studio.gpuRack.baseDepthMargin,
			},
		},
	}
	for index, offset in PlotLayout.slotOffsets(input) do
		table.insert(pieces, {
			name = `Slot_{index}`,
			offset = offset,
			size = { x = studio.gpuRack.slotSize.x, z = studio.gpuRack.slotSize.z },
		})
	end
	return pieces
end

-- Errores del layout del estudio (vacío si es válido).
function PlotLayout.validate(input: LayoutInput, maxGpuSlots: number): { string }
	local errors: { string } = {}
	local studio = input.PlotStudio
	local half = { x = input.PlotGrid.size.x / 2, z = input.PlotGrid.size.z / 2 }
	local inner = {
		minX = -half.x + studio.wallThickness,
		maxX = half.x - studio.wallThickness,
		minZ = -half.z + studio.wallThickness,
		maxZ = PlotLayout.frontWallZ(input) - studio.wallThickness,
	}
	local pieces = PlotLayout.interiorPieces(input)
	for index, piece in pieces do
		local minX, maxX = piece.offset.x - piece.size.x / 2, piece.offset.x + piece.size.x / 2
		local minZ, maxZ = piece.offset.z - piece.size.z / 2, piece.offset.z + piece.size.z / 2
		if minX < inner.minX or maxX > inner.maxX or minZ < inner.minZ or maxZ > inner.maxZ then
			table.insert(errors, `la pieza {piece.name} del estudio se sale de los muros`)
		end
		for otherIndex = index + 1, #pieces do
			local other = pieces[otherIndex]
			local overlapX = math.abs(piece.offset.x - other.offset.x) < (piece.size.x + other.size.x) / 2
			local overlapZ = math.abs(piece.offset.z - other.offset.z) < (piece.size.z + other.size.z) / 2
			local rackAndSlot = (piece.name == "Rack" and string.sub(other.name, 1, 5) == "Slot_")
				or (other.name == "Rack" and string.sub(piece.name, 1, 5) == "Slot_")
			if overlapX and overlapZ and not rackAndSlot then
				table.insert(errors, `las piezas {piece.name} y {other.name} del estudio se solapan`)
			end
		end
	end
	if studio.gpuRack.slots < maxGpuSlots then
		table.insert(errors, `el rack tiene {studio.gpuRack.slots} slots y el rango máximo usa {maxGpuSlots}`)
	end
	if studio.doorWidth >= input.PlotGrid.size.x - 2 * studio.wallThickness then
		table.insert(errors, "la puerta es más ancha que el muro frontal")
	end
	if studio.frontYard < input.SignStyle.inset + input.SignStyle.postWidth then
		table.insert(errors, "el patio delantero no deja sitio al cartel")
	end
	return errors
end

-- Parts que genera cada parcela (para el presupuesto).
function PlotLayout.partsPerPlot(input: LayoutInput): number
	local studio = input.PlotStudio
	-- Bounds, Spawn, 5 muros + dintel, 5 franjas (una por muro), mesa + pantalla, base del rack,
	-- slots, asientos + respaldo, LeanStation y marco de puerta.
	return 1 + 1 + 6 + 5 + 2 + 1 + studio.gpuRack.slots + studio.sofa.seats + 1 + 1 + 1
end

return PlotLayout
