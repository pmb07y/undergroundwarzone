--!strict
-- Simulación de progresión minuto a minuto (pura, la usan tools/balance.luau y los tests).
-- Jugador modelo: trabaja en los trabajos y hace una mezcla cada vez que el cooldown lo permite;
-- compra GPUs con una política sencilla (llenar slots, luego sustituir la peor por la mejor).

local IncomeLedger = require("../src/shared/Economy/IncomeLedger")
local RankRules = require("../src/shared/Economy/RankRules")
local PassiveMath = require("../src/shared/Economy/PassiveMath")

export type Configs = {
	economy: any,
	data: any,
	ranks: any,
	gpus: any,
	jobs: any,
	minigames: any,
}

export type Result = {
	minutes: number,
	firstGpuAt: number?,
	rankAt: { [number]: number },
	moneyAtEnd: number,
	gpusAtEnd: { PassiveMath.GpuEntry },
	pausedMinutes: number,
	jobMoneyPerMinute: number,
	jobFamePerMinute: number,
	mixFamePerHour: number,
	timeline: { { minute: number, rank: number, fame: number, money: number, gpus: number, net: number } },
}

local BalanceSim = {}

-- Ritmo medio de los trabajos (dinero y fama por minuto), respetando el tope por hora de cada uno.
function BalanceSim.jobRates(jobs: any): (number, number)
	local money, fame, count = 0, 0, 0
	for _, id in jobs.Ids do
		local job = jobs.Balance[id]
		local perMinute = 60 / job.estimatedTaskSeconds
		money += math.min(job.payPerTask * job.expectedEfficiency * perMinute, job.hourlyCap / 60)
		fame += job.famePerTask * perMinute
		count += 1
	end
	return money / count, fame / count
end

local function gpuType(gpus: any, id: string): any
	for _, info in gpus.Types do
		if info.id == id then
			return info
		end
	end
	return nil
end

-- GPU con mejor neto que permite el rango.
local function bestType(rank: number, ranks: any, gpus: any): any
	local mult = ranks.List[rank].gpuOutputMultiplier
	local best, bestNet = nil, -math.huge
	for _, info in gpus.Types do
		local net = info.incomePerMinute * mult - info.upkeepPerMinute
		if info.minRank <= rank and net > bestNet then
			best, bestNet = info, net
		end
	end
	return best
end

local function cheapestType(rank: number, gpus: any): any
	local cheapest = nil
	for _, info in gpus.Types do
		if info.minRank <= rank and (not cheapest or info.price < cheapest.price) then
			cheapest = info
		end
	end
	return cheapest
end

local function freeSlot(entries: { PassiveMath.GpuEntry }, slots: number): number?
	for slot = 1, slots do
		local used = false
		for _, entry in entries do
			if entry.slot == slot then
				used = true
			end
		end
		if not used then
			return slot
		end
	end
	return nil
end

local function buyPolicy(state: any, configs: Configs)
	local ranks, gpus = configs.ranks, configs.gpus
	local rankInfo = ranks.List[state.rank]
	local nextInfo = ranks.List[state.rank + 1]
	local best = bestType(state.rank, ranks, gpus)
	local slot = freeSlot(state.gpus, rankInfo.gpuSlots)
	if slot then
		-- Con slot libre: la mejor si se puede; si falta una GPU para el siguiente rango, la más barata.
		local needMore = nextInfo and #state.gpus < nextInfo.gpusRequired
		local choice = if state.money >= best.price then best else nil
		if not choice and needMore then
			local cheap = cheapestType(state.rank, gpus)
			if cheap and state.money >= cheap.price then
				choice = cheap
			end
		end
		if choice then
			state.money -= choice.price
			table.insert(state.gpus, { gpuType = choice.id, slot = slot })
			return true
		end
		return false
	end
	-- Rack lleno: sustituir la GPU de menor neto por la mejor (la vieja no se reembolsa).
	local worstIndex, worstNet = nil, math.huge
	for index, entry in state.gpus do
		local info = gpuType(gpus, entry.gpuType)
		local net = info.incomePerMinute * rankInfo.gpuOutputMultiplier - info.upkeepPerMinute
		if net < worstNet then
			worstIndex, worstNet = index, net
		end
	end
	local bestNet = best.incomePerMinute * rankInfo.gpuOutputMultiplier - best.upkeepPerMinute
	if worstIndex and bestNet > worstNet and state.money >= best.price then
		state.money -= best.price
		state.gpus[worstIndex].gpuType = best.id
		return true
	end
	return false
end

-- `mixShare`: fracción de las mezclas posibles que hace el jugador (1 = todas, 0 = ninguna).
function BalanceSim.run(configs: Configs, maxMinutes: number, mixShare: number?): Result
	local share = mixShare or 1
	local jobMoney, jobFame = BalanceSim.jobRates(configs.jobs)
	local mixing = configs.minigames.Mixing
	local mixFame = mixing.BaseFame * mixing.EstimatedQuality / 100
	local mixMinutes = math.max(1, math.ceil(mixing.EstimatedDurationSeconds / 60))
	-- Mezclar menos equivale a un cooldown más largo.
	local cooldownMinutes = if share > 0 then math.ceil(mixing.Cooldown / 60 / share) else math.huge
	local economy = configs.economy
	local moneyLedger = IncomeLedger.new(economy.CapWindowSeconds, economy.CapBucketSeconds)
	local fameLedger = IncomeLedger.new(economy.CapWindowSeconds, economy.CapBucketSeconds)
	local function capped(ledger: any, caps: any, default: number, source: string, amount: number, now: number): number
		return IncomeLedger.grant(ledger, source, amount, caps[source] or default, now)
	end

	local state = {
		money = configs.data.Defaults.money,
		fame = configs.data.Defaults.fame,
		rank = configs.data.Defaults.rank,
		gpus = {} :: { PassiveMath.GpuEntry },
	}
	local result: Result = {
		minutes = maxMinutes,
		firstGpuAt = nil,
		rankAt = { [state.rank] = 0 },
		moneyAtEnd = 0,
		gpusAtEnd = {},
		pausedMinutes = 0,
		jobMoneyPerMinute = jobMoney,
		jobFamePerMinute = jobFame,
		mixFamePerHour = 0,
		timeline = {},
	}
	local mixBusy, mixCooldown, mixFameTotal = 0, 0, 0

	for minute = 1, maxMinutes do
		-- Los topes por hora de Config/Economy se aplican igual que en el juego.
		local now = minute * 60
		if mixBusy > 0 then
			mixBusy -= 1
		elseif mixCooldown <= 0 then
			local granted =
				capped(fameLedger, economy.FameHourlyCaps, economy.DefaultFameHourlyCap, "Minigame", mixFame, now)
			state.fame += granted
			mixFameTotal += granted
			mixBusy = mixMinutes - 1
			mixCooldown = cooldownMinutes + mixMinutes
		else
			state.money += capped(moneyLedger, economy.HourlyCaps, economy.DefaultHourlyCap, "Job", jobMoney, now)
			state.fame += capped(fameLedger, economy.FameHourlyCaps, economy.DefaultFameHourlyCap, "Job", jobFame, now)
		end
		mixCooldown -= 1

		-- Mantenimiento: primero con los pasivos, después con el saldo; si no llega, GPUs en pausa.
		local breakdown = PassiveMath.perMinute(state.gpus, state.rank, configs.ranks, configs.gpus)
		if state.money + breakdown.net >= 0 then
			state.money += breakdown.net
		else
			local paused = PassiveMath.perMinute(state.gpus, state.rank, configs.ranks, configs.gpus, 0, true)
			state.money = math.max(0, state.money + paused.net)
			result.pausedMinutes += 1
		end

		while buyPolicy(state, configs) do
			if not result.firstGpuAt then
				result.firstGpuAt = minute
			end
		end

		local newRank = RankRules.next(state.rank, state.fame, #state.gpus, configs.ranks)
		for rank = state.rank + 1, newRank do
			result.rankAt[rank] = minute
		end
		state.rank = newRank

		if minute % 30 == 0 then
			table.insert(result.timeline, {
				minute = minute,
				rank = state.rank,
				fame = math.floor(state.fame),
				money = math.floor(state.money),
				gpus = #state.gpus,
				net = breakdown.net,
			})
		end
	end
	result.moneyAtEnd = state.money
	result.gpusAtEnd = state.gpus
	result.mixFamePerHour = mixFameTotal / (maxMinutes / 60)
	return result
end

export type Check = { name: string, ok: boolean, detail: string }

-- Comprobaciones de los objetivos de balance. `targets` en minutos.
function BalanceSim.checks(configs: Configs, result: Result, targets: any): { Check }
	local checks: { Check } = {}
	local function add(name: string, ok: boolean, detail: string)
		table.insert(checks, { name = name, ok = ok, detail = detail })
	end
	local function within(value: number?, range: { number }): boolean
		return value ~= nil and value >= range[1] and value <= range[2]
	end
	local function fmt(value: number?): string
		return if value then string.format("%.1f h (%d min)", value / 60, value) else "no se alcanza"
	end

	add(
		"Primera GPU",
		within(result.firstGpuAt, targets.FirstGpu),
		`{fmt(result.firstGpuAt)}; objetivo {targets.FirstGpu[1]}–{targets.FirstGpu[2]} min`
	)
	add(
		"Rango 4",
		within(result.rankAt[4], targets.Rank4),
		`{fmt(result.rankAt[4])}; objetivo {targets.Rank4[1] / 60}–{targets.Rank4[2] / 60} h`
	)
	add(
		"Rango 5",
		within(result.rankAt[5], targets.Rank5),
		`{fmt(result.rankAt[5])}; objetivo {targets.Rank5[1] / 60}–{targets.Rank5[2] / 60} h`
	)
	-- El reseteo devuelve los valores iniciales: recuperar el rango 3 cuesta lo mismo que la primera vez.
	add(
		"Recuperar rango 3 tras reseteo",
		result.rankAt[3] ~= nil and result.rankAt[3] < targets.Rank3AfterReset,
		`{fmt(result.rankAt[3])}; objetivo < {targets.Rank3AfterReset} min`
	)

	local endgameSet = PassiveMath.entriesFromSet(configs.gpus.EndgameTargetSet)
	local endgame = PassiveMath.perMinute(endgameSet, configs.ranks.EndgameRank, configs.ranks, configs.gpus)
	add(
		"Endgame: regalías + GPUs ≥ mantenimiento × 1,2",
		endgame.income >= endgame.maintenance * targets.EndgameMargin,
		string.format(
			"%.1f/min frente a %.1f × %.1f = %.1f/min",
			endgame.income,
			endgame.maintenance,
			targets.EndgameMargin,
			endgame.maintenance * targets.EndgameMargin
		)
	)
	-- Con la bonificación de ingresos máxima (mezcla buena), los rangos 1–3 siguen sin cubrir.
	local maxBonus = configs.minigames.Mixing.PassiveBonus
	for rank = 1, 3 do
		local best = PassiveMath.perMinute(
			PassiveMath.bestSetForRank(rank, configs.ranks, configs.gpus),
			rank,
			configs.ranks,
			configs.gpus,
			maxBonus
		)
		add(
			`Rango {rank}: los pasivos no cubren el mantenimiento`,
			best.income < best.maintenance,
			string.format(
				"mejor set con +%d %%: %.1f/min de ingreso frente a %.1f/min de mantenimiento",
				maxBonus * 100,
				best.income,
				best.maintenance
			)
		)
	end
	-- El rango 4 no debe vivir de rentas: el neto pasivo queda por debajo de una fracción del trabajo.
	local rank4 = PassiveMath.perMinute(
		PassiveMath.bestSetForRank(4, configs.ranks, configs.gpus),
		4,
		configs.ranks,
		configs.gpus,
		maxBonus
	)
	local jobMoney = BalanceSim.jobRates(configs.jobs)
	add(
		"Rango 4: el neto pasivo es menor que una parte del trabajo",
		rank4.net < jobMoney * targets.Rank4PassiveShare,
		string.format(
			"neto %.1f/min frente a %.0f %% de %.1f/min de trabajo = %.1f/min",
			rank4.net,
			targets.Rank4PassiveShare * 100,
			jobMoney,
			jobMoney * targets.Rank4PassiveShare
		)
	)
	return checks
end

return BalanceSim
