# Balance

Generado por `lune run tools/balance` a partir de `src/shared/Config/*`. No editar a mano.

## Jugador modelo

- Trabaja en los trabajos (media de los 4) y hace una mezcla cada vez que el cooldown lo permite.
- Trabajos: 49.6 de dinero/min y 4.89 de fama/min. Mezclas: 540 de fama/h.
- Compra GPUs: llena slots libres con la mejor que permite su rango (o la más barata si le falta una
  para el siguiente rango) y, con el rack lleno, sustituye la peor por la mejor.
- Mantenimiento cada minuto: primero con los pasivos y después con el saldo; si no llega, GPUs en pausa.
- Sin bebida (buff), sin ropa y sin mejoras del estudio: es el ritmo base.

## Tiempo estimado por rango

| Rango | Nombre | Fama | GPUs | Tiempo |
|---|---|---|---|---|
| 1 | Desconocido | 0 | 0 | 0.00 h |
| 2 | Promesa del barrio | 250 | 0 | 0.33 h |
| 3 | Artista local | 700 | 1 | 0.92 h |
| 4 | Artista reconocido | 2800 | 3 | 3.68 h |
| 5 | Cantante Consolidado | 14000 | 6 | 18.42 h |

Primera GPU: 0.50 h. Minutos con GPUs en pausa: 1.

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
| 100 % | 0.92 h | 3.68 h | 18.42 h |
| 50 % | 1.23 h | 4.98 h | — |
| 0 % | 2.28 h | 9.43 h | — |

## Comprobaciones

| Comprobación | Resultado | Detalle |
|---|---|---|
| Primera GPU | OK | 0.5 h (30 min); objetivo 20–40 min |
| Rango 4 | OK | 3.7 h (221 min); objetivo 3–4 h |
| Rango 5 | OK | 18.4 h (1105 min); objetivo 15–20 h |
| Recuperar rango 3 tras reseteo | OK | 0.9 h (55 min); objetivo < 60 min |
| Endgame: regalías + GPUs ≥ mantenimiento × 1,2 | OK | 364.0/min frente a 105.0 × 1.2 = 126.0/min |
| Rango 1: los pasivos no cubren el mantenimiento | OK | mejor set con +15 %: 5.8/min de ingreso frente a 10.0/min de mantenimiento |
| Rango 2: los pasivos no cubren el mantenimiento | OK | mejor set con +15 %: 13.8/min de ingreso frente a 16.0/min de mantenimiento |
| Rango 3: los pasivos no cubren el mantenimiento | OK | mejor set con +15 %: 26.4/min de ingreso frente a 28.0/min de mantenimiento |
| Rango 4: el neto pasivo es menor que una parte del trabajo | OK | neto 28.3/min frente a 60 % de 49.6/min de trabajo = 29.8/min |

## Evolución (cada 2 h)

| Hora | Rango | Fama | Dinero | GPUs | Neto pasivo/min |
|---|---|---|---|---|---|
| 2 | 3 | 1520 | 1092 | 3 | -5.0 |
| 4 | 4 | 3040 | 81 | 5 | -4.8 |
| 6 | 4 | 4561 | 3558 | 6 | -0.8 |
| 8 | 4 | 6081 | 285 | 6 | 5.6 |
| 10 | 4 | 7601 | 1524 | 6 | 8.8 |
| 12 | 4 | 9122 | 3253 | 6 | 12.0 |
| 14 | 4 | 10642 | 5490 | 6 | 15.2 |
| 16 | 4 | 12162 | 11779 | 6 | 15.2 |
| 18 | 4 | 13683 | 18067 | 6 | 15.2 |
| 20 | 5 | 15203 | 9155 | 8 | 207.0 |
| 22 | 5 | 16723 | 14298 | 8 | 291.0 |
| 24 | 5 | 18244 | 3804 | 8 | 459.0 |
