# Progreso — ejecución continua de las Fases 2 a 9

Para retomar: «Continúa según docs/PROGRESS.md». Procedimiento por fase (instrucción del equipo del 2026-12-20):

1. `git checkout main && git pull`, rama `feat/fase-N-nombre`.
2. Leer `docs/QA.md` y resolver primero lo pendiente del Tester.
3. Implementar la fase completa según `PROMPT_ClaudeCode_JuegoCompleto.md`.
4. Verificación local: `stylua --check src tests tools`, `selene src tests tools`, `rojo sourcemap` + `luau-lsp analyze`, `lune run tests/run`, `lune run tools/balance`, `rojo build`.
5. Revisión con un subagente revisor independiente (fase del prompt, seguridad §8, reglas §2, contrato del mapa); corregir y volver a 4.
6. `docs/reports/FASE_N.md`, checklist de la fase en `docs/QA.md` (sin borrar nada) y marcar la fase aquí.
7. `gh pr create` y `gh pr checks --watch`; si falla, corregir y repetir (máximo 3 rondas).
8. CI en verde y revisión limpia → `gh pr merge --merge --delete-branch`.
9. Siguiente fase. Al terminar la 9: `docs/reports/RESUMEN_FINAL.md`.

Nombre visible provisional del Double Cup: **«Bebida Morada»** (D-016).

| Fase | Nombre | Rama | Estado |
|---|---|---|---|
| 0 | Base del proyecto y ciudad base | `feat/fase-0-base` | Fusionada (#1) |
| 1 | Datos del jugador | `feat/fase-1-datos` | Fusionada (#3) |
| 2 | Economía, fama y rangos | `feat/fase-2-economia` | Fusionada (#4) |
| 3 | Parcelas y estudio | `feat/fase-3-parcelas` | Fusionada (#5) |
| 4 | Trabajos | `feat/fase-4-trabajos` | Fusionada (#6) |
| 5 | Tienda, ropa, Double Cup, GPUs e ingresos pasivos | `feat/fase-5-tienda` | Fusionada (#7) |
| 6 | Zonas, PvP y reseteo | `feat/fase-6-pvp` | Fusionada (#8) |
| 7 | Minijuego de mezcla (EQ) | `feat/fase-7-mezcla` | Fusionada (#9) |
| 8 | UI | `feat/fase-8-ui` | Fusionada (#10) |
| 9 | Pulido y QA | `feat/fase-9-pulido` | Fusionada (#11) |
