--!strict
-- Tope de ingresos por hora y por fuente (anti-granja), puro y con reloj inyectado.
-- Ventana deslizante de 60 minutos en cubos de 1 minuto: no hay "minuto mágico" en que se reinicie todo.

export type Ledger = {
	-- fuente → (minuto absoluto → cantidad)
	buckets: { [string]: { [number]: number } },
}

local IncomeLedger = {}

local WINDOW_MINUTES = 60

function IncomeLedger.new(): Ledger
	return { buckets = {} }
end

local function minuteOf(now: number): number
	return math.floor(now / 60)
end

-- Suma en la última hora para una fuente (y limpia cubos viejos).
function IncomeLedger.total(ledger: Ledger, source: string, now: number): number
	local buckets = ledger.buckets[source]
	if not buckets then
		return 0
	end
	local current = minuteOf(now)
	local total = 0
	for minute, amount in buckets do
		if current - minute >= WINDOW_MINUTES or minute > current then
			buckets[minute] = nil
		else
			total += amount
		end
	end
	return total
end

-- Cuánto de `amount` cabe bajo el tope; lo registra y devuelve lo concedido (0 si el tope está lleno).
function IncomeLedger.grant(ledger: Ledger, source: string, amount: number, cap: number, now: number): number
	if amount <= 0 then
		return 0
	end
	local room = math.max(0, cap - IncomeLedger.total(ledger, source, now))
	local granted = math.min(amount, room)
	if granted > 0 then
		local buckets = ledger.buckets[source]
		if not buckets then
			buckets = {}
			ledger.buckets[source] = buckets
		end
		local minute = minuteOf(now)
		buckets[minute] = (buckets[minute] or 0) + granted
	end
	return granted
end

-- Fuente de un reason: lo que va antes de ":" ("Job:FastFood" → "Job").
function IncomeLedger.sourceOf(reason: string): string
	local prefix = string.match(reason, "^([^:]+)")
	return prefix or reason
end

return IncomeLedger
