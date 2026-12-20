# Balance

Generado por `lune run tools/balance` a partir de `src/shared/Config/*`. No editar a mano.

## Jugador modelo

- Trabaja en los trabajos (media de los 4) y hace una mezcla cada vez que el cooldown lo permite.
- Trabajos: 52.0 de dinero/min y 5.43 de fama/min. Mezclas: 540 de fama/h.
- Compra GPUs: llena slots libres con la mejor que permite su rango (o la más barata si le falta una
  para el siguiente rango) y, con el rack lleno, sustituye la peor por la mejor.
- Mantenimiento cada minuto: primero con los pasivos y después con el saldo; si no llega, GPUs en pausa.
- Sin bebida (buff), sin ropa y sin mejoras del estudio: es el ritmo base.

## Tiempo estimado por rango

| Rango | Nombre | Fama | GPUs | Tiempo |
|---|---|---|---|---|
| 1 | Desconocido | 0 | 0 | 0.00 h |
| 2 | Promesa del barrio | 250 | 0 | 0.30 h |
| 3 | Artista local | 700 | 1 | 0.88 h |
| 4 | Artista reconocido | 2800 | 3 | 3.55 h |
| 5 | Cantante Consolidado | 14000 | 6 | 17.83 h |

Primera GPU: 0.47 h. Minutos con GPUs en pausa: 1.

## Pasivos por rango (mejor set posible)

| Rango | Slots | Regalías/min | GPUs/min | Mantenimiento/min | Neto/min |
|---|---|---|---|---|---|
| 1 | 1 | 0.0 | 5.0 | 10.0 | -5.0 |
| 2 | 2 | 0.0 | 12.0 | 16.0 | -4.0 |
| 3 | 3 | 2.0 | 21.0 | 28.0 | -5.0 |
| 4 | 6 | 8.0 | 79.2 | 72.0 | 15.2 |
| 5 | 8 | 40.0 | 560.0 | 141.0 | 459.0 |

## Escenarios con menos mezcla (informativo)

La mezcla (Fase 7) es la fuente principal de fama. Si el jugador mezcla menos, tarda más:

| Mezclas hechas | Rango 3 | Rango 4 | Rango 5 |
|---|---|---|---|
| 100 % | 0.88 h | 3.55 h | 17.83 h |
| 50 % | 1.18 h | 4.75 h | 23.82 h |
| 0 % | 2.07 h | 8.52 h | — |

## Aporte de la mezcla (Fase 7)

- Fama por mezcla = 45 × calidad / 100; la simulación supone calidad 80 y una mezcla cada 3 min + 60 s (tope: 15 recompensadas/h).
- La bebida multiplica esa fama hasta ×1.5 (no simulado: acorta las subidas de rango si el jugador la compra), siempre bajo el tope de fama por hora de Config/Economy.
- Calidad ≥ 80: ingresos pasivos +15 % durante 10 min. Las comprobaciones de mantenimiento ya usan el mejor set con ese +15 %: en el endgame (rango 5) amplía el margen sobre el mantenimiento, pero no permite vivir solo de pasivos en rangos bajos.

## Comprobaciones

| Comprobación | Resultado | Detalle |
|---|---|---|
| Primera GPU | OK | 0.5 h (28 min); objetivo 20–40 min |
| Rango 4 | OK | 3.5 h (213 min); objetivo 3–4 h |
| Rango 5 | OK | 17.8 h (1070 min); objetivo 15–20 h |
| Recuperar rango 3 tras reseteo | OK | 0.9 h (53 min); objetivo < 60 min |
| Endgame: regalías + GPUs ≥ mantenimiento × 1,2 | OK | 364.0/min frente a 105.0 × 1.2 = 126.0/min |
| Rango 1: los pasivos no cubren el mantenimiento | OK | mejor set con +15 %: 5.8/min de ingreso frente a 10.0/min de mantenimiento |
| Rango 2: los pasivos no cubren el mantenimiento | OK | mejor set con +15 %: 13.8/min de ingreso frente a 16.0/min de mantenimiento |
| Rango 3: los pasivos no cubren el mantenimiento | OK | mejor set con +15 %: 26.4/min de ingreso frente a 28.0/min de mantenimiento |
| Rango 4: el neto pasivo es menor que una parte del trabajo | OK | neto 28.3/min frente a 60 % de 52.0/min de trabajo = 31.2/min |

## Evolución (cada 2 h)

| Hora | Rango | Fama | Dinero | GPUs | Neto pasivo/min |
|---|---|---|---|---|---|
| 2 | 3 | 1568 | 1342 | 3 | -5.0 |
| 4 | 4 | 3137 | 579 | 5 | -4.8 |
| 6 | 4 | 4705 | 364 | 6 | 2.4 |
| 8 | 4 | 6274 | 1438 | 6 | 5.6 |
| 10 | 4 | 7842 | 2991 | 6 | 8.8 |
| 12 | 4 | 9411 | 1108 | 6 | 15.2 |
| 14 | 4 | 10979 | 7615 | 6 | 15.2 |
| 16 | 4 | 12548 | 14122 | 6 | 15.2 |
| 18 | 5 | 14117 | 6910 | 7 | 149.0 |
| 20 | 5 | 15685 | 4511 | 8 | 249.0 |
| 22 | 5 | 17254 | 14114 | 8 | 333.0 |
| 24 | 5 | 18822 | 24089 | 8 | 459.0 |
