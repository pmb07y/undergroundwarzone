--!strict
-- Parámetros de interfaz. La Fase 8 añade aquí el tema (colores, fuentes, radios).

local Ui = {
	-- Segundos que se muestra cada aviso.
	NotificationSeconds = 5,
	-- Resaltado de los objetivos de trabajo asignados (Highlight local).
	JobHighlight = { fillTransparency = 0.5 },
	-- Minijuego de las papas (FastFood).
	Fries = {
		-- Tamaño del panel (escala de pantalla) y de bolsa y papas (escala del panel).
		panelSize = { x = 0.5, y = 0.7 },
		bagSize = { x = 0.22, y = 0.14 },
		frySize = { x = 0.06, y = 0.12 },
		panelColor = { r = 30, g = 20, b = 40 },
		laneColor = { r = 50, g = 36, b = 64 },
		bagColor = { r = 200, g = 40, b = 40 },
		fryColor = { r = 255, g = 210, b = 60 },
		burntColor = { r = 70, g = 40, b = 20 },
		textColor = { r = 255, g = 255, b = 255 },
		-- Animaciones (s): aplastado de la bolsa al atrapar y rebote de las papas falladas.
		squashTime = 0.12,
		squashScale = { x = 1.3, y = 0.7 },
		-- Alto de la cabecera (título + ayuda) en escala del panel y parte que ocupa el título.
		headerHeight = 0.13,
		titleShare = 0.6,
		-- Transparencia de los carriles (pares / impares) para distinguirlos.
		laneTransparency = { even = 0.3, odd = 0.6 },
		-- Giro (grados) de una papa fallada al rebotar.
		bounceRotation = 90,
		-- Cartel del resultado (escala de pantalla).
		resultPosition = { x = 0.25, y = 0.4 },
		resultSize = { x = 0.5, y = 0.2 },
		bounceTime = 0.4,
		-- Segundos que se ve el resultado antes de cerrar.
		resultSeconds = 2.5,
		-- Margen (s) tras la duración del turno para cerrar la UI si el servidor no responde.
		safetyCloseSeconds = 5,
	},
}

return Ui
