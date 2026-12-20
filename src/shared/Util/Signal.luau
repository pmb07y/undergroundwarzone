--!strict
-- Señal mínima para eventos internos (servidor o cliente). No usa BindableEvent para no copiar tablas.

export type Connection = {
	disconnect: () -> (),
	isConnected: () -> boolean,
}

export type Signal<T...> = {
	connect: (handler: (T...) -> ()) -> Connection,
	once: (handler: (T...) -> ()) -> Connection,
	fire: (T...) -> (),
	destroy: () -> (),
}

local Signal = {}

function Signal.new<T...>(): Signal<T...>
	local handlers: { [number]: (T...) -> () } = {}
	local nextId = 0

	local function connect(handler: (T...) -> ()): Connection
		nextId += 1
		local id = nextId
		handlers[id] = handler
		return {
			disconnect = function()
				handlers[id] = nil
			end,
			isConnected = function()
				return handlers[id] ~= nil
			end,
		}
	end

	local function once(handler: (T...) -> ()): Connection
		local connection: Connection
		connection = connect(function(...: T...)
			connection.disconnect()
			handler(...)
		end)
		return connection
	end

	local function fire(...: T...)
		-- Copia y orden por id: desconectar durante el disparo no salta handlers y el orden es estable.
		local ids = {}
		for id in handlers do
			table.insert(ids, id)
		end
		table.sort(ids)
		for _, id in ids do
			local handler = handlers[id]
			if handler then
				handler(...)
			end
		end
	end

	local function destroy()
		table.clear(handlers)
	end

	return { connect = connect, once = once, fire = fire, destroy = destroy }
end

return Signal
