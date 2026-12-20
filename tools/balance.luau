--!strict
-- Simulación de balance: lune run tools/balance            → escribe docs/BALANCE.md
--                         lune run tools/balance -- --check → solo comprueba (CI); sale con 1 si falla algo.

local fs = require("@lune/fs")
local process = require("@lune/process")

local BalanceSim = require("./BalanceSim")
local Targets = require("./BalanceTargets")

local configs: BalanceSim.Configs = {
	economy = require("../src/shared/Config/Economy"),
	data = require("../src/shared/Config/Data"),
	ranks = require("../src/shared/Config/Ranks"),
	gpus = require("../src/shared/Config/Gpus"),
	jobs = require("../src/shared/Config/Jobs"),
	minigames = require("../src/shared/Config/Minigames"),
}

local PassiveMath = require("../src/shared/Economy/PassiveMath")

local result = BalanceSim.run(configs, Targets.SimulatedMinutes)
local checks = BalanceSim.checks(configs, result, Targets)

local function hours(minutes: number?): string
	return if minutes then string.format("%.2f h", minutes / 60) else "—"
end

local lines = {
	"# Balance",
	"",
	"Generado por `lune run tools/balance` a partir de `src/shared/Config/*`. No editar a mano.",
	"",
	"## Jugador modelo",
	"",
	"- Trabaja en los trabajos (media de los 4) y hace una mezcla cada vez que el cooldown lo permite.",
	string.format(
		"- Trabajos: %.1f de dinero/min y %.2f de fama/min. Mezclas: %.0f de fama/h.",
		result.jobMoneyPerMinute,
		result.jobFamePerMinute,
		result.mixFamePerHour
	),
	"- Compra GPUs: llena slots libres con la mejor que permite su rango (o la más barata si le falta una",
	"  para el siguiente rango) y, con el rack lleno, sustituye la peor por la mejor.",
	"- Mantenimiento cada minuto: primero con los pasivos y después con el saldo; si no llega, GPUs en pausa.",
	"- Sin bebida (buff), sin ropa y sin mejoras del estudio: es el ritmo base.",
	"",
	"## Tiempo estimado por rango",
	"",
	"| Rango | Nombre | Fama | GPUs | Tiempo |",
	"|---|---|---|---|---|",
}
for rank, info in configs.ranks.List do
	table.insert(
		lines,
		`| {rank} | {info.name} | {info.fameRequired} | {info.gpusRequired} | {hours(result.rankAt[rank])} |`
	)
end
table.insert(lines, "")
table.insert(lines, `Primera GPU: {hours(result.firstGpuAt)}. Minutos con GPUs en pausa: {result.pausedMinutes}.`)
table.insert(lines, "")
table.insert(lines, "## Pasivos por rango (mejor set posible)")
table.insert(lines, "")
table.insert(lines, "| Rango | Slots | Regalías/min | GPUs/min | Mantenimiento/min | Neto/min |")
table.insert(lines, "|---|---|---|---|---|---|")
for rank, info in configs.ranks.List do
	local breakdown = PassiveMath.perMinute(
		PassiveMath.bestSetForRank(rank, configs.ranks, configs.gpus),
		rank,
		configs.ranks,
		configs.gpus
	)
	table.insert(
		lines,
		string.format(
			"| %d | %d | %.1f | %.1f | %.1f | %.1f |",
			rank,
			info.gpuSlots,
			breakdown.royalties,
			breakdown.gpuIncome,
			breakdown.maintenance,
			breakdown.net
		)
	)
end
table.insert(lines, "")
table.insert(lines, "## Escenarios con menos mezcla (informativo)")
table.insert(lines, "")
table.insert(lines, "La mezcla (Fase 7) es la fuente principal de fama. Si el jugador mezcla menos, tarda más:")
table.insert(lines, "")
table.insert(lines, "| Mezclas hechas | Rango 3 | Rango 4 | Rango 5 |")
table.insert(lines, "|---|---|---|---|")
table.insert(lines, `| 100 % | {hours(result.rankAt[3])} | {hours(result.rankAt[4])} | {hours(result.rankAt[5])} |`)
for _, share in Targets.MixShares do
	local scenario = BalanceSim.run(configs, Targets.SimulatedMinutes, share)
	table.insert(
		lines,
		`| {share * 100} % | {hours(scenario.rankAt[3])} | {hours(scenario.rankAt[4])} | {hours(scenario.rankAt[5])} |`
	)
end
table.insert(lines, "")
do
	-- Aporte de la mezcla (Fase 7): lo que la simulación no modela (buff de bebida y bonificación pasiva).
	local mixing = configs.minigames.Mixing
	local best = 1
	for _, cupResult in configs.minigames.DoubleCup.Results do
		best = math.max(best, cupResult.multiplier)
	end
	table.insert(lines, "## Aporte de la mezcla (Fase 7)")
	table.insert(lines, "")
	table.insert(
		lines,
		`- Fama por mezcla = {mixing.BaseFame} × calidad / 100; la simulación supone calidad {mixing.EstimatedQuality} y una mezcla cada {mixing.Cooldown // 60} min + {mixing.EstimatedDurationSeconds} s (tope: {mixing.MaxRewardedPerHour} recompensadas/h).`
	)
	table.insert(
		lines,
		`- La bebida multiplica esa fama hasta ×{best} (no simulado: acorta las subidas de rango si el jugador la compra), siempre bajo el tope de fama por hora de Config/Economy.`
	)
	table.insert(
		lines,
		`- Calidad ≥ {mixing.PassiveBonusQuality}: ingresos pasivos +{math.round(mixing.PassiveBonus * 100)} % durante {mixing.PassiveBonusMinutes} min. Las comprobaciones de mantenimiento ya usan el mejor set con ese +{math.round(
			mixing.PassiveBonus * 100
		)} %: en el endgame (rango 5) amplía el margen sobre el mantenimiento, pero no permite vivir solo de pasivos en rangos bajos.`
	)
	table.insert(lines, "")
end
table.insert(lines, "## Comprobaciones")
table.insert(lines, "")
table.insert(lines, "| Comprobación | Resultado | Detalle |")
table.insert(lines, "|---|---|---|")
local failed = 0
for _, check in checks do
	if not check.ok then
		failed += 1
	end
	table.insert(lines, `| {check.name} | {if check.ok then "OK" else "FALLA"} | {check.detail} |`)
end
table.insert(lines, "")
table.insert(lines, "## Evolución (cada 2 h)")
table.insert(lines, "")
table.insert(lines, "| Hora | Rango | Fama | Dinero | GPUs | Neto pasivo/min |")
table.insert(lines, "|---|---|---|---|---|---|")
for _, point in result.timeline do
	if point.minute % 120 == 0 then
		table.insert(
			lines,
			string.format(
				"| %d | %d | %d | %d | %d | %.1f |",
				point.minute // 60,
				point.rank,
				point.fame,
				point.money,
				point.gpus,
				point.net
			)
		)
	end
end
table.insert(lines, "")

local report = table.concat(lines, "\n")
local checkOnly = table.find(process.args, "--check") ~= nil
if not checkOnly then
	fs.writeFile("docs/BALANCE.md", report)
end
for _, check in checks do
	print(`{if check.ok then "ok   " else "FALLA"} {check.name}: {check.detail}`)
end
process.exit(if failed > 0 then 1 else 0)
