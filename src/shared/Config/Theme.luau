--!strict
-- Estilo común de toda la UI (Fase 8): colores, fuentes, radios, márgenes y escalas en un solo sitio.
-- Colores como { r, g, b } (0–255); fuentes por nombre de Enum.Font.

export type RGB = { r: number, g: number, b: number }

local function rgb(r: number, g: number, b: number): RGB
	return { r = r, g = g, b = b }
end

local Theme = {
	Colors = {
		Background = rgb(18, 14, 26),
		Panel = rgb(28, 22, 40),
		PanelAlt = rgb(40, 32, 56),
		Stroke = rgb(110, 60, 180),
		Text = rgb(255, 255, 255),
		Muted = rgb(180, 170, 200),
		Accent = rgb(170, 60, 255),
		AccentDark = rgb(90, 30, 140),
		Money = rgb(110, 230, 140),
		Fame = rgb(255, 200, 80),
		Safe = rgb(70, 220, 120),
		Danger = rgb(255, 70, 70),
		Warning = rgb(255, 190, 60),
		Disabled = rgb(70, 64, 80),
		-- Notificaciones por tipo.
		Info = rgb(90, 140, 255),
		Success = rgb(70, 200, 110),
	} :: { [string]: RGB },
	Fonts = {
		Title = "GothamBlack",
		Body = "GothamBold",
		Light = "Gotham",
	},
	-- Radio de las esquinas (px) y grosor del borde.
	CornerRadius = 10,
	StrokeThickness = 2,
	StrokeTransparency = 0.3,
	PanelTransparency = 0.08,
	-- Márgenes internos (px).
	Padding = 8,
	-- Alto de una línea de texto en paneles (px) y de un botón.
	LineHeight = 24,
	ButtonHeight = 40,
	-- En pantallas táctiles todo lo pulsable se multiplica por esto.
	TouchScale = 1.4,
	-- Tamaños de texto (px) cuando no se usa TextScaled.
	TextSize = { Small = 14, Body = 18, Title = 24, Huge = 40 },
}

return Theme
