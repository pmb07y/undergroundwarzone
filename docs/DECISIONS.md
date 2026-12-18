# Decisiones

Decisiones tomadas ante ambigüedades del diseño o de la implementación. Cada una se puede cambiar
pidiéndolo en `docs/QA.md` (las que afectan a la sección 2 del diseño, con la etiqueta `Diseño`).

| ID | Fase | Decisión | Motivo |
|---|---|---|---|
| D-001 | 0 | `MapLayoutConfig.luau` vive en `src/shared/Config/` (no en `src/server/MapBuilder/`). | El minimapa de la Fase 8 lo lee desde el cliente. Es un módulo puro (vectores `{x,y,z}`, colores `{r,g,b}`, materiales por nombre) para validarlo con lune. |
| D-002 | 0 | Las rutas reales del mapa son `workspace.Map.<Carpeta>`; donde el diseño dice `workspace.Plots` / `workspace.Houses` se entiende `workspace.Map.Plots` / `workspace.Map.Houses`. | El diseño exige raíz única `workspace.Map`. Documentado en `docs/MAP_CONTRACT.md`. |
| D-003 | 0 | No había código previo de Double Cup en el repo: el framework de minijuegos (`MinigameRemotes` + `SessionManager`) se escribe desde cero siguiendo el patrón descrito (sesión, parámetros y tiempo en servidor). | Nada que integrar. |
| D-004 | 0 | El núcleo del framework (`SessionRegistry`) es puro y con reloj inyectado; `SessionManager` lo envuelve con Players, remotes y limpieza. | Permite testear con lune la regla de una sesión por jugador y los cooldowns. |
| D-005 | 0 | Al cerrar una sesión siempre se aplica el cooldown de su tipo, también si se cancela o el jugador muere. | Anti-granja: cancelar no sirve para reintentar parámetros aleatorios. |
| D-006 | 0 | Las peticiones que fallan rate limit o validación de tipos se descartan en silencio. | Un cliente legítimo nunca las envía; responder solo ayuda a quien abusa. |
| D-007 | 0 | Rate limit con buckets compartidos por nombre (`Default`, `Minigame`) en `Config/Network.luau`, no por remote. | Repartir peticiones entre remotes del mismo dominio no permite saltarse el límite. |
| D-008 | 0 | Si el layout o el contrato del mapa no son válidos, `MapBuilder.build()` lanza error y el servidor no arranca servicios. | Más seguro que jugar en un mapa roto (p. ej. sin `StreetSpawn`). |
| D-009 | 0 | Ciudad base: rectángulo de calles de ~750×390 studs con cruz central, plaza de 112×112 en el cruce (elevada como acera), 16 solares de parcela de 48×48 al norte, 4 solares de trabajo al sur y el solar de tienda dentro de la plaza. Muros de límite en el borde del suelo. | Todo en `MapLayoutConfig`; los tests validan solapes, calles, plaza y presupuesto. |
| D-010 | 0 | Los carteles de cada solar son modelos `Sign_<id>` hermanos del solar, con `Display.Title` y `Display.Subtitle`. `PlotService` (Fase 3) escribirá el dueño en `Subtitle`. | Un modelo manual del solar no pierde el cartel y viceversa. |
| D-011 | 0 | El `SpawnLocation` de calle no da ForceField (`forceFieldDuration = 0`). El escudo al reaparecer se configura en la Fase 6. | Evita duplicar protecciones antes de tener PvP. |
| D-012 | 0 | `Signal` propio basado en closures y síncrono (sin BindableEvent). | Sin copias de tablas ni dependencias; orden de disparo determinista. |
| D-013 | 0 | `wally.toml` sin dependencias de momento; `Packages` es una ruta opcional en `default.project.json`. La elección ProfileStore vs DataStore se toma en la Fase 1. | No añadir paquetes que aún no se usan. |
| D-014 | 0 | `tools/` y `docs/BALANCE.md` llegan en la Fase 2; hasta entonces la CI solo formatea y analiza `src` y `tests`. | No crear archivos vacíos. |
| D-015 | 0 | Herramientas fijadas: rojo 7.8.0, wally 0.3.2, selene 0.33.0, StyLua 2.7.0, luau-lsp 1.71.0, lune 0.11.2. | Últimas versiones estables a fecha de la Fase 0. |
| D-016 | 0 | **Pendiente (equipo):** nombre visible del consumible "Double Cup" / "Lean". El ID interno será `DoubleCup` y el nombre visible saldrá de `DisplayName` en config. | Riesgo de moderación de Roblox (sección 11 del prompt). |
