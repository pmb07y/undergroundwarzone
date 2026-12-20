# Underground Warzone

Juego de Roblox (RP / Survival / Progression) sobre la escena musical underground. Todo el código **y todo
el mapa** viven en este repo (Rojo + Luau strict). El mapa lo genera `MapBuilder` por código.

## Instalación

1. Instala [rokit](https://github.com/rojo-rbx/rokit) y, en la raíz del repo:
   ```sh
   rokit install      # rojo, wally, selene, stylua, luau-lsp, lune (versiones en rokit.toml)
   wally install      # paquetes (si los hay)
   ```
2. Instala el plugin de Rojo en Roblox Studio (`rojo plugin install`).
3. Arranca el servidor de Rojo y conéctate desde Studio (plugin de Rojo → *Connect*) sobre un place vacío:
   ```sh
   rojo serve
   ```
4. En la experiencia publicada, pon *Game Settings → Places → Max Players* = **16**: hay 16 parcelas, y un
   jugador 17 jugaría sin estudio.

## Comandos de verificación

```sh
stylua --check src tests tools
selene src tests tools
rojo sourcemap default.project.json --output sourcemap.json
curl -sSfL -o globalTypes.d.luau https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau
luau-lsp analyze --definitions=@roblox=globalTypes.d.luau --sourcemap=sourcemap.json --base-luaurc=.luaurc src
lune run tests/run
lune run tools/balance        # simulación de balance → docs/BALANCE.md (falla si algo no cumple)
rojo build default.project.json --output build.rbxlx
```

## Cómo prueba el Tester un PR

- **Opción A (recomendada):** en el PR, abre la ejecución de la CI → *Artifacts* → descarga `build-rbxlx`,
  descomprime y abre `build.rbxlx` en Studio. Pulsa Play.
- **Opción B:** `git checkout <rama-del-PR>`, `rokit install`, `rojo serve` y en Studio conecta con el plugin
  de Rojo sobre un place vacío. Pulsa Play.

Después sigue la checklist de `docs/QA.md` (sección 1). Para probar con varios jugadores: *Test → Clients
and Servers*, elige el número de jugadores y pulsa *Start* (el plan final de la Fase 9 usa 2 y 16).

### Datos guardados en Studio

- Un `build.rbxlx` abierto como archivo (sin publicar) **no tiene acceso a DataStore**: el juego usa un store
  en memoria y avisa en Output (`[DataStore] sin acceso a DataStore en Studio…`). Los datos duran mientras
  dure el Play, pero no se guardan entre sesiones.
- Para probar el guardado real: publica el place en una experiencia de pruebas, activa
  *Game Settings → Security → Enable Studio Access to API Services* y pulsa Play dos veces seguidas.

## Cómo usar `docs/QA.md`

`docs/QA.md` es el canal entre el Tester y Claude Code:

1. El Tester escribe sus peticiones en la **sección 2** (desde la web de GitHub, en `main`), un punto por
   línea: `QA-NNN · [Bug|Mapa|Balance|UI|Diseño] · descripción`. Si no pone ID, Claude Code se lo asigna.
2. Claude Code responde en la **sección 3** (Hecho / En curso / Necesito más info / No se hará) y nunca
   borra el texto del Tester.
3. Las peticiones que cambian las reglas del juego (reseteo, zonas seguras, endgame, rangos) llevan la etiqueta `Diseño`.
4. Para una ronda de correcciones sobre el PR abierto: `Revisa docs/QA.md y corrige en la rama actual.`

## Vista previa del mapa en modo edición

En Studio (sin pulsar Play), con el proyecto sincronizado por Rojo o abierto desde `build.rbxlx`, en la
barra de comandos (*View → Command Bar*):

```lua
require(game.ServerScriptService.Server.MapBuilder.MapBuilder).preview() -- genera el mapa
require(game.ServerScriptService.Server.MapBuilder.MapBuilder).clear()   -- lo borra
```

No hace falta guardar la vista previa: al pulsar Play, `build()` regenera lo que tenga `Generated = true`.

## Sustituir un edificio por un modelo hecho a mano

1. Crea el modelo en Studio y colócalo en su ruta esperada con el mismo nombre (ver `docs/MAP_CONTRACT.md`).
2. Ponle el atributo `ManualModel = true`.
3. Cumple el contrato de esa pieza (tags, atributos e hijos obligatorios). Si falta algo, `build()` avisa.
4. Opcional: desactiva su generación en `MapLayoutConfig.ManualOverrides`.

Recuerda la regla de oro: el juego final vive en el repo. Pide estos cambios en `docs/QA.md`.

## Controles

| Acción | Teclado | Mando | Táctil |
|---|---|---|---|
| Panel del estudio | B | Y | Botón «Estudio» |
| Mostrar u ocultar el minimapa | M | Cruceta ↑ | Botón «Mapa» |
| Volver al estudio (desatascarse) | H, o Esc → Reset | Cruceta ↓ | Botón «Al estudio» |
| Interactuar (fichar, comprar, servir, mezclar) | E (o mantener E) | X | Tocar el aviso |
| Golpear (solo en la calle) | Equipar «Puños» (1) y hacer clic | Equipar y gatillo | Tocar |

## Documentación

- `docs/ARCHITECTURE.md` — estructura, arranque, red y framework de minijuegos.
- `docs/MAP_CONTRACT.md` — qué genera el mapa y qué esperan los servicios.
- `docs/DECISIONS.md` — decisiones tomadas.
- `docs/QA.md` — pruebas y peticiones del Tester.
- `docs/BALANCE.md` — simulación de balance (generada por `tools/balance.luau`).
- `docs/SECURITY.md` — revisión de seguridad de cada remote.
- `docs/PROGRESS.md` y `docs/reports/` — estado e informe de cada fase; `docs/reports/RESUMEN_FINAL.md` al final.
