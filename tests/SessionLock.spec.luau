--!strict
local TestUtil = require("./TestUtil")
local SessionLock = require("../src/server/Data/SessionLock")

local test, equal, truthy = TestUtil.test, TestUtil.equal, TestUtil.truthy

local TIMEOUT = 600
local VERSION = 1
local A: SessionLock.Owner = { jobId = "server-A", sessionId = "a1" }
local B: SessionLock.Owner = { jobId = "server-B", sessionId = "b1" }

-- DataStore falso: aplica la transformación como UpdateAsync (nil cancela la escritura).
local function fakeStore()
	local value: unknown = nil
	return {
		update = function(transform: (unknown) -> unknown?)
			local result = transform(value)
			if result ~= nil then
				value = result
			end
		end,
		get = function(): unknown
			return value
		end,
	}
end

TestUtil.describe("SessionLock", function()
	test("jugador nuevo: crea el registro con el lock", function()
		local record, status = SessionLock.acquire(nil, A, 100, TIMEOUT, VERSION)
		equal(status, "Created")
		local lock = (record :: SessionLock.Record).lock :: SessionLock.Lock
		equal(lock.sessionId, "a1")
		equal(lock.time, 100)
	end)

	test("registro libre: se adquiere con sus datos", function()
		local record, status = SessionLock.acquire({ data = { version = 1, money = 5 } }, A, 0, TIMEOUT, VERSION)
		equal(status, "Acquired")
		equal(((record :: SessionLock.Record).data :: any).money, 5)
	end)

	test("lock vivo de otro servidor: no se toca", function()
		local stored = { data = { version = 1 }, lock = { jobId = "server-B", sessionId = "b1", time = 100 } }
		local record, status = SessionLock.acquire(stored, A, 100 + TIMEOUT - 1, TIMEOUT, VERSION)
		equal(record, nil)
		equal(status, "Locked")
	end)

	test("jugador nuevo con la primera sesión abierta en otro servidor: bloqueado", function()
		local stored = { lock = { jobId = "server-B", sessionId = "b1", time = 100 } }
		local record, status = SessionLock.acquire(stored, A, 110, TIMEOUT, VERSION)
		equal(record, nil)
		equal(status, "Locked")
	end)

	test("lock caducado: se toma", function()
		local stored = { data = { version = 1 }, lock = { jobId = "server-B", sessionId = "b1", time = 100 } }
		local record, status = SessionLock.acquire(stored, A, 100 + TIMEOUT, TIMEOUT, VERSION)
		equal(status, "Stolen")
		equal(((record :: SessionLock.Record).lock :: SessionLock.Lock).sessionId, "a1")
	end)

	test("reloj del otro servidor adelantado: el lock sigue vivo", function()
		local stored = { data = { version = 1 }, lock = { jobId = "server-B", sessionId = "b1", time = 5000 } }
		local _, status = SessionLock.acquire(stored, A, 100, TIMEOUT, VERSION)
		equal(status, "Locked")
	end)

	test("lock de una sesión anterior del mismo servidor: se toma", function()
		local stored = { data = { version = 1 }, lock = { jobId = "server-A", sessionId = "a0", time = 100 } }
		local _, status = SessionLock.acquire(stored, A, 101, TIMEOUT, VERSION)
		equal(status, "Acquired")
	end)

	test("datos de una versión futura: no se cargan", function()
		local record, status = SessionLock.acquire({ data = { version = 2 } }, A, 0, TIMEOUT, VERSION)
		equal(record, nil)
		equal(status, "FutureVersion")
	end)

	test("registro con forma rara se trata como vacío", function()
		local _, status = SessionLock.acquire("corrupto", A, 0, TIMEOUT, VERSION)
		equal(status, "Created")
		local record = SessionLock.read({ data = 5, lock = { jobId = 1 } })
		equal(record.data, nil)
		equal(record.lock, nil)
	end)

	test("guardar renueva el lock y escribe los datos", function()
		local stored = { data = { money = 1 }, lock = { jobId = "server-A", sessionId = "a1", time = 0 } }
		local record, status = SessionLock.commit(stored, A, 120, { money = 50 }, false)
		equal(status, "Saved")
		local saved = record :: SessionLock.Record
		equal((saved.data :: any).money, 50)
		equal((saved.lock :: SessionLock.Lock).time, 120)
	end)

	test("soltar quita el lock; data nil conserva lo guardado", function()
		local stored = { data = { money = 9 }, lock = { jobId = "server-A", sessionId = "a1", time = 0 } }
		local record, status = SessionLock.commit(stored, A, 10, nil, true)
		equal(status, "Released")
		local saved = record :: SessionLock.Record
		equal(saved.lock, nil)
		equal((saved.data :: any).money, 9)
	end)

	test("sin el lock no se escribe", function()
		local stolen = { data = { money = 99 }, lock = { jobId = "server-B", sessionId = "b1", time = 0 } }
		local record, status = SessionLock.commit(stolen, A, 10, { money = 1 }, false)
		equal(record, nil)
		equal(status, "LockLost")
		local released = { data = { money = 99 } }
		local _, releasedStatus = SessionLock.commit(released, A, 10, { money = 1 }, true)
		equal(releasedStatus, "LockLost")
	end)

	test("dos servidores: B espera, A suelta, B carga lo último de A", function()
		local store = fakeStore()
		store.update(function(stored)
			return (SessionLock.acquire(stored, A, 0, TIMEOUT, VERSION))
		end)
		store.update(function(stored)
			return (SessionLock.commit(stored, A, 60, { version = 1, money = 300 }, false))
		end)

		local status: SessionLock.AcquireStatus? = nil
		store.update(function(stored)
			local record, result = SessionLock.acquire(stored, B, 70, TIMEOUT, VERSION)
			status = result
			return record
		end)
		equal(status, "Locked", "B no puede mientras A juega")

		store.update(function(stored)
			return (SessionLock.commit(stored, A, 80, { version = 1, money = 450 }, true))
		end)
		local loaded: { [string]: unknown }? = nil
		store.update(function(stored)
			local record, result = SessionLock.acquire(stored, B, 90, TIMEOUT, VERSION)
			status = result
			loaded = if record then record.data else nil
			return record
		end)
		equal(status, "Acquired")
		equal((loaded :: any).money, 450, "B ve el guardado final de A")
	end)

	test("servidor caído: B toma el lock y el guardado tardío de A se descarta", function()
		local store = fakeStore()
		store.update(function(stored)
			return (SessionLock.acquire(stored, A, 0, TIMEOUT, VERSION))
		end)
		store.update(function(stored)
			return (SessionLock.acquire(stored, B, TIMEOUT + 1, TIMEOUT, VERSION))
		end)
		store.update(function(stored)
			return (SessionLock.commit(stored, B, TIMEOUT + 2, { version = 1, money = 10 }, false))
		end)
		local lateStatus: SessionLock.CommitStatus? = nil
		store.update(function(stored)
			local record, result = SessionLock.commit(stored, A, TIMEOUT + 3, { version = 1, money = 0 }, true)
			lateStatus = result
			return record
		end)
		equal(lateStatus, "LockLost")
		local final = SessionLock.read(store.get())
		equal((final.data :: any).money, 10)
		truthy(final.lock and final.lock.sessionId == "b1")
	end)
end)

return nil
