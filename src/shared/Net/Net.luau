--!strict
-- Remotes creados en runtime por el servidor, en una carpeta por dominio:
-- ReplicatedStorage.Remotes.<Dominio>.<Nombre>. El cliente solo los espera.
-- Todo handler de servidor pasa por rate limit y validación de typeof antes de ejecutarse.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Network = require(script.Parent.Parent.Config.Network)
local Validate = require(script.Parent.Parent.Util.Validate)
local RateLimiter = require(script.Parent.RateLimiter)

export type HandlerOptions = {
	-- Nombre del bucket de Config/Network.RateLimits.
	bucket: string,
	-- typeof() esperado de cada argumento, o "unknown" para validarlo dentro del handler.
	argTypes: { string },
}

local Net = {}

local function findOrCreate(parent: Instance, className: string, name: string): Instance
	local existing = parent:FindFirstChild(name)
	if existing then
		if existing.ClassName ~= className then
			error(`[Net] {existing:GetFullName()} existe pero no es {className}`)
		end
		return existing
	end
	local created = Instance.new(className)
	created.Name = name
	created.Parent = parent
	return created
end

local function waitFor(parent: Instance, name: string): Instance
	local child = parent:WaitForChild(name, Network.ClientWaitTimeout)
	if not child then
		error(`[Net] no llegó {parent:GetFullName()}.{name}`)
	end
	return child
end

local function getDomainFolder(domain: string): Instance
	if RunService:IsServer() then
		local root = findOrCreate(ReplicatedStorage, "Folder", Network.RemotesFolderName)
		return findOrCreate(root, "Folder", domain)
	end
	local root = waitFor(ReplicatedStorage, Network.RemotesFolderName)
	return waitFor(root, domain)
end

-- En el servidor crea el RemoteEvent si no existe; en el cliente lo espera.
function Net.event(domain: string, name: string): RemoteEvent
	local folder = getDomainFolder(domain)
	local remote = if RunService:IsServer() then findOrCreate(folder, "RemoteEvent", name) else waitFor(folder, name)
	if not remote:IsA("RemoteEvent") then
		error(`[Net] {remote:GetFullName()} no es un RemoteEvent`)
	end
	return remote
end

-- Conecta un handler de servidor con rate limit y validación de tipos. Las peticiones inválidas se
-- descartan en silencio: un cliente legítimo nunca las envía.
function Net.onServerEvent(
	remote: RemoteEvent,
	options: HandlerOptions,
	handler: (player: Player, args: { unknown }) -> ()
): RBXScriptConnection
	return remote.OnServerEvent:Connect(function(player: Player, ...: any)
		if not RateLimiter.allow(player, options.bucket) then
			return
		end
		local count = select("#", ...)
		local args: { unknown } = { ... }
		if not Validate.args(args, count, options.argTypes, Network.MaxStringLength) then
			return
		end
		handler(player, args)
	end)
end

return Net
