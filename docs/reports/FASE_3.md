# Fase 3 — Parcelas y estudio

## Qué se hizo
- **Mapa (`MapBuilder/Plots.luau`)**: las 16 parcelas `Plot_1..16` sobre sus solares. Cada una tiene:
  - Muros con puerta hacia la calle, franja de neón y un patio delantero donde queda el cartel.
  - `Bounds` invisible que cubre toda la parcela (zona segura).
  - `Spawn`, la mesa de mezclas (`MixingDesk`) y el rack de 8 slots (`GpuSlots/Slot_N`).
  - Sofá con 2 asientos y zona de bebida (`LeanStation`).
  - Todas las medidas están en `MapLayoutConfig.PlotStudio`, y los tests comprueban que nada atraviesa los muros.
- **Modelos de GPU por código** (`MapBuilder/GpuModels.luau`): uno por tipo, en `ServerStorage.Assets.Gpus`, con luces que se apagan cuando las GPUs están en pausa.
- **`PlotService`**:
  - Al entrar, asigna la primera parcela libre (atributo `AssignedPlot`), pone «Estudio de <nombre>» en el cartel y lleva al jugador a su estudio al aparecer y al reaparecer.
  - Si el servidor está lleno, el jugador entra en una cola y recibe la primera parcela que se libere.
  - Al salir el jugador, libera la parcela.
  - `resetPlot` vacía la parcela y asigna una nueva (para el reseteo de la Fase 6).
- **`StudioService`**: coloca GPUs comprobando el tipo, el rango y que haya un slot libre, las dibuja según los datos y recalcula el rango.
- **`PassiveIncomeService`**: cada minuto cobra regalías y GPUs menos el mantenimiento. El mantenimiento se paga primero con los pasivos y después con el saldo; si no llega, las GPUs se pausan sin perderse. No hay ganancias offline.

## Verificación
- stylua, selene y luau-lsp (modo estricto): sin errores.
- Tests de lune: 98/98 (geometría y orientación del estudio, presupuesto de Parts, colocación de GPUs y decisiones del tick).
- Simulación de balance: sin cambios, todo en OK.
- `rojo build`: correcto.
- Revisión independiente: sin fallos críticos. Se corrigieron sus 13 puntos:
  - Cola de parcelas con el servidor lleno.
  - Teletransporte más robusto.
  - La colocación de una GPU ya no puede deshacerse por un error visual.
  - Números de configuración fuera del código.
  - Huellas del sofá y del rack, y cuenta de Parts.
  - Contrato más completo (nombres de los slots, `Spawn` dentro de `Bounds`, cartel).
  - Redondeo del tick y prorrateo del primer cobro.

## Decisiones
D-038 a D-043 en `docs/DECISIONS.md`.

## Qué debe probar el Tester
La sección «Fase 3» de `docs/QA.md`: el aspecto de los estudios, aparecer en el propio estudio, el cartel con el nombre, colocar una GPU, el mantenimiento y la pausa, dos jugadores a la vez y `resetPlot`.
