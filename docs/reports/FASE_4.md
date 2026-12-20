# Fase 4 — Trabajos

## Qué se hizo
- **Mapa** (`MapBuilder/JobSites.luau`, `Park.luau`, `Houses.luau`, `LotParts.luau`): los 4 locales sobre sus solares verdes. Cada uno tiene una `JobZone` invisible que cubre todo el solar (zona segura) y un bloque verde de neón para fichar (`JobClockIn`).
  - **Comida rápida**: restaurante con frente de cristal, mostrador, cocina y la estación de papas (`FriesStation`).
  - **Obra**: valla con puerta, 2 puntos de recogida con pilas de tablones, 2 puntos de entrega a más de 40 studs y un andamio.
  - **Jardinería**: parque con 12 parches de césped, árboles y bancos.
  - **Limpieza**: 3 casas en `Map.Houses` con 8 manchas posibles cada una.
  - `JobSiteLayout` (puro, con tests) valida el layout antes de construir y estima las Parts. El contrato comprueba que todo está dentro de su zona.
- **`JobService`**:
  - Fichaje con ProximityPrompt y un solo trabajo a la vez. Volver a usar el bloque ficha la salida.
  - Fichaje de salida automático a los 10 s fuera de la zona, al morir o al salir del juego.
  - Validación común de tareas (turno, distancia y cooldown global) y pago con el tope por hora de cada trabajo (`Job:<JobId>`).
  - Envía al cliente qué objetivo resaltar.
- **`ZoneService`** (mínimo, adelantado de la Fase 6): atributo `InSafeZone` en parcelas, locales de trabajo y zonas seguras.
- **Trabajos** (`src/server/Jobs`):
  - **Papas a la bolsa**: minijuego del framework. El servidor genera las papas, valida cada atrapada con su propio reloj y paga según la precisión. Las quemadas restan y por debajo del 40 % no se cobra.
  - **Obra**: recoger y entregar en el punto asignado. Se exige un tiempo mínimo de trayecto y se muestrea la posición contra teletransportes. El material se pierde al morir, al salir de la zona o al fichar la salida.
  - **Jardinería**: un parche asignado por jugador, que se corta manteniendo pulsado (medido en el servidor) y vuelve a crecer en 60–90 s.
  - **Limpieza**: una casa por jugador con 5 manchas, 120 s y un bonus por completarla. Cada casa tiene cooldown.
- **Cliente**:
  - `JobController` resalta el objetivo asignado.
  - UI de las papas: bolsa movible con A/D, flechas, mando o tocando un carril. La bolsa se aplasta al atrapar y las papas falladas rebotan.

## Verificación
- stylua, selene y luau-lsp (modo estricto): sin errores.
- Tests de lune: 122/122. Cubren:
  - Ventanas de las papas, incluidas las atrapadas «del futuro» y las tardías.
  - Pulsaciones, también el exploit de soltar y disparar después.
  - Pagos de las casas, topes por trabajo y duración de las tareas.
  - Validación del layout y presupuesto de Parts.
- Simulación de balance: todo en OK.
- `rojo build`: correcto.
- **Revisión independiente:** sin fallos críticos. De sus 28 puntos se corrigió todo salvo lo indicado en «Riesgos». Lo principal:
  - Las atrapadas de papas tardías o en lote ya se rechazan.
  - Las pulsaciones soltadas ya no valen.
  - Se eliminó la fuga de memoria de las pulsaciones.
  - El material se pierde al salir de la zona y se añadió el muestreo anti-teletransporte.
  - Se añadió el atributo `InSafeZone`.
  - El contrato respeta los modelos manuales y las casas se generan aparte.
  - La UI muestra el pago real tras el tope.
  - Se quitaron números mágicos y literales de protocolo, y se pusieron textos por defecto.
  - El cartel de los locales ya dice «Ficha en el bloque verde».
  - Más comprobaciones de layout y el presupuesto se comprueba antes de construir.
  - Balance de las papas ajustado (D-052).

## Riesgos
- El protocolo de las papas envía toda la secuencia al cliente. Un bot que juegue en tiempo real puede sacar el 100 %, pero solo durante el turno y con el tope por hora (D-044).
- Los topes por hora viven en memoria del servidor (D-034).
- El cooldown de las papas está en `Config/Minigames` y no en `Config/Jobs`, porque lo aplica el framework (D-044).

## Decisiones
D-044 a D-053 en `docs/DECISIONS.md`.

## Qué debe probar el Tester
La sección «Fase 4» de `docs/QA.md`: el aspecto de los locales, el fichaje y la salida automática, los 4 trabajos, los avisos («no es tu tarea», «demasiado rápido», tope por hora), `InSafeZone` y dos jugadores en limpieza.
