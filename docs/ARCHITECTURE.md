# Arquitectura

## Árbol (Rojo)

| Carpeta del repo | Destino en Roblox |
|---|---|
| `src/shared` | `ReplicatedStorage.Shared` |
| `src/server` | `ServerScriptService.Server` |
| `src/client` | `StarterPlayer.StarterPlayerScripts.Client` |
| `Packages` (wally, opcional) | `ReplicatedStorage.Packages` |

`Workspace.StreamingEnabled = true` desde `default.project.json`.

## Arranque

- **Servidor** — `src/server/Boot.server.luau` es el único Script:
  1. `MapBuilder.build()` genera la ciudad y valida el contrato (si falla, no arranca nada más).
  2. `init()` de cada servicio, en el orden de la lista `SERVICES`.
  3. `start()` de cada servicio (en `task.spawn`).
- **Cliente** — `src/client/Boot.client.luau` hace lo mismo con la lista `CONTROLLERS`.

Servicios y controladores son ModuleScripts con `init()` y `start()`. Sin frameworks (no Knit).

## Módulos compartidos (`src/shared`)

| Módulo | Para qué |
|---|---|
| `Config/*.luau` | Todos los números de balance y de mapa. `MapLayoutConfig` (mapa), `Network` (rate limits), `Minigames`, `Texts` (textos visibles en español). |
| `Net/Net.luau` | Crea los RemoteEvent en runtime (`ReplicatedStorage.Remotes.<Dominio>.<Nombre>`); el cliente los espera. `Net.onServerEvent` aplica rate limit y valida `typeof` de cada argumento antes del handler. |
| `Net/RateLimiter.luau` + `Net/TokenBucket.luau` | Token bucket por jugador y bucket compartido. |
| `Util/Signal.luau`, `Util/Maid.luau`, `Util/Validate.luau` | Eventos internos, limpieza agrupada y validación de argumentos del cliente. |
| `Minigames/MinigameRemotes.luau` | Par de remotes compartido por todos los minijuegos (`Request` cliente→servidor, `Update` servidor→cliente). |
| `Types/` | Tipos compartidos. |

## Framework de minijuegos

```
Cliente                              Servidor
MinigameController.request(...)  ─►  Request ─► Net (rate limit + typeof) ─► SessionManager
                                                          │  una sesión por jugador, cooldown por tipo
                                                          ▼
                                          MinigameHandler (onStart / onAction / onEnd)
MinigameController ◄── Update ◄── SessionManager.send(...)   (Started / Ended / Rejected / propios)
```

- La sesión la crea el servidor; los parámetros aleatorios y los resultados se calculan en servidor.
- El tiempo se mide en servidor (`SessionManager.elapsed`) y los tiempos reportados se comprueban con
  `SessionManager.withinWindow` (tolerancia de latencia en `Config/Minigames`).
- Las sesiones se cierran al morir, salir, cancelar o superar `MaxDuration`; al cerrar se aplica el cooldown.
- `SessionRegistry` es el núcleo puro (testeado con lune).

## Mapa (`src/server/MapBuilder`)

| Módulo | Qué hace |
|---|---|
| `MapBuilder.luau` | Orquestador: `build()`, `preview()`, `clear()`; mide tiempo y Parts, comprueba el presupuesto y valida el contrato. |
| `LayoutMath.luau` | Geometría pura (aceras, farolas, pasos de cebra) y validación del layout. Lo usan los constructores y los tests. |
| `Parts.luau` | Helpers de Parts/Models, regla de respeto a modelos manuales (`claim`), muros, losas y farolas. |
| `Streets.luau` | Suelo, límites, calles, aceras, plaza, pasos de cebra y `StreetSpawn`. |
| `Lots.luau` | Solares reservados para parcelas, trabajos y tienda. |
| `Lighting.luau` | Ambiente nocturno y farolas. |
| `Signage.luau` | Carteles con SurfaceGui. |
| `Contract.luau` | Validación del contrato en runtime (`docs/MAP_CONTRACT.md`). |

Llegan en fases posteriores: `Plots`, `JobSites`, `Shops`, `SafeZones`.

## Verificación

`stylua --check`, `selene`, `rojo sourcemap` + `luau-lsp analyze` (modo strict), tests de lune (`lune run tests/run`)
y `rojo build`. La CI (`.github/workflows/ci.yml`) ejecuta todo y adjunta `build.rbxlx` como artefacto.
