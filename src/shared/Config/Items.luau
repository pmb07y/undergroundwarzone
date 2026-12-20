--!strict
-- Consumibles del inventario. ID interno en inglés; lo visible sale de DisplayName/Description
-- (D-016 / D-026: el nombre del Double Cup lo decide el equipo).

export type ItemInfo = {
	DisplayName: string,
	Description: string,
	-- Máximo que se puede tener a la vez en el inventario.
	MaxStack: number,
}

local Items: { [string]: ItemInfo } = {
	DoubleCup = {
		DisplayName = "Bebida Morada",
		Description = "Una carga para servir en una barra. Bien servida, da un extra de fama al mezclar en el estudio.",
		MaxStack = 5,
	},
}

return Items
