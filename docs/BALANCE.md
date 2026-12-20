# Balance

Generado por `lune run tools/balance` a partir de `src/shared/Config/*`. No editar a mano.

## Jugador modelo

- Trabaja en los trabajos (media de los 4) y hace una mezcla cada vez que el cooldown lo permite.
- Trabajos: 49.6 de dinero/min y 1.64 de fama/min. Mezclas: 720 de fama/h.
- Compra GPUs: llena slots libres con la mejor que permite su rango (o la más barata si le falta una
  para el siguiente rango) y, con el rack lleno, sustituye la peor por la mejor.
- Mantenimiento cada minuto: primero con los pasivos y después con el saldo; si no llega, GPUs en pausa.
- Sin bebida (buff), sin ropa y sin mejoras del estudio: es el ritmo base.

## Tiempo estimado por rango

| Rango | Nombre | Fama | GPUs | Tiempo |
|---|---|---|---|---|
| 1 | Desconocido | 0 | 0 | 0.00 h |
| 2 | Promesa del barrio | 250 | 0 | 0.28 h |
| 3 | Artista local | 700 | 1 | 0.88 h |
| 4 | Artista reconocido | 2800 | 3 | 3.50 h |
| 5 | Cantante Consolidado | 14000 | 6 | 17.62 h |

Primera GPU: 0.50 h. Minutos con GPUs en pausa: 1.

## Pasivos por rango (mejor set posible)

| Rango | Slots | Regalías/min | GPUs/min | Mantenimiento/min | Neto/min |
|---|---|---|---|---|---|
| 1 | 1 | 0.0 | 5.0 | 10.0 | -5.0 |
| 2 | 2 | 0.0 | 12.0 | 16.0 | -4.0 |
| 3 | 3 | 2.0 | 21.0 | 28.0 | -5.0 |
| 4 | 6 | 8.0 | 357.0 | 104.0 | 261.0 |
| 5 | 8 | 40.0 | 560.0 | 141.0 | 459.0 |

## Comprobaciones

| Comprobación | Resultado | Detalle |
|---|---|---|
| Primera GPU | OK | 0.5 h (30 min); objetivo 20–40 min |
| Rango 4 | OK | 3.5 h (210 min); objetivo 3–4 h |
| Rango 5 | OK | 17.6 h (1057 min); objetivo 15–20 h |
| Recuperar rango 3 tras reseteo | OK | 0.9 h (53 min); objetivo < 60 min |
| Endgame: regalías + GPUs ≥ mantenimiento × 1,2 | OK | 376.0/min frente a 105.0 × 1.2 = 126.0/min |
| Rango 1: los pasivos no cubren el mantenimiento | OK | mejor set: 5.0/min de ingreso frente a 10.0/min de mantenimiento |
| Rango 2: los pasivos no cubren el mantenimiento | OK | mejor set: 12.0/min de ingreso frente a 16.0/min de mantenimiento |
| Rango 3: los pasivos no cubren el mantenimiento | OK | mejor set: 23.0/min de ingreso frente a 28.0/min de mantenimiento |

## Evolución (cada 2 h)

| Hora | Rango | Fama | Dinero | GPUs | Neto pasivo/min |
|---|---|---|---|---|---|
| 2 | 3 | 1587 | 1056 | 3 | -5.0 |
| 4 | 4 | 3174 | 3101 | 6 | 15.0 |
| 6 | 4 | 4761 | 9366 | 6 | 15.0 |
| 8 | 4 | 6348 | 1123 | 6 | 56.0 |
| 10 | 4 | 7936 | 12307 | 6 | 56.0 |
| 12 | 4 | 9523 | 12182 | 6 | 97.0 |
| 14 | 4 | 11110 | 2838 | 6 | 179.0 |
| 16 | 4 | 12697 | 1570 | 6 | 261.0 |
| 18 | 5 | 14284 | 11793 | 8 | 459.0 |
| 20 | 5 | 15872 | 71337 | 8 | 459.0 |
| 22 | 5 | 17459 | 130882 | 8 | 459.0 |
| 24 | 5 | 19046 | 190427 | 8 | 459.0 |
