# Fase 2 — Economía, fama y rangos

## Qué se hizo
- **Dinero** (`EconomyService`): ganar (`addMoney`), gastar (`trySpend`), compra con reembolso automático si la entrega falla (`purchase`), cobro parcial (`takeUpTo`) y reembolsos. Cada movimiento lleva un motivo (`Job:FastFood`, `Shop:Gpu:Basic`…), se registra en Analytics y los movimientos grandes se avisan en Output.
- **Fama** (`FameService`), con el mismo sistema de motivos y topes.
- **Topes por hora por fuente** (trabajos, minijuegos…) con una ventana deslizante de 60 minutos. Salir y volver a entrar en el mismo servidor no los reinicia.
- **Rangos** (`RankService`): el rango 1–5 sale de la fama y de las GPUs colocadas (rango 3: 1 GPU, rango 4: 3, rango 5: 6). Solo sube; únicamente el reseteo lo baja. Al subir sale un aviso en pantalla.
- **Configs nuevas**: `Ranks` (umbrales, regalías, slots, mantenimiento), `Gpus` (Básica, Pro y Élite), `Economy` (topes), `Jobs` (pagos) y la fama de la mezcla en `Minigames`.
- **Simulación de balance** (`tools/balance.luau`): genera `docs/BALANCE.md`. La CI falla si algún objetivo no se cumple o si el documento está desactualizado.

## Resultado de la simulación
| Objetivo | Resultado |
|---|---|
| Primera GPU en ~30 min | 30 min |
| Rango 4 en 3–4 h | 3,7 h |
| Rango 5 en 15–20 h | 18,4 h |
| Recuperar el rango 3 tras un reseteo en < 1 h | 55 min |
| Endgame: regalías + GPUs ≥ mantenimiento × 1,2 | 364/min frente a 126/min |
| Rangos 1–3 no cubren el mantenimiento (incluso con +15 %) | Sí en los tres |
| Rango 4: neto pasivo < 60 % del trabajo | 28,3/min frente a 29,8/min |

Si el jugador mezcla la mitad de las veces, el rango 4 tarda ~5 h; sin mezclar, ~9,4 h.

## Verificación
- stylua, selene y luau-lsp (modo estricto): sin errores.
- Tests de lune: 83/83 (rangos, pasivos, topes por hora y simulación).
- `rojo build`: correcto.
- Revisión independiente: sin fallos críticos. Se corrigieron sus 13 puntos:
  - Topes por UserId.
  - Topes también en la simulación.
  - Rango 4 menos rentable: la Élite pasa al rango 5 y baja el multiplicador del rango 4.
  - Más fama por trabajar y escenarios con menos mezcla.
  - Comprobación con la bonificación máxima.
  - Textos y números fuera del código.
  - Reembolsos fuera de Analytics.
  - La CI comprueba que `docs/BALANCE.md` está al día.

## Decisiones
D-026 a D-037 en `docs/DECISIONS.md`. Nombre visible provisional del Double Cup: «Bebida Morada».

## Qué debe probar el Tester
La sección «Fase 2» de `docs/QA.md`: comandos de servidor para sumar y gastar dinero, comprobar el tope de una fuente desconocida, subir de rango con fama (aparece el aviso) y comprobar que el rango 3 exige una GPU.
