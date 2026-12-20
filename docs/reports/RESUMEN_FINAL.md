# Resumen final — Underground Warzone (Fases 0 a 9)

Todas las fases están implementadas, revisadas por un revisor independiente y fusionadas en `main` con la CI en verde. Ninguna fase llegó a la condición de parada (3 rondas de CI fallidas): solo hubo un fallo de CI, en la Fase 7, por un aviso de selene que se corrigió en la primera ronda.

**Estado de `main`:**
- stylua y selene sin avisos.
- luau-lsp en modo estricto: 0 errores.
- Tests de lune: 176/176.
- Simulación de balance: 9/9 objetivos en OK.
- `rojo build`: correcto.

**Pendiente:** todo está verificado con el analizador, los tests y la simulación, pero **falta la prueba del Tester en Studio**. Solo la Fase 0 la ha probado el usuario; de la Fase 1 en adelante no se ha probado ninguna. La checklist completa está al final de este documento.

## Estado de cada fase

| Fase | Contenido | PR | Estado | Informe |
|---|---|---|---|---|
| 0 | Base del proyecto, framework de minijuegos y ciudad generada por código | #1 | Fusionada (probada por el usuario) | — |
| 1 | Datos del jugador: DataStore con session locking, migraciones, autosave y BindToClose | #3 | Fusionada | — |
| 2 | Economía, fama y rangos 1–5, topes por hora y simulación de balance | #4 | Fusionada | — |
| 3 | 16 parcelas con estudio, rack de GPUs e ingresos pasivos con mantenimiento | #5 | Fusionada | — |
| 4 | Trabajos: comida rápida (papas), obra, jardinería y limpieza de casas | #6 | Fusionada | `reports/FASE_4.md` |
| 5 | Tienda (ropa, GPUs, bebidas), ropa en el avatar, «Bebida Morada» (Double Cup) y buffs | #7 | Fusionada | `reports/FASE_5.md` |
| 6 | Zonas seguras, PvP cuerpo a cuerpo, reseteo por muerte en la calle (rango ≥ 4) y protecciones | #8 | Fusionada | `reports/FASE_6.md` |
| 7 | Minijuego de mezcla (EQ) en el estudio: fama, buff y bonificación pasiva | #9 | Fusionada | `reports/FASE_7.md` |
| 8 | Interfaz: tema, HUD, notificaciones, paneles, minimapa, pantalla de reseteo y tienda con pestañas | #10 | Fusionada | `reports/FASE_8.md` |
| 9 | Pulido: seguridad, rescate o «volver al estudio», plan de prueba final y README | #11 | Fusionada | `reports/FASE_9.md` |

La «Bebida Morada» es el nombre visible provisional del Double Cup (`DisplayName`), hasta que el equipo decida (D-016).

## Todas las decisiones

Primera frase de cada decisión. El texto completo y el motivo están en `docs/DECISIONS.md`.

| ID | Fase | Decisión |
|---|---|---|
| D-001 | 0 | `MapLayoutConfig.luau` vive en `src/shared/Config/` (no en `src/server/MapBuilder/`). |
| D-002 | 0 | Las rutas reales del mapa son `workspace.Map.<Carpeta>`; |
| D-003 | 0 | No había código previo de Double Cup en el repo: |
| D-004 | 0 | El núcleo del framework (`SessionRegistry`) es puro y con reloj inyectado; |
| D-005 | 0 | Al cerrar una sesión siempre se aplica el cooldown de su tipo, también si se cancela o el jugador muere. |
| D-006 | 0 | Las peticiones que fallan rate limit o validación de tipos se descartan en silencio. |
| D-007 | 0 | Rate limit con buckets compartidos por nombre (`Default`, `Minigame`) en `Config/Network.luau`, no por remote. |
| D-008 | 0 | Si el layout o el contrato del mapa no son válidos, `MapBuilder.build()` lanza error y el servidor no arranca servicios. |
| D-009 | 0 | Ciudad base: |
| D-010 | 0 | Los carteles de cada solar son modelos `Sign_<id>` hermanos del solar, con `Display.Title` y `Display.Subtitle`. |
| D-011 | 0 | El `SpawnLocation` de calle no da ForceField (`forceFieldDuration = 0`). |
| D-012 | 0 | `Signal` propio basado en closures y síncrono (sin BindableEvent). |
| D-013 | 0 | `wally.toml` sin dependencias de momento; |
| D-014 | 0 | `tools/` y `docs/BALANCE.md` llegan en la Fase 2; |
| D-015 | 0 | Herramientas fijadas: |
| D-016 | 0 | **Pendiente (equipo), provisional en D-026:** nombre visible del consumible "Double Cup" / "Lean". |
| D-017 | 1 | Persistencia con **DataStoreService y session locking propio**, no ProfileStore. |
| D-018 | 1 | Lock: |
| D-019 | 1 | Datos de una versión de esquema más nueva que la del servidor: |
| D-020 | 1 | Todos los datos cargados pasan por `sanitize`: |
| D-021 | 1 | Esquema: |
| D-022 | 1 | Valores iniciales (`money = 0`, `fame = 0`, `rank = 1`) en `Config/Data.luau`; |
| D-023 | 1 | Replicación: |
| D-024 | 1 | En Studio sin acceso a API (p. |
| D-025 | 1 | La Fase 1 se apila sobre `feat/fase-0-base` (PR #1 sin fusionar todavía); |
| D-026 | 2 | Nombre visible provisional del Double Cup: |
| D-027 | 2 | Modelo de rango: |
| D-028 | 2 | Cada rango fija regalías/min, slots del rack (1/2/3/6/8), multiplicador de producción de GPUs (0,5 / 0,6 / 0,7 / 0,6 / 1) y mantenimiento fijo del estudio. |
| D-029 | 2 | Topes por hora por **fuente** (prefijo del `reason`: |
| D-030 | 2 | `EconomyService.purchase(player, price, reason, deliver)` es la compra transaccional: |
| D-031 | 2 | Los avisos al jugador van por `Remotes.Ui.Notify` con texto ya formateado en el servidor; |
| D-032 | 2 | La simulación de balance (`tools/balance.luau`) modela un jugador que trabaja y mezcla cuando el cooldown lo permite, sin bebida ni mejoras. |
| D-033 | 2 | Los números de pago de los trabajos (`Config/Jobs.Balance`) y la fama de la mezcla (`Config/Minigames.Mixing`) se fijan ya en la Fase 2, porque la simulación los neces… |
| D-034 | 2 | Los topes por hora se guardan por `UserId` en memoria del servidor y sobreviven a salir y volver a entrar en el mismo servidor. |
| D-035 | 2 | La fama de las tareas es entera (`FameService` redondea hacia abajo). |
| D-036 | 2 | La comprobación «rangos 1–3 no cubren el mantenimiento» se hace con la bonificación máxima de ingresos de la mezcla (`Minigames.Mixing.PassiveBonus`, +15 %). |
| D-037 | 2 | Los reembolsos (`Refund:<reason>`) no se registran en Analytics. |
| D-038 | 3 | Estudio: |
| D-039 | 3 | `AssignedPlot` es el **índice** de la parcela (número; |
| D-040 | 3 | Al aparecer (y al reaparecer tras morir) el jugador se teletransporta al `Spawn` de su parcela (`Studio.RespawnAtPlot`). |
| D-041 | 3 | `PassiveIncomeService` se crea ya en la Fase 3 (el tick de mantenimiento es el mismo que el de pasivos). |
| D-042 | 3 | Si el saldo no llega al mantenimiento, las GPUs pasan a pausa: |
| D-043 | 3 | `resetPlot` libera la parcela y asigna otra libre (la misma si es la única), con aviso; |
| D-044 | 4 | Papas a la bolsa: |
| D-045 | 4 | Fichar: |
| D-046 | 4 | La `JobZone` cubre todo el solar del trabajo y es zona segura. |
| D-047 | 4 | Obra: |
| D-048 | 4 | Jardinería: |
| D-049 | 4 | Limpieza: |
| D-050 | 4 | Los objetivos de cada jugador los decide el servidor y los envía por `Remotes.Jobs.Update` (`Targets`); |
| D-051 | 4 | `MapLayoutConfig.luau` supera las 300 líneas: |
| D-052 | 4 | Papas: |
| D-053 | 4 | Cada trabajo admite varias `JobZone`, `FriesStation` y casas (`House_N` por nombre) por si se añaden modelos a mano. |
| D-054 | 5 | Tienda: |
| D-055 | 5 | Ropa: |
| D-056 | 5 | **Pendiente (equipo):** los IDs de catálogo de la ropa (`Config/Shop`) son de ejemplo. |
| D-057 | 5 | Servir la bebida: |
| D-058 | 5 | El buff de la bebida es `StudioFame`: |
| D-059 | 5 | Ingresos pasivos: |
| D-060 | 6 | Combate: |
| D-061 | 6 | Atribución del asesino: |
| D-062 | 6 | Protecciones (`Config/Combat`): |
| D-063 | 6 | El reseteo total borra dinero, fama, rango, ropa (comprada y puesta), GPUs y mejoras del estudio, quita buffs y bonificaciones activos y reasigna una parcela limpia. |
| D-064 | 6 | Zonas seguras: |
| D-065 | 7 | Mezcla: |
| D-066 | 7 | "Terminar mezcla" tras 20 s como mínimo. |
| D-067 | 7 | Recompensa: |
| D-068 | 8 | Tema y piezas comunes: |
| D-069 | 8 | HUD arriba a la izquierda: |
| D-070 | 8 | Pantallas: |
| D-071 | 9 | Rescate: |
| D-072 | 9 | Balance recalibrado sin cambios: |

## Riesgos y pendientes

1. **Sin prueba en Studio.** La UI y los minijuegos nunca se han visto en pantalla; puede haber detalles visuales (tamaños, solapes) que solo aparecen ahí. Prioridad: el plan de la Fase 9 en `docs/QA.md`.
2. **IDs de catálogo de la ropa (D-056):** son de ejemplo y no están verificados. Si una prenda no se ve, hay que cambiar su ID en `Config/Shop.luau`.
3. **Sin anti-teleport.** Un cliente modificado puede mover su personaje: acercarse para golpear o hacer tareas, o meterse en una zona segura justo antes de morir. Los topes por hora y las distancias lo limitan (`docs/SECURITY.md`).
4. **Regla 2.2 y rescate (D-071):** caerse del mapa o pulsar «Reiniciar» lleva al estudio en vez de matar, salvo con daño PvP reciente. Si el equipo quiere que también resetee, debe pedirlo como `Diseño`.
5. **Datos por servidor:** los buffs, el registro anti-abuso de reseteos y el historial de mezclas viven en memoria y se pierden al cambiar de servidor.
6. **Mezcla:** un script podría acotar los objetivos con los saltos de calidad. La ganancia es pequeña (≤ 5 de fama por mezcla) y está bajo el tope por hora (D-065).
7. **Kills sin tope:** se pueden farmear con una cuenta secundaria. Hoy es solo una estadística.
8. **Max Players = 16:** se configura en la experiencia publicada, no en el repo (README).
9. **Combat log sin pantalla:** quien sale del juego en combate y vuelve con el progreso reseteado no ve la pantalla de reseteo. Solo se muestra si ocurre durante la sesión.
10. **Paneles de minijuegos:** conservan su estilo propio (D-068).

## Checklist completa para el Tester

El paso a paso detallado de cada punto está en `docs/QA.md`, sección 1, por fases. Recomendación: abrir `build.rbxlx` (artefacto de la CI del último PR o `rojo build`) y probar con *Test → Clients and Servers*, con 2 jugadores.

### Base, datos y economía (Fases 0–2)
- [ ] La ciudad se genera sin errores: calles, plaza, 16 parcelas, 4 trabajos, la tienda e iluminación nocturna.
- [ ] `MapBuilder.preview()` y `clear()` funcionan en modo edición.
- [ ] Los datos se guardan entre sesiones en un place publicado con acceso a API (README).
- [ ] Dinero y fama solo cambian por acciones del juego. Al llegar a la fama necesaria se sube de rango (con las GPUs que pida).

### Estudio (Fase 3)
- [ ] Cada jugador recibe una parcela con su nombre en el cartel y aparece en ella.
- [ ] Las GPUs compradas aparecen en el rack; los pasivos y el mantenimiento se cobran cada minuto.
- [ ] Sin dinero para el mantenimiento, las GPUs se ponen en pausa (no se pierden).

### Trabajos (Fase 4)
- [ ] Comida rápida (papas), obra (llevar material), jardinería (cortar césped) y limpieza (manchas de una casa): fichar, hacer la tarea marcada, cobrar y llegar al tope por hora.

### Tienda y bebida (Fase 5)
- [ ] Ropa visible para los demás jugadores; GPUs al rack; bebidas al inventario.
- [ ] Servir la «Bebida Morada» da un buff de fama de mezcla con temporizador en el HUD.

### PvP y reseteo (Fase 6)
- [ ] Hay daño solo en la calle, con escudo al reaparecer.
- [ ] Rango 1–3 o zona segura: no se pierde nada. Rango ≥ 4 en la calle: reseteo total.
- [ ] Anti-abuso (el mismo atacante, 30 min) y combat log (salir con daño reciente).

### Mezcla (Fase 7)
- [ ] Solo en tu mesa: palanquillas con colores, calidad en múltiplos de 5, «Terminar» tras 20 s, fama × buff, bonus pasivo con calidad ≥ 80 y cooldown de 3 min.

### Interfaz (Fase 8)
- [ ] HUD, indicador de zona con aviso, notificaciones, panel del estudio (B), minimapa (M), panel de trabajo, tienda con pestañas y pantalla de reseteo.
- [ ] Probar en PC, en el emulador de móvil y con mando.

### Plan final (Fase 9)
- [ ] PvP frente a zona segura; muerte en la calle con rango 3 (sin pérdida) y con rango 4 (reseteo).
- [ ] Los 4 trabajos y los 3 minijuegos.
- [ ] Desconexión a mitad de una compra: nunca un cobro sin artículo.
- [ ] Caída fuera del mapa (rescate) y caída en combate (reseteo); «Reiniciar» y «Al estudio».
- [ ] 16 jugadores: todos con parcela y el juego fluido.
- [ ] Output sin errores rojos.

Para pedir cambios: sección 2 de `docs/QA.md`, con el formato `QA-NNN · [Bug|Mapa|Balance|UI|Diseño] · descripción`.
