--!strict
-- Tope de ingresos por hora y por fuente (anti-granja), puro y con reloj inyectado.
-- Ventana deslizante (por defecto 60 min en cubos de 1 min): no hay "minuto mágico" en que se reinicie todo.

export type Ledger = {
	-- fuente → (cubo absoluto → cantidad)
	buckets: { [string]: { [number]: number } },
	bucketSeconds: number,
	windowBuckets: number,
}

local IncomeLedger = {}

-- `windowSeconds`: duración de la ventana (Config/Economy.CapWindowSeconds);
-- `bucketSeconds`: resolución (Config/Economy.CapBucketSeconds).
function IncomeLedger.new(windowSeconds: number, bucketSeconds: number): Ledger
	return {
		buckets = {},
		bucketSeconds = bucketSeconds,
		windowBuckets = math.max(1, math.floor(windowSeconds / bucketSeconds)),
	}
end

local function bucketOf(ledger: Ledger, now: number): number
	return math.floor(now / ledger.bucketSeconds)
end

-- ¿Queda algo dentro de la ventana? (para liberar memoria de jugadores que se fueron hace rato)
function IncomeLedger.isEmpty(ledger: Ledger, now: number): boolean
	for source in ledger.buckets do
		if IncomeLedger.total(ledger, source, now) > 0 then
			return false
		end
	end
	return true
end

-- Suma en la última hora para una fuente (y limpia cubos viejos).
function IncomeLedger.total(ledger: Ledger, source: string, now: number): number
	local buckets = ledger.buckets[source]
	if not buckets then
		return 0
	end
	local current = bucketOf(ledger, now)
	local total = 0
	for minute, amount in buckets do
		if current - minute >= ledger.windowBuckets or minute > current then
			buckets[minute] = nil
		else
			total += amount
		end
	end
	return total
end

-- Cuánto de `amount` cabe bajo el tope, sin registrarlo.
function IncomeLedger.room(ledger: Ledger, source: string, amount: number, cap: number, now: number): number
	if amount <= 0 then
		return 0
	end
	return math.min(amount, math.max(0, cap - IncomeLedger.total(ledger, source, now)))
end

-- Registra una cantidad ya concedida.
function IncomeLedger.record(ledger: Ledger, source: string, amount: number, now: number)
	if amount <= 0 then
		return
	end
	local buckets = ledger.buckets[source]
	if not buckets then
		buckets = {}
		ledger.buckets[source] = buckets
	end
	local bucket = bucketOf(ledger, now)
	buckets[bucket] = (buckets[bucket] or 0) + amount
end

-- room + record: lo que cabe bajo el tope, registrado. Devuelve lo concedido (0 si el tope está lleno).
function IncomeLedger.grant(ledger: Ledger, source: string, amount: number, cap: number, now: number): number
	local granted = IncomeLedger.room(ledger, source, amount, cap, now)
	IncomeLedger.record(ledger, source, granted, now)
	return granted
end

-- Fuente de un reason: lo que va antes de ":" ("Job:FastFood" → "Job").
function IncomeLedger.sourceOf(reason: string): string
	local prefix = string.match(reason, "^([^:]+)")
	return prefix or reason
end

return IncomeLedger
