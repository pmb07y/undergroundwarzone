# Fase 7 — Mezcla (EQ) en el estudio

## Qué se hizo
- **Minijuego de mezcla** en la mesa de mezclas del propio estudio. El servidor comprueba que la parcela es tuya y que estás cerca. La mesa de otro estudio avisa «Esta mesa es de otro estudio».
- **El servidor crea la sesión** con 5 bandas (Sub, Bass, Mid, High-Mid, Air) y un punto óptimo secreto para cada una, que nunca se envía al cliente.
- **Feedback en tiempo real:**
  - El cliente envía las posiciones de las palanquillas como mucho 5 veces por segundo.
  - El servidor responde con la calidad redondeada a múltiplos de 5 y la cercanía de cada banda: frío, tibio o caliente.
  - Cada palanquilla cambia de color (rojo, amarillo o verde) y la barra de calidad se mueve suavizada.
- **Terminar mezcla:**
  - Solo a partir de 20 s y moviendo todas las bandas.
  - A los 150 s la sesión se cierra sin recompensa.
  - La calidad final la calcula el servidor con las últimas posiciones recibidas.
- **Recompensa:**
  - Fama = 45 × calidad / 100, multiplicada por el buff de la bebida si está activo.
  - Con calidad ≥ 80, ingresos pasivos +15 % durante 10 min.
  - Cooldown de 3 min entre mezclas y tope de 15 mezclas recompensadas por hora.
- `docs/BALANCE.md` explica ahora el aporte de la mezcla a la fama y al endgame.

## Verificación
- stylua, selene y luau-lsp en modo estricto: sin errores.
- Tests de lune: 166/166. Cubren:
  - objetivos y validación de las posiciones;
  - fórmula de calidad y redondeo;
  - niveles de cercanía y límite de feedback;
  - que sin tocar nada la calidad salga baja;
  - recompensa con buff, bonificación pasiva y tope por hora.
- Balance: en OK. `rojo build`: correcto.
- **Revisión independiente:** 2 problemas importantes y 7 menores, todos corregidos o aceptados y documentados.
  - **Importantes:**
    - Se podía cobrar fama sin mezclar, solo esperando y pulsando «Terminar». Ahora las palanquillas empiezan abajo y hay que mover todas las bandas.
    - El servidor podía descartar la última posición. Ahora la guarda siempre y solo limita el feedback.
  - **Menores corregidos:**
    - En móvil, otro dedo (joystick o saltar) movía la palanquilla.
    - El aviso de la mesa de otro estudio salía mal.
    - Faltaba un aviso propio para el cooldown.
    - El panel seguía enviando tras el resultado.
    - Había números sueltos en la UI.
    - Los registros por jugador no se podaban.

## Riesgos
- Un script podría acotar el punto óptimo usando los saltos de calidad. La ganancia es pequeña (≤ 5 de fama por mezcla) y queda bajo el tope por hora (D-065).
- La UI es funcional; la Fase 8 le dará el estilo común.

## Decisiones
D-065 a D-067.

## Qué debe probar el Tester
La sección «Fase 7» de `docs/QA.md`.
