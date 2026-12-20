--!strict
-- Economía general. Los valores iniciales (dinero, fama, rango) están en Config/Data.Defaults.

local Economy = {
	CurrencyName = "Dinero",
	-- Tope de saldo: evita desbordes y valores absurdos por bugs.
	MaxMoney = 1_000_000_000,
	MaxFame = 1_000_000_000,
	-- Topes de ingresos por hora por fuente (prefijo del reason antes de ":"), contra granjas.
	-- Los trabajos tienen además su propio tope en Config/Jobs (HourlyCap).
	HourlyCaps = {
		Job = 16000,
		Minigame = 6000,
		Admin = math.huge,
		Passive = math.huge,
	} :: { [string]: number },
	-- Tope de fama por hora por fuente.
	FameHourlyCaps = {
		Job = 400,
		Minigame = 1600,
		Admin = math.huge,
	} :: { [string]: number },
	-- Fuente desconocida: tope prudente para que un bug no regale dinero sin límite.
	DefaultHourlyCap = 2000,
	DefaultFameHourlyCap = 200,
	-- Registrar movimientos en AnalyticsService (economía) para detectar anomalías.
	LogAnalytics = true,
	-- Movimientos de dinero por encima de esto se avisan en Output del servidor.
	LargeTransactionWarning = 20000,
	-- Ganancias de fama por encima de esto se avisan en Output del servidor.
	LargeFameWarning = 500,
	-- Ventana deslizante de los topes por hora y su resolución (s).
	CapWindowSeconds = 3600,
	CapBucketSeconds = 60,
}

return Economy
