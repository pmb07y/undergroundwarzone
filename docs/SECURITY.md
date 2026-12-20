# Seguridad (revisión de la Fase 9)

Checklist de la sección 8 del prompt, aplicada a cada entrada del cliente. Regla general: el cliente solo envía intenciones y el servidor decide.

## Remotes cliente → servidor

Todos se crean con `Net.event` y se atienden con `Net.onServerEvent`, que aplica un rate limit por jugador (token bucket de `Config/Network`), comprueba el `typeof` de cada argumento y limita la longitud de las cadenas a 64. No hay RemoteFunctions.

| Remote | Argumentos | Bucket | Qué valida el servidor |
|---|---|---|---|
| `Data/RequestSnapshot` | — | Default | Solo reenvía al jugador una copia de sus propios datos. |
| `Jobs/Request` | `action: string` | Default | Solo acepta `ClockOut` del propio turno. El fichaje y las tareas van por ProximityPrompts del servidor y se validan por distancia, zona, turno, objetivo asignado, cooldown global, tope por hora y tiempos medidos en el servidor (HoldTracker). |
| `Minigames/Request` | `type: string, action: string, payload: unknown` | Minigame | Solo acepta acciones de la sesión activa y de su tipo; el payload lo valida cada minijuego. **Papas:** `FriesLogic` (ventanas con el reloj del servidor y retraso máximo del informe). **Bebida:** se puntúa solo con el reloj del servidor, con distancia a la barra y carga en inventario. **Mezcla:** 5 números en [0, 1], objetivos secretos, feedback agrupado a ≤ 5/s, tiempo mínimo y máximo, cooldown y tope por hora. |
| `Shop/Request` | `action: string, arg: string` | Shop | **Comprar:** el artículo existe, la distancia al mostrador de ese artículo, rango, saldo, propiedad, máximo del inventario y hueco en el rack, todo en una transacción (`EconomyService.purchase`: cobro y entrega sin yields, con reembolso si la entrega falla). **Poner y quitar:** propiedad y hueco válido. |
| `Rescue/Request` | — | Default | Volver al estudio solo con parcela, sin daño PvP en los últimos 15 s, tras 5 s de espera con el mismo personaje (se cancela con daño PvP) y con 120 s de cooldown. |

## Otras entradas del cliente

| Entrada | Validación |
|---|---|
| ProximityPrompts (fichar, tareas, mostradores, barras, mesa de mezclas) | Los crea el servidor. Cada handler vuelve a comprobar distancia, zona y propiedad (parcela propia, barra pública o propia). |
| Herramienta «Puños» (`Tool.Activated`) | El servidor elige el objetivo (alcance, cono, línea de visión, zonas seguras, escudo) y aplica el cooldown. El cliente no puede elegir a quién golpea. |
| Caída fuera del mapa (posición) | Rescate al estudio solo sin daño PvP en los últimos 15 s; con daño reciente, el jugador muere y se aplica la regla 2.2 (cuenta como calle). No recarga el personaje (no borra el último golpe ni da escudo). |
| Posición del personaje | La controla el cliente (red de Roblox). Afecta a distancias y zonas. Riesgo aceptado (D-062/FASE_6): no hay anti-teleport. |

## Checklist de la sección 8

- [x] **Recompensas solo en el servidor**, con `reason` para el log. El dinero pasa por `EconomyService` y la fama por `FameService`; los buffs por `BuffService` y los ítems por `DataService.update`. El dinero que se pierde en un reseteo también se registra (`EconomyService.recordExternal`).
- [x] **Compras transaccionales:** saldo, cobro y entrega en una sola operación, con reembolso si la entrega falla. Como no hay yields entre el cobro y la entrega, una desconexión a mitad de una compra no deja un cobro sin entregar.
- [x] **Distancia comprobada en cada interacción:** prompts, mostradores, barras, mesa, tareas y golpes.
- [x] **Cooldowns y topes por hora por fuente:** `IncomeLedger` con ventana deslizante para el dinero y la fama, más los cooldowns de minijuegos, tareas y mezclas.
- [x] **Ningún RemoteFunction** del servidor al cliente.
- [x] **Datos protegidos:** session locking, guardado al salir, autosave y `BindToClose` (Fase 1).
- [x] **Logs de economía:** `AnalyticsService:LogEconomyEvent` (si está activo), aviso de movimientos grandes y `[Reset]` en Output.

## Riesgos aceptados

- **Teletransporte o speedhack del cliente:** podría acercarse para golpear, comprar o hacer tareas, o meterse en una zona segura justo antes de morir. Mitigado por los topes por hora y por las distancias. Falta un anti-teleport.
- **Kills sin tope** (solo es una estadística).
- **Mezcla:** un script podría acotar el objetivo con los saltos de calidad (≤ 5 de fama por mezcla, D-065).
- **Por servidor:** el registro anti-abuso de reseteos y los buffs viven en memoria del servidor.
