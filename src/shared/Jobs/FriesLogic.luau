--!strict
-- Minijuego "Papas a la bolsa" (FastFood), lógica pura: el servidor genera la secuencia, valida cada
-- atrapada reportada y calcula la precisión y el pago. La usan el servidor, el cliente (solo para
-- dibujar) y los tests.

export type FriesConfig = typeof(require(game.ReplicatedStorage.Shared.Config.Jobs).FastFood)

export type Fry = {
	lane: number,
	-- Segundos desde el inicio de la sesión en que aparece arriba.
	appearAt: number,
	burnt: boolean,
}

export type Score = { good: number, burnt: number, total: number, accuracy: number }

local FriesLogic = {}

-- Protocolo del minijuego sobre el framework (tipo "Fries"); lo comparten servidor y cliente.
FriesLogic.Type = "Fries"
FriesLogic.Actions = { Catch = "Catch" }
FriesLogic.Events = { Result = "Result" }

-- `random()` devuelve [0, 1). El servidor pasa su propio Random; los tests, uno fijo.
function FriesLogic.generate(config: FriesConfig, random: () -> number): { Fry }
	local fries: { Fry } = {}
	local t = config.SpawnInterval
	for _ = 1, config.Fries do
		table.insert(fries, {
			lane = 1 + math.floor(random() * config.Lanes),
			appearAt = t,
			burnt = random() < config.BurntChance,
		})
		t += config.SpawnInterval + (random() * 2 - 1) * config.SpawnJitter
	end
	-- Al menos una papa buena: un turno sin nada que atrapar no tiene sentido.
	local anyGood = false
	for _, fry in fries do
		anyGood = anyGood or not fry.burnt
	end
	if not anyGood and #fries > 0 then
		fries[1].burnt = false
	end
	return fries
end

function FriesLogic.arrival(fry: Fry, config: FriesConfig): number
	return fry.appearAt + config.FallTime
end

-- Duración total del turno (s): hasta que cae la última papa, más un margen.
function FriesLogic.duration(fries: { Fry }, config: FriesConfig): number
	local last = 0
	for _, fry in fries do
		last = math.max(last, FriesLogic.arrival(fry, config))
	end
	return last + config.EndGrace
end

-- ¿Es válida una atrapada? `reported` = t del cliente; `serverElapsed` = tiempo medido en servidor al
-- recibirla. El servidor debe recibirla dentro de la ventana de llegada (ni "del futuro" ni tarde,
-- con la tolerancia de latencia), `reported` debe caer en esa ventana y no puede alejarse del reloj
-- del servidor más de MaxReportLag. Así no se pueden mandar todas las atrapadas de golpe.
function FriesLogic.validCatch(
	fry: Fry,
	reported: number,
	serverElapsed: number,
	config: FriesConfig,
	latency: number
): boolean
	local arrival = FriesLogic.arrival(fry, config)
	local window = config.CatchWindow + latency
	if serverElapsed < arrival - window or serverElapsed > arrival + window + latency then
		return false
	end
	if math.abs(serverElapsed - reported) > config.MaxReportLag then
		return false
	end
	return math.abs(reported - arrival) <= window
end

-- Precisión = (buenas atrapadas − quemadas atrapadas) / buenas totales, entre 0 y 1.
function FriesLogic.score(fries: { Fry }, caught: { [number]: boolean }): Score
	local good, burnt, total = 0, 0, 0
	for index, fry in fries do
		if not fry.burnt then
			total += 1
		end
		if caught[index] then
			if fry.burnt then
				burnt += 1
			else
				good += 1
			end
		end
	end
	local accuracy = if total > 0 then math.clamp((good - burnt) / total, 0, 1) else 0
	return { good = good, burnt = burnt, total = total, accuracy = accuracy }
end

-- Pago del turno = base × precisión, o 0 si no llega a la precisión mínima.
function FriesLogic.pay(base: number, accuracy: number, minAccuracy: number): number
	if accuracy < minAccuracy then
		return 0
	end
	return math.floor(base * accuracy)
end

return FriesLogic
