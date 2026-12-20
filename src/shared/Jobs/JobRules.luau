--!strict
-- Reglas puras comunes a los trabajos: tiempo mínimo de trayecto, pulsaciones mantenidas, elección
-- aleatoria de objetivos y pago de casas. Las usan los módulos de src/server/Jobs y los tests.

local JobRules = {}

-- Tiempo mínimo (s) para recorrer `distance` a WalkSpeed × factor: menos que esto es un teletransporte.
function JobRules.minTravelTime(distance: number, walkSpeed: number, speedFactor: number): number
	if walkSpeed <= 0 or speedFactor <= 0 then
		return math.huge
	end
	return distance / (walkSpeed * speedFactor)
end

-- ¿Se mantuvo pulsado el tiempo pedido? `began` = PromptButtonHoldBegan, `ended` = Triggered (servidor).
-- `releasedAt` = PromptButtonHoldEnded de esa misma pulsación, si llegó: soltar y disparar Triggered
-- mucho después (exploit) no vale; si se suelta justo al completar (orden de eventos), sí.
function JobRules.validHold(
	began: number?,
	ended: number,
	required: number,
	tolerance: number,
	releasedAt: number?
): boolean
	if not began then
		return false
	end
	if releasedAt and releasedAt >= began and ended - releasedAt > tolerance then
		return false
	end
	return ended - began >= required - tolerance
end

-- Elige `count` índices distintos de 1..total (orden aleatorio). `random()` devuelve [0, 1).
function JobRules.pickDistinct(total: number, count: number, random: () -> number): { number }
	local pool: { number } = {}
	for index = 1, total do
		table.insert(pool, index)
	end
	-- Fisher-Yates parcial.
	local picked: { number } = {}
	for step = 1, math.min(count, total) do
		local index = step + math.floor(random() * (total - step + 1))
		pool[step], pool[index] = pool[index], pool[step]
		table.insert(picked, pool[step])
	end
	return picked
end

-- Pago de una casa: manchas hechas × pago por mancha, más el bonus solo si se completó a tiempo.
function JobRules.housePay(
	spotsDone: number,
	spotsTotal: number,
	inTime: boolean,
	spotPay: number,
	bonus: number
): number
	local pay = spotsDone * spotPay
	if spotsDone >= spotsTotal and inTime then
		pay += bonus
	end
	return pay
end

return JobRules
