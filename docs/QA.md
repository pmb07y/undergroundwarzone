# QA — Fase actual: 3 (Parcelas y estudio)

## 1. Checklist de pruebas de la fase actual
<!-- Claude Code escribe las pruebas; el Tester las marca. -->
### Fase 3 — Parcelas y estudio
- [ ] Vista previa (`MapBuilder.preview()`) o Play: en los 16 solares morados hay un estudio con muros, puerta hacia la calle, franja de neón, mesa de mezclas con pantalla, rack de 8 slots al fondo, sofá de 2 asientos y una mesita de cristal (LeanStation).
- [ ] Ningún mueble atraviesa un muro; se puede entrar y salir por la puerta sin atascarse. Los carteles `PARCELA N` se leen desde la calle (no los tapa el muro).
- [ ] Al dar Play el personaje aparece dentro de su estudio; Explorer → `Players.<jugador>` tiene `AssignedPlot = 1` y el cartel de esa parcela dice «Estudio de <nombre>». El resto dicen «Libre».
- [ ] Morir (Humanoid.Health = 0 en el servidor) → reaparece en su estudio.
- [ ] Barra de comandos del servidor: `require(S.EconomyService).addMoney(P, 2000, "Admin:Test")` y luego `require(S.StudioService).placeGpu(P, "Basic")` → aparece una GPU con luces en el slot 1 y una notificación. Repetirlo → devuelve `nil` (rango 1: 1 slot).
- [ ] Esperar ~1 minuto: `Money` baja por el mantenimiento (rango 1: ~10/min con una GPU) y el atributo `PassiveNetPerMinute` es negativo.
- [ ] Gastar todo el dinero (`trySpend` por el saldo exacto) y esperar 1 minuto → aviso «tus GPUs están en pausa», las luces de la GPU se apagan y `GpusPaused = true`. Volver a dar dinero → al siguiente minuto vuelven a encenderse.
- [ ] Test → Clients and Servers con 2 jugadores: cada uno en una parcela distinta y con su nombre en el cartel; al salir uno, su cartel vuelve a «Libre».
- [ ] `require(S.PlotService).resetPlot(P)` → el jugador pasa a otra parcela, la anterior queda «Libre» y sale el aviso de reseteo.

### Fase 2 — Economía, fama y rangos
Comandos en la barra de comandos del **servidor** durante el Play (`S` = `game.ServerScriptService.Server.Services`, `P` = `game.Players:GetPlayers()[1]`):
- [ ] `require(S.EconomyService).addMoney(P, 500, "Admin:Test")` → el atributo `Money` del jugador sube 500.
- [ ] `require(S.EconomyService).trySpend(P, 200, "Admin:Test")` → devuelve `true` y `Money` baja 200; con más de lo que tiene devuelve `false` y no cambia nada.
- [ ] `require(S.EconomyService).addMoney(P, 5000, "Prueba:X")` → solo concede 2000 (tope por defecto de una fuente desconocida); repetirlo da 0.
- [ ] `require(S.FameService).addFame(P, 300, "Admin:Test")` → `Fame = 300`, `Rank = 2` y aparece la notificación «¡Subes a rango 2: Promesa del barrio!».
- [ ] `require(S.FameService).addFame(P, 5000, "Admin:Test")` → el rango se queda en 2 (el 3 exige una GPU colocada), sin errores.
- [ ] Parar el Play: sin errores rojos en Output.
- [ ] Revisar `docs/BALANCE.md`: tabla de tiempo por rango y comprobaciones en «OK». Si algún ritmo no os convence, pedidlo en la sección 2 con la etiqueta `Balance`.

### Fase 1 — Datos del jugador (PR de la Fase 1)
- [ ] Play con `build.rbxlx` sin publicar → en Output sale `[DataStore] sin acceso a DataStore en Studio (...)` y `[DataService] store: Memory`, sin errores rojos.
- [ ] Durante el Play, Explorer → `Players.<tu jugador>` → Atributos: `Money = 0`, `Fame = 0`, `Rank = 1`, `DataLoaded = true`.
- [ ] Explorer → `ReplicatedStorage.Remotes.Data` contiene `Snapshot` y `RequestSnapshot` (RemoteEvent).
- [ ] Solo lectura: en la vista de cliente, cambia a mano el atributo `Money` del jugador a 999 → en la vista de servidor sigue en 0.
- [ ] En la barra de comandos del **servidor**: `require(game.ServerScriptService.Server.Services.DataService).update(game.Players:GetPlayers()[1], function(d) d.money += 100 end)` → el atributo `Money` pasa a 100 en servidor y en cliente.
- [ ] En la barra de comandos del **cliente**: `print(require(game.Players.LocalPlayer.PlayerScripts.Client.Controllers.DataController).get().money)` → imprime 100 tras el paso anterior.
- [ ] Al parar el Play no hay errores ni esperas largas (BindToClose termina en pocos segundos).
- [ ] (Opcional, place publicado con *Enable Studio Access to API Services*) Play → sumar 100 con el comando de arriba → Stop → Play de nuevo → `Money = 100` y `[DataService] store: DataStore` en Output.
- [ ] (Opcional, place publicado) Test → Clients and Servers con 2 jugadores: cada uno carga sus propios datos y salir de uno no afecta al otro.

### Fase 0 — Base y ciudad (PR #1, aún sin probar)
- [ ] Abrir `build.rbxlx` (artefacto de la CI) o conectar con `rojo serve` → pulsar Play → aparece la ciudad nocturna iluminada y el personaje aparece en el spawn morado de la plaza central.
- [ ] En Output, al dar Play: `[MapBuilder] mapa generado: N Parts en X ms` y `[Boot] servidor listo (N servicios)` (2 desde la Fase 1), sin errores rojos.
- [ ] Explorer → `Workspace.Map` tiene las carpetas `Streets`, `Plots`, `JobSites`, `Houses`, `Shops`, `SafeZones` y `Props`.
- [ ] Hay 16 solares con borde morado y cartel `PARCELA 1` … `PARCELA 16` (dos filas a cada lado de la avenida norte-sur, entre la calle norte y la avenida este-oeste).
- [ ] Hay 4 solares con borde verde al sur, con carteles `COMIDA RÁPIDA`, `OBRA`, `JARDINERÍA` y `LIMPIEZA DE CASAS`.
- [ ] En la plaza hay un solar con borde naranja y cartel `TIENDA`, el monumento de neón y 4 carteles rojos `CALLE · PvP` en sus accesos.
- [ ] Las farolas están encendidas a lo largo de las calles, ninguna flota, ninguna está en un cruce ni dentro de un solar.
- [ ] Los carteles se leen de noche y miran hacia la calle (no de espaldas).
- [ ] Caminar por el borde del mapa: los muros de límite impiden salir. Subir y bajar de aceras y plaza sin quedarse atascado.
- [ ] Explorer → `ReplicatedStorage.Remotes.Minigames` contiene `Request` y `Update` (RemoteEvent) durante el Play.
- [ ] Vista previa sin Play: en modo edición, en la barra de comandos, `require(game.ServerScriptService.Server.MapBuilder.MapBuilder).preview()` → aparece el mapa; `...MapBuilder).clear()` → desaparece.
- [ ] Respeto a modelos manuales: tras `preview()`, poner el atributo `ManualModel = true` a `Workspace.Map.Streets.Plaza`, borrar su hijo `Monument` y volver a ejecutar `preview()` → la plaza no se regenera y sale un `warn` avisando de que falta `Monument`. Volver a `clear()` (la plaza manual se conserva; bórrala a mano al terminar).
- [ ] Rendimiento: con Play normal la ciudad va fluida (Shift+F5 para ver FPS) y no hay saltos al caminar con StreamingEnabled.

## 2. Cambios / Bugs reportados por el Tester
<!-- Escribe aquí libremente: mapa, balance, UI, errores. Un punto por línea. -->

## 3. Estado / Respuesta de Claude Code
| ID | Estado | Respuesta | PR / commit |
|---|---|---|---|

## 4. Historial
<!-- Puntos cerrados de fases anteriores (checklist + reportes + respuestas). -->
