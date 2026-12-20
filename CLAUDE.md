# CLAUDE.md — convenciones del proyecto (resumen)

Fuente de verdad completa: `PROMPT_ClaudeCode_JuegoCompleto.md`.

## Flujo por fase
1. `git checkout main && git pull`, rama `feat/fase-N-nombre`.
2. **Leer `docs/QA.md` primero.** Plan breve (≤ 10 líneas): primero lo pendiente del Tester, luego lo nuevo.
3. Ejecutar la fase de corrido, sin pedir confirmaciones. Ambigüedades menores: decidir, dejar en config y anotar en `docs/DECISIONS.md`.
4. Única parada: tras `gh pr create`. Excepciones: bloqueo irresoluble, acción destructiva fuera de la rama o contradicción en el prompt.
5. Al terminar: lint + typecheck + tests + build en verde, PR abierto, resumen (qué se hizo, puntos QA resueltos, cómo probar, decisiones).

## Reglas
- Nunca commit en `main`. Conventional Commits; correcciones del Tester: `fix(qa): QA-007 …`.
- Un PR por fase: qué hace, puntos de QA resueltos, cómo probar en Studio, riesgos.
- Todo el código y todo el mapa en el repo; nada a mano en Studio.
- No borrar/reescribir código de otro sistema sin justificarlo en el PR. Sin monetización salvo que se pida.

## Código
- Todos los archivos `--!strict`. `any` solo en el borde de los RemoteEvents, validado al instante.
- Servidor autoritativo: el cliente envía intenciones; el servidor valida tipo, rango, distancia, zona, cooldown, estado y saldo.
- Remotes creados en runtime por dominio (`Net.event`), handlers con `Net.onServerEvent` (rate limit + typeof).
- Números de balance en `src/shared/Config/*.luau`; mapa en `MapLayoutConfig.luau`. Sin números mágicos.
- Textos visibles en español (`Config/Texts.luau`); IDs internos en inglés. Consumibles con `DisplayName`.
- Servicios = ModuleScripts con `init()`/`start()`; un `Boot.server.luau` (mapa primero) y un `Boot.client.luau`.
- StyLua (tabs, 120 col), selene `std = "roblox"`. Comentarios breves en español con el porqué.
- Módulos < 300 líneas. Lógica pura sin APIs de Roblox para testearla con lune.
- Datos del jugador: solo `DataService` toca el DataStore; el resto cambia datos con `DataService.update(player, fn)` (sin yields). Cambio de esquema → subir `PlayerDataSchema.CURRENT_VERSION` + migración en `server/Data/Migrations.luau` + test.
- Mapa: determinista, todo bajo `workspace.Map`, `Generated = true`, respeta `ManualModel`, presupuesto ≤ 6000 Parts, contrato validado.

## `docs/QA.md`
- Estructura fija: 1 checklist, 2 reportes del Tester, 3 respuestas (tabla), 4 historial.
- Nunca borrar ni reescribir texto del Tester; asignar `QA-NNN` si falta. Responder en la sección 3.
- Antes de editarlo en la rama: `git merge origin/main`.
- Petición sin etiqueta `Diseño` que contradiga el diseño → `Necesito más info`.
- Al abrir el PR: reescribir la sección 1 y mover lo cerrado al historial.

## Herramientas (rokit)
En Windows, si el PATH no está actualizado: `$HOME\.rokit\bin\<herramienta>`.
Verificación local: `stylua --check src tests`, `selene src tests`, sourcemap + `luau-lsp analyze`, `lune run tests/run`, `rojo build`.
