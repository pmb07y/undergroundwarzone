--!strict
-- Limpieza agrupada: se entregan tareas y se limpian todas de una vez (al salir el jugador, fin de sesión...).

export type CleanupTask = (() -> ()) | Instance | RBXScriptConnection

export type Maid = {
	give: (cleanupTask: CleanupTask) -> (),
	clean: () -> (),
}

local Maid = {}

local function runTask(cleanupTask: CleanupTask)
	if typeof(cleanupTask) == "function" then
		cleanupTask()
	elseif typeof(cleanupTask) == "RBXScriptConnection" then
		cleanupTask:Disconnect()
	elseif typeof(cleanupTask) == "Instance" then
		cleanupTask:Destroy()
	end
end

function Maid.new(): Maid
	local tasks: { CleanupTask } = {}

	local function give(cleanupTask: CleanupTask)
		table.insert(tasks, cleanupTask)
	end

	local function clean()
		-- Se vacía antes de ejecutar para que una tarea que vuelva a dar otra no cree un bucle.
		local pending = tasks
		tasks = {}
		for index = #pending, 1, -1 do
			runTask(pending[index])
		end
	end

	return { give = give, clean = clean }
end

return Maid
