--!strict
-- Rate limit por jugador y por bucket (solo servidor). Un token bucket compartido por todos los remotes
-- del mismo bucket, para que repartir peticiones entre remotes no sirva para saltarse el límite.

local Players = game:GetService("Players")

local Network = require(script.Parent.Parent.Config.Network)
local TokenBucket = require(script.Parent.TokenBucket)

local RateLimiter = {}

local buckets: { [Player]: { [string]: TokenBucket.TokenBucket } } = {}
local cleanupConnected = false

local function ensureCleanup()
	if cleanupConnected then
		return
	end
	cleanupConnected = true
	Players.PlayerRemoving:Connect(function(player: Player)
		buckets[player] = nil
	end)
end

function RateLimiter.allow(player: Player, bucketName: string, cost: number?): boolean
	ensureCleanup()
	local bucketConfig = Network.RateLimits[bucketName] or Network.RateLimits.Default
	local playerBuckets = buckets[player]
	if not playerBuckets then
		playerBuckets = {}
		buckets[player] = playerBuckets
	end
	local now = os.clock()
	local bucket = playerBuckets[bucketName]
	if not bucket then
		bucket = TokenBucket.new(bucketConfig.capacity, bucketConfig.refillPerSecond, now)
		playerBuckets[bucketName] = bucket
	end
	return TokenBucket.take(bucket, now, cost)
end

return RateLimiter
