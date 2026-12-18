--!strict
local TestUtil = require("./TestUtil")
local TokenBucket = require("../src/shared/Net/TokenBucket")

local test, equal, truthy, falsy = TestUtil.test, TestUtil.equal, TestUtil.truthy, TestUtil.falsy

TestUtil.describe("TokenBucket", function()
	test("permite ráfagas hasta la capacidad y luego bloquea", function()
		local bucket = TokenBucket.new(3, 1, 0)
		truthy(TokenBucket.take(bucket, 0))
		truthy(TokenBucket.take(bucket, 0))
		truthy(TokenBucket.take(bucket, 0))
		falsy(TokenBucket.take(bucket, 0))
	end)

	test("recarga con el tiempo sin pasar de la capacidad", function()
		local bucket = TokenBucket.new(2, 1, 0)
		TokenBucket.take(bucket, 0, 2)
		falsy(TokenBucket.take(bucket, 0.5))
		truthy(TokenBucket.take(bucket, 1.5))
		TokenBucket.take(bucket, 100, 0)
		equal(bucket.tokens, 2, "no supera la capacidad")
	end)

	test("un take fallido no consume", function()
		local bucket = TokenBucket.new(1, 0, 0)
		falsy(TokenBucket.take(bucket, 0, 2))
		equal(bucket.tokens, 1)
	end)

	test("un reloj que retrocede no regala tokens", function()
		local bucket = TokenBucket.new(1, 10, 5)
		truthy(TokenBucket.take(bucket, 5))
		falsy(TokenBucket.take(bucket, 4))
	end)
end)

return nil
