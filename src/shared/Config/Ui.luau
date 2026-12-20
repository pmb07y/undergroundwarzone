--!strict
-- Parámetros de interfaz. La Fase 8 añade aquí el tema (colores, fuentes, radios).

local Ui = {
	-- Segundos que se muestra cada aviso.
	NotificationSeconds = 5,
	-- Resaltado de los objetivos de trabajo asignados (Highlight local).
	JobHighlight = { fillTransparency = 0.5 },
	-- Catálogo de la tienda (UI mínima; la Fase 8 le da estilo).
	Shop = {
		displayOrder = 4,
		-- Panel (escala de pantalla y tope en px), alto de fila y de las pestañas (px).
		panelSize = { x = 0.46, y = 0.64 },
		maxSize = { x = 620, y = 640 },
		rowHeight = 64,
		tabHeight = 40,
		-- Ancho (escala de la fila) del botón de cada artículo y de la columna de texto.
		buttonWidth = 0.3,
		textWidth = 0.64,
		-- Alto del nombre en la fila (escala) y ancho del botón cerrar (escala del panel).
		nameHeight = 0.5,
		closeWidth = 0.25,
		-- Se cierra solo al alejarse más de esto (studs) de todos los mostradores.
		closeDistance = 26,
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
	-- Botón Reiniciar de Roblox redirigido a "volver al estudio": reintentos de SetCore.
	Rescue = { setCoreAttempts = 20, setCoreRetrySeconds = 1 },
	-- Paneles de los minijuegos: por encima del HUD, los paneles y la tienda (Fase 8).
	MinigameDisplayOrder = 6,
	-- Notificaciones (Fase 8): px y segundos.
	Toasts = {
		displayOrder = 7,
		margin = 12,
		width = 320,
		gap = 6,
		lineGap = 2,
		max = 4,
		fadeSeconds = 0.4,
	},
	-- Ventanas (estudio, trabajo, mapa): escala de pantalla y tope en px.
	Window = {
		displayOrder = 3,
		width = 0.42,
		height = 0.6,
		maxWidth = 560,
		maxHeight = 620,
		scrollBar = 6,
		-- Ancho del botón "Cerrar" respecto a su alto.
		closeWidthRatio = 2.4,
	},
	-- Panel de trabajo (abajo a la derecha, encima del minimapa): px.
	JobPanel = {
		displayOrder = 2,
		margin = 12,
		-- Centro vertical (escala de pantalla): encima del minimapa, sin salirse en móvil.
		verticalPosition = 0.45,
		width = 300,
	},
	-- Minimapa (abajo a la derecha): ancho en px; el alto sigue la proporción del suelo del mapa.
	Minimap = {
		displayOrder = 1,
		margin = 12,
		width = 300,
		touchWidth = 200,
		touchBottomMargin = 170,
		-- Tamaño del punto del jugador (studs del mapa) y su radio (px).
		dotStuds = 14,
		dotRadius = 99,
		-- Margen extra (px) de las etiquetas sobre su solar.
		labelExtra = 40,
		updateSeconds = 0.25,
	},
	-- Pantalla de reseteo.
	ResetScreen = {
		displayOrder = 10,
		width = 460,
		shadeTransparency = 0.25,
	},
	-- Menú en fila abajo en el centro: px.
	Menu = {
		displayOrder = 1,
		margin = 12,
		buttonWidth = 130,
	},
	-- HUD (Fase 8): offsets en px.
	Hud = {
		displayOrder = 1,
		margin = 12,
		gap = 4,
		statsWidth = 260,
		zoneWidth = 220,
		zoneHeight = 36,
		warningWidth = 520,
		bigText = 22,
		tickSeconds = 0.5,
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
