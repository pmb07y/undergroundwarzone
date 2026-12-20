--!strict
-- Parámetros de interfaz. La Fase 8 añade aquí el tema (colores, fuentes, radios).

local Ui = {
	-- Segundos que se muestra cada aviso.
	NotificationSeconds = 5,
	-- Resaltado de los objetivos de trabajo asignados (Highlight local).
	JobHighlight = { fillTransparency = 0.5 },
	-- Catálogo de la tienda (UI mínima; la Fase 8 le da estilo).
	Shop = {
		panelSize = { x = 0.42, y = 0.6 },
		rowHeight = 56,
		padding = 8,
		titleHeight = 32,
		-- Anchos (escala): botón de cada fila, botón cerrar y columna de texto; alto del nombre en la fila.
		buttonWidth = 0.28,
		closeWidth = 0.25,
		textWidth = 0.6,
		nameHeight = 0.55,
		panelColor = { r = 22, g = 18, b = 30 },
		rowColor = { r = 40, g = 34, b = 52 },
		buttonColor = { r = 170, g = 60, b = 255 },
		disabledColor = { r = 70, g = 70, b = 80 },
		textColor = { r = 255, g = 255, b = 255 },
		mutedColor = { r = 190, g = 180, b = 210 },
		-- Se cierra solo al alejarse más de esto (studs) del mostrador.
		closeDistance = 20,
		closeCheckSeconds = 1,
	},
	-- Minijuego de servir la bebida.
	DoubleCup = {
		panelSize = { x = 0.22, y = 0.6 },
		panelColor = { r = 22, g = 18, b = 30 },
		cupColor = { r = 60, g = 50, b = 70 },
		liquidColor = { r = 150, g = 60, b = 230 },
		greenColor = { r = 70, g = 220, b = 120 },
		greenTransparency = 0.4,
		buttonColor = { r = 170, g = 60, b = 255 },
		textColor = { r = 255, g = 255, b = 255 },
		-- Cartel de resultado: segundos visible.
		resultSeconds = 2.5,
		-- Posiciones y tamaños (escala del panel; el resultado, de la pantalla).
		layout = {
			textHeight = 0.08,
			cup = { x = 0.3, y = 0.18, w = 0.4, h = 0.62 },
			button = { x = 0.15, y = 0.84, w = 0.7, h = 0.12 },
			result = { x = 0.3, y = 0.4, w = 0.4, h = 0.15 },
			cancel = { w = 0.3, h = 0.07 },
		},
	},
	-- Mezcla con EQ (Fase 7).
	Mixing = {
		panelSize = { x = 0.5, y = 0.62 },
		panelColor = { r = 22, g = 18, b = 30 },
		trackColor = { r = 50, g = 42, b = 62 },
		textColor = { r = 255, g = 255, b = 255 },
		buttonColor = { r = 170, g = 60, b = 255 },
		disabledColor = { r = 70, g = 64, b = 80 },
		qualityColor = { r = 170, g = 60, b = 255 },
		-- Color de la palanquilla por cercanía.
		heatColors = {
			Cold = { r = 230, g = 70, b = 70 },
			Warm = { r = 240, g = 200, b = 60 },
			Hot = { r = 70, g = 220, b = 120 },
		} :: { [string]: { r: number, g: number, b: number } },
		-- Suavizado de la barra de calidad (fracción por segundo hacia el valor recibido).
		qualitySmoothing = 4,
		resultSeconds = 2.5,
		layout = {
			textHeight = 0.07,
			sliders = { x = 0.05, y = 0.2, w = 0.9, h = 0.5 },
			-- Pistas: ancho (fracción de su columna) y alto; palanquilla: ancho (× pista) y alto.
			trackWidth = 0.25,
			trackHeight = 0.88,
			knobWidth = 2.2,
			knobHeight = 0.08,
			-- Nombre de la banda bajo cada pista.
			bandLabelY = 0.9,
			bandLabelHeight = 0.1,
			qualityBar = { x = 0.05, y = 0.76, w = 0.9, h = 0.05 },
			finish = { x = 0.3, y = 0.85, w = 0.4, h = 0.1 },
			cancel = { w = 0.2, h = 0.07 },
			result = { x = 0.3, y = 0.4, w = 0.4, h = 0.15 },
		},
	},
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
