--!strict
-- Textos visibles en español. Los IDs internos siguen en inglés.

local Texts = {
	Map = {
		CityName = "UNDERGROUND",
		CitySubtitle = "Zona de encuentro",
		PlotLot = "PARCELA %d",
		ComingSoon = "Próximamente",
		ShopLot = "TIENDA",
		StreetPvp = "CALLE · PvP",
		SafeZone = "ZONA SEGURA",
		JobLots = {
			FastFood = "COMIDA RÁPIDA",
			Construction = "OBRA",
			Gardening = "JARDINERÍA",
			HouseCleaning = "LIMPIEZA DE CASAS",
		} :: { [string]: string },
	},
}

return Texts
