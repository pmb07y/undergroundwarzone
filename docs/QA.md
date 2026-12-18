# QA — Fase actual: 0 (Base del proyecto y ciudad base)

## 1. Checklist de pruebas de la fase actual
<!-- Claude Code escribe las pruebas; el Tester las marca. -->
- [ ] Abrir `build.rbxlx` (artefacto de la CI) o conectar con `rojo serve` → pulsar Play → aparece la ciudad nocturna iluminada y el personaje aparece en el spawn morado de la plaza central.
- [ ] En Output, al dar Play: `[MapBuilder] mapa generado: N Parts en X ms` y `[Boot] servidor listo (1 servicios)`, sin errores rojos.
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
