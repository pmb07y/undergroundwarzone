--!strict
-- Token bucket puro (sin APIs de Roblox): el reloj se inyecta para poder testearlo con lune.

export type TokenBucket = {
	capacity: number,
	refillPerSecond: number,
	tokens: number,
	updatedAt: number,
}

local TokenBucket = {}

function TokenBucket.new(capacity: number, refillPerSecond: number, now: number): TokenBucket
	return { capacity = capacity, refillPerSecond = refillPerSecond, tokens = capacity, updatedAt = now }
end

local function refill(bucket: TokenBucket, now: number)
	local elapsed = math.max(0, now - bucket.updatedAt)
	bucket.tokens = math.min(bucket.capacity, bucket.tokens + elapsed * bucket.refillPerSecond)
	bucket.updatedAt = now
end

-- Devuelve true y consume si hay tokens suficientes; si no, no consume nada.
function TokenBucket.take(bucket: TokenBucket, now: number, cost: number?): boolean
	local amount = cost or 1
	refill(bucket, now)
	if bucket.tokens < amount then
		return false
	end
	bucket.tokens -= amount
	return true
end

return TokenBucket
