# Fase 8 — Interfaz

## Qué se hizo
- **`Config/Theme`:** colores, fuentes, radios, márgenes y escala táctil en un solo sitio. Las piezas comunes (`client/Ui/Widgets` y `client/Ui/Window`) los usan.
- **HUD:**
  - Dinero, fama, rango con barra hacia el siguiente y pasivos netos por minuto.
  - Bonificación pasiva y buff de la bebida, con temporizador.
  - Indicador **ZONA SEGURA / CALLE · PvP**, con aviso rojo si el rango se pierde al morir.
- **Pantallas:**
  - Notificaciones propias.
  - Panel del estudio: GPUs, cuentas, mejoras y endgame.
  - Panel de trabajo: tarea, tareas pagadas y lo ganado frente al tope por hora. Usa un evento nuevo del servidor.
  - Minimapa con los trabajos, la tienda y tu estudio.
  - Pantalla de reseteo.
  - Tienda con pestañas Ropa / Tecnología / Bebidas.
- **PC, móvil y mando:**
  - Atajos B (estudio) y M (mapa), y en el mando botón Y y cruceta arriba.
  - Botones más grandes en táctil y selección automática con mando.
  - Minimapa adaptado al móvil.

## Verificación
- stylua, selene y luau-lsp en modo estricto: sin errores.
- Tests de lune: 174/174, con los nuevos de formatos, progreso de rango, minimapa, resumen del estudio y textos.
- Balance: en OK. `rojo build`: correcto.
- **Revisión independiente:** 4 problemas importantes y 11 menores, todos corregidos.
  - **Importantes:**
    - El botón X del mando chocaba con los prompts.
    - Los minijuegos quedaban debajo de la UI nueva.
    - En móvil los elementos se solapaban o se salían de la pantalla.
    - Las pantallas no se podían usar con mando.
  - **Menores:**
    - Contaban como pagadas las tareas que llegaban al tope.
    - Datos viejos en el panel del estudio.
    - Borde y fundido de los avisos.
    - Scroll de la tienda.
    - Textos con números fijos o sin uso.
    - Separadores decimales.
    - Barras de scroll encima de los botones.
    - El fondo de la pantalla de reseteo no bloqueaba los clics.

## Riesgos
- La UI se ha probado solo con el analizador y los tests: falta verla en Studio en PC, móvil y mando (checklist de QA).
- Los paneles de los minijuegos mantienen su estilo propio (D-068).

## Decisiones
D-068 a D-070.

## Qué debe probar el Tester
La sección «Fase 8» de `docs/QA.md`.
