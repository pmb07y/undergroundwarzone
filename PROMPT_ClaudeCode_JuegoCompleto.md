# Prompt para Claude Code — Juego underground completo (Roblox · Rojo · Luau strict)

> Cómo usarlo: guarda este archivo en la raíz del repo y, dentro de Claude Code, escribe:
> `Lee PROMPT_ClaudeCode_JuegoCompleto.md y ejecuta la Fase 0 completa.`
> Para las siguientes, tras aprobar el PR anterior: `Ejecuta la Fase N completa.`
> Para una ronda de correcciones sobre el PR abierto: `Revisa docs/QA.md y corrige en la rama actual.`

---

## 0. Configuración y ejecución (Claude Code · Opus 5.5)

- **Modelo:** Claude Opus 5.5.
- **Esfuerzo:** `effort: "medium"` por defecto. Sube a `"high"` solo para depuración compleja: fallos de session locking o guardado, desincronización de minijuegos, errores de generación del mapa o errores de CI que no se resuelven en 2 intentos. Al resolverlo, vuelve a `"medium"`.
- **Si se ejecuta vía API:** `max_tokens` alto, hasta `128000`.
- **Arranque obligatorio de cada fase**, en este orden:
  1. `git checkout main && git pull` y crea la rama de la fase.
  2. **Lee `docs/QA.md` antes que nada** (sección 7).
  3. Escribe un plan breve (máx. 10 líneas) con primero los puntos pendientes del Tester y después las tareas nuevas de la fase.
  4. **Corrige o implementa primero lo que el Tester haya anotado** y después avanza con las tareas nuevas.
- **Ejecución continua dentro de cada fase:**
  - Después del plan, **continúa sin esperar respuesta**.
  - Ejecuta todas las herramientas y crea todos los archivos de la fase **de corrido**. No te detengas a mitad para anunciar el siguiente paso ("ahora voy a…") ni para pedir confirmaciones innecesarias.
  - **La única parada** es después de abrir el Pull Request de la fase (`gh pr create`), para que el Tester lo pruebe.
  - Las ambigüedades menores no son motivo de parada: decide, deja el valor en config, anótalo en `docs/DECISIONS.md` y sigue.
  - **Únicas excepciones** para parar antes del PR:
    - Un bloqueo que no puedes resolver solo (por ejemplo, `gh` sin autenticar o una herramienta que no instala).
    - Una acción destructiva fuera de la rama de la fase.
    - Una contradicción en este documento que cambie el resultado de la fase.

    En esos casos, explica el bloqueo en un mensaje y detente.

---

## 1. Rol y objetivo

Eres un desarrollador senior de Roblox y arquitecto de sistemas en Luau. Vas a construir **todo el juego** en este repositorio, usando **Rojo + GitHub**:

- El código de los sistemas.
- El balance.
- **El mapa completo, generado por código** (sección 6).

El juego es un RP / Survival / Progression con temática de la escena musical underground. No hay builders humanos. La única otra persona del equipo es el **Tester**, que prueba en Roblox Studio y te deja sus peticiones en `docs/QA.md`.

Trabaja **por fases** (sección 9). Al terminar cada fase: lint + typecheck en verde, PR abierto, resumen corto y **te detienes** a esperar revisión antes de empezar la siguiente.

---

## 2. Diseño del juego (fuente de verdad)

- **Servidores de 12–16 jugadores.** 16 parcelas de estudio: `Plot_1` … `Plot_16`, una por jugador.
- **Trabajos iniciales** (dan dinero y fama; detalle completo en la Fase 4):
  - `FastFood` (comida rápida): minijuego de echar las papas en la bolsa.
  - `Construction` (obra): llevar materiales de un punto a otro.
  - `Gardening` (jardinería): cortar parches de césped que vuelven a crecer.
  - `HouseCleaning` (limpiar casas): limpiar los puntos de suciedad de una casa asignada.
- **Progresión y estatus:**
  - Ropa de diseño: estatus visible y requisito de rango.
  - Double Cup: consumible que da un buff en el estudio, obtenido mediante un minijuego.
  - GPUs: se colocan en el estudio y generan ingresos pasivos.
- **Rangos** (nombres editables en config): 1 Desconocido · 2 Promesa del barrio · 3 Artista local · 4 Artista reconocido · **5 Cantante Consolidado (endgame)**.
- **Minijuegos:**
  1. **Papas a la bolsa:** trabajo `FastFood`, Fase 4.
  2. **Servir el Double Cup:** estudio o zona de encuentro, Fase 5.
  3. **Mezclar un tema con EQ:** estudio, fase propia, la Fase 7.

### 2.1 Zonas seguras (regla exacta)

- Son **zonas seguras** (`InSafeZone = true`):
  - Las parcelas de estudio `Plot_1` … `Plot_16`, en todo su volumen `Bounds`.
  - Todas las zonas de trabajo (`JobZone`).
  - Cualquier Part con tag `SafeZone`.
- Todo lo demás es **calle** (`InSafeZone = false`), con PvP activo.
- No hay daño PvP si el atacante **o** la víctima tienen `InSafeZone = true`.
- El atributo `InSafeZone` lo calcula y escribe **solo el servidor**.

### 2.2 Reseteo por muerte (regla exacta)

| Situación | Resultado |
|---|---|
| Muere estando en zona segura (por cualquier causa) | Reaparece. **No pierde nada.** |
| Muere en la calle (PvP o cualquier otra causa) con **rango 1–3** | Reaparece. **No pierde su progreso.** |
| Muere en la calle (PvP o cualquier otra causa) con **rango ≥ 4** | **Reseteo total**: dinero, fama y rango a valores iniciales (rango 1), y pierde ropa, GPUs y mejoras del estudio. Su parcela se vacía y se le reasigna una parcela limpia. |

Esta es la **única** situación de reseteo. Ningún otro sistema puede quitar progreso así.

### 2.3 Endgame

- Desde el **rango 5 (Cantante Consolidado)**, los **ingresos pasivos** cubren el mantenimiento del estudio **sin necesidad de trabajar**. Esos ingresos son la suma de:
  - **Regalías de rango:** ingreso por minuto que crece con el rango y es alto en el rango 5.
  - **Producción de las GPUs.**
- La simulación de balance debe demostrarlo (Fase 2).

Si algo del diseño es ambiguo, **elige la opción más simple y segura, déjala en config y anótala en `docs/DECISIONS.md`**. No bloquees el trabajo por ello.

---

## 3. Equipo y reglas (obligatorias)

### 3.1 El equipo

| Miembro | Responsabilidad |
|---|---|
| **Claude Code** | Desarrollo y código de todos los sistemas, balance (con simulación), **construcción del mapa por código**, documentación y PRs. |
| **Tester** (persona) | Prueba el servidor en Roblox Studio: jugabilidad, mapa, UI y balance. Escribe sus peticiones en `docs/QA.md`, prueba cada PR y decide si se fusiona. |

### 3.2 Reglas

1. **Nunca** hagas commit en `main`. Una rama por fase: `feat/fase-N-nombre`. Commits con Conventional Commits (`feat:`, `fix:`, `chore:`…). Las correcciones pedidas por el Tester usan su ID: `fix(qa): QA-007 …`.
2. **Abre un PR por fase** con `gh pr create`. La descripción incluye:
   - Qué hace.
   - Qué puntos de `docs/QA.md` resuelve.
   - Cómo probarlo en Studio.
   - Los riesgos.
3. **Regla de oro:** todo el código **y todo el mapa** viven en el repo. Nadie crea scripts ni edita el mapa a mano en Studio para el juego final. Lo que el Tester quiera cambiar lo pide en `docs/QA.md`.
4. **Cómo prueba el Tester un PR** (documéntalo en `README.md`):
   - **Opción A:** la CI adjunta `build.rbxlx` a cada PR como artefacto. El Tester lo descarga y lo abre en Studio.
   - **Opción B:** hace checkout de la rama, ejecuta `rojo serve` y se conecta con el plugin de Rojo.
5. No borres ni reescribas código existente de otro sistema sin justificarlo en el PR.
6. No introduzcas monetización (Developer Products, Game Passes) salvo que se pida.

---

## 4. Stack y convenciones técnicas

- **Herramientas** (fijadas en `rokit.toml`): `rojo`, `wally`, `selene`, `stylua`, `luau-lsp`, `lune`.
- **Todos** los archivos empiezan con `--!strict`. Tipos exportados para datos compartidos. `any` solo en el borde de los RemoteEvents, y se valida inmediatamente.
- **Servidor autoritativo en todo:**
  - El cliente solo envía intenciones.
  - El servidor valida tipo, rango, distancia, zona, cooldown, estado y saldo.
  - Nunca se confía en valores numéricos del cliente (precios, cantidades, daño, posiciones de recompensa).
- **Remotes:**
  - Se crean desde código en runtime, en una carpeta por dominio.
  - Rate limit por jugador con un token bucket compartido.
  - Cada handler valida `typeof` de cada argumento.
- **Config:**
  - Todos los números de balance van en `src/shared/Config/*.luau` (`Economy`, `Ranks`, `Jobs`, `Shop`, `Gpus`, `Combat`, `Minigames`…).
  - Todo lo del mapa va en `MapLayoutConfig.luau` (sección 6).
  - Nada de números mágicos en servicios ni en constructores del mapa.
- **Textos visibles** en español y en config/módulo de textos. Los IDs internos van en inglés (`FastFood`, `DoubleCup`, `Gpu`).
- **Nombres visibles de consumibles** configurables (`DisplayName`). Ver la nota de moderación en la sección 11.
- **Arquitectura:**
  - Servicios de servidor como ModuleScripts con `init()` y `start()`.
  - Un único `Boot.server.luau` que **primero construye el mapa** (`MapBuilder.build()`) y después arranca los servicios en orden. Lo mismo en el cliente con `Boot.client.luau` y controladores.
  - Sin frameworks pesados (no Knit).
- **Formato:** StyLua (tabs, 120 columnas). Selene con `std = "roblox"`.
- **Comentarios** breves en español, explicando el *porqué*, no el *qué*.

---

## 5. Estructura del repo

```
default.project.json
rokit.toml  wally.toml  selene.toml  stylua.toml
.github/workflows/ci.yml          -- stylua --check, selene, rojo sourcemap + luau-lsp analyze, lune tests,
                                  -- rojo build → artefacto build.rbxlx para el Tester
docs/  QA.md  DECISIONS.md  MAP_CONTRACT.md  BALANCE.md  ARCHITECTURE.md
tools/  balance.luau              -- simulación de progresión (lune)
tests/  *.spec.luau               -- tests de lógica pura con lune
src/
  shared/   Config/  Types/  Util/  Minigames/  Net/                    -> ReplicatedStorage.Shared
  server/   Boot.server.luau  Services/  Minigames/  Jobs/  MapBuilder/ -> ServerScriptService.Server
  client/   Boot.client.luau  Controllers/  UI/  Minigames/             -> StarterPlayer.StarterPlayerScripts.Client
Packages/  (wally)                                                      -> ReplicatedStorage.Packages
```

**Código existente:** si ya hay en el repo un minijuego de Double Cup (`MinigameConfig`, `MinigameRemotes`, `SessionManager`, `DoubleCupMinigame`, `BuffService`, `InventoryAdapter`, `DoubleCupController`):

- **Intégralo**, no lo reescribas desde cero.
  - En la **Fase 0**, mueve su base común (`MinigameRemotes`, `SessionManager`) a la nueva estructura como framework de minijuegos.
  - En la **Fase 5**, integra el Double Cup y conecta `InventoryAdapter` al inventario real.
- Su patrón es la base de **todos** los minijuegos: sesión creada por el servidor, parámetros aleatorios del servidor, tiempo medido en servidor con tolerancia de latencia y resultado calculado en servidor.

---

## 6. Mapa por código (`MapBuilder`) y contrato de mapa

El mapa completo lo genera Claude Code con Luau en `src/server/MapBuilder/`, sincronizado con Rojo. **No hay placeholders ni builders humanos:** lo que genera `MapBuilder` es el mapa del juego.

### 6.1 Módulos

| Módulo | Qué construye |
|---|---|
| `MapBuilder.luau` | Orquestador: `build()` llama a cada constructor en orden, mide el tiempo y el número de Parts, y valida el contrato al final. |
| `MapLayoutConfig.luau` | **Toda** la configuración del mapa: posiciones, tamaños, rotaciones, colores, materiales, número de elementos y distancias. |
| `Parts.luau` | Helpers: crear Parts/Models con nombre, tag, atributos y `Generated = true`; muros, suelos, aceras y farolas. |
| `Streets.luau` | Calles, aceras, plaza central (zona de encuentro), cruces y `SpawnLocation` con tag `StreetSpawn`. Todo esto es **zona PvP**. |
| `Plots.luau` | Las 16 parcelas `Plot_1..16` con su distribución interior (6.3). |
| `JobSites.luau` | Los 4 locales de trabajo: `FastFood`, `Construction`, `Gardening` y `HouseCleaning` (6.3). |
| `Shops.luau` | Mostradores de la tienda y la `LeanStation` pública de la zona de encuentro. |
| `SafeZones.luau` | Volúmenes `Bounds` / `JobZone` / `SafeZone` invisibles y la marca visual del borde en el suelo (franja de color). |
| `Lighting.luau` | Ambiente urbano nocturno (`Lighting`: ClockTime, Atmosphere, Bloom) y farolas con `PointLight` a lo largo de las calles. |
| `Signage.luau` | Señalización básica con `SurfaceGui`: nombre de cada local, número de parcela con el nombre del dueño (lo actualiza `PlotService`) y carteles "ZONA SEGURA" / "CALLE · PvP" en los accesos. |

### 6.2 Reglas de construcción

- **Modular y configurable:** ningún constructor tiene números fijos; todo sale de `MapLayoutConfig`. Cambiar el tamaño de las parcelas o mover un local no rompe los servicios, porque estos encuentran todo por **nombre y tag**, nunca por posición.
- **Determinista:** el mismo config genera siempre el mismo mapa (sin aleatoriedad) en todos los servidores.
- **Raíz única:** todo se genera bajo `workspace.Map` (Folder), con subcarpetas `Streets`, `Plots`, `JobSites`, `Houses`, `Shops`, `SafeZones`, `Props`. Los nombres de ruta que usan los servicios (`workspace.Plots`, `workspace.Houses`) están documentados en el contrato.
- **Respeto a modelos hechos a mano:** si en el futuro se sustituye un edificio por un modelo 3D hecho en Studio:
  - Antes de construir cada pieza, `MapBuilder` comprueba si ya existe en `Workspace` en su ruta esperada.
  - Si existe **sin** el atributo `Generated = true`, o con el atributo `ManualModel = true`, **no la sobrescribe**. Solo valida que cumple el contrato (tags, hijos obligatorios) y avisa con `warn` de lo que falte.
  - Si existe con `Generated = true` (por ejemplo, una vista previa antigua guardada en el place), la destruye y la regenera.
  - Además, `MapLayoutConfig.ManualOverrides` permite desactivar por config la generación de una pieza concreta.
- **Rendimiento:**
  - Todo anclado (`Anchored`).
  - `CanTouch = false` y `CastShadow = false` en decoración pequeña.
  - Sin uniones (unions) ni mallas pesadas.
  - Presupuesto de Parts en config (objetivo ≤ 6000), comprobado por `build()`.
  - `StreamingEnabled` compatible: los servicios no asumen que el cliente tiene todo el mapa cargado.
- **Vista previa en modo edición:** `MapBuilder.preview()` y `MapBuilder.clear()` se pueden llamar desde la barra de comandos de Studio para que el Tester vea el mapa sin pulsar Play. Documéntalo en `README.md`.

### 6.3 Contenido mínimo del mapa y contrato

Crea y mantén `docs/MAP_CONTRACT.md`. Recoge lo que **genera** `MapBuilder` y lo que **esperan** los servicios, y sirve también de especificación para cualquier modelo hecho a mano que lo sustituya. Como mínimo:

| Elemento | Qué genera `MapBuilder` / cómo lo encuentra el código |
|---|---|
| Calles y zona PvP | Calles, aceras, plaza central (zona de encuentro), farolas y `SpawnLocation` con tag `StreetSpawn`. Sin zonas seguras: es la calle. |
| Parcelas (zona segura) | `workspace.Plots.Plot_1..16` (Model), cada una con: `Bounds` (Part invisible, CanCollide false, cubre toda la parcela), `Spawn` (Part), **mesa de mezclas** (Part con tag `MixingDesk`), **rack de GPUs** (`GpuSlots`, Folder de Parts `Slot_N`), **sofá y zona de bebida** (asientos + Part con tag `LeanStation`), puerta y cartel con número y dueño. |
| Zonas seguras extra | Parts con tag `SafeZone` (invisibles, CanCollide false). |
| Zonas de trabajo (zona segura) | Parts con tag `JobZone` y atributo `JobId` (`FastFood`, `Construction`, `Gardening` o `HouseCleaning`); invisibles y cubren todo el área del trabajo. |
| Fichaje de trabajo | Part con tag `JobClockIn` y atributo `JobId`, **dentro** de su `JobZone`. |
| FastFood | Local de comida rápida (fachada, mostrador, cocina) con una Part con tag `FriesStation` dentro de su `JobZone`. |
| Construction | Obra vallada con Parts con tag `MaterialPickup` y `MaterialDropoff`, separadas al menos 40 studs (mínimo 2 + 2), dentro de su `JobZone`. |
| Gardening | Parque con al menos 8 Parts con tag `GrassPatch` (la Part es el césped visible que se corta y vuelve a crecer), dentro de su `JobZone`. |
| HouseCleaning | `workspace.Houses.House_1..3` (Model, mínimo 3), cada uno con Folder `DirtSpots` (mínimo 6 Parts `Spot_N`) y una `JobZone` que lo cubre. |
| Estación Double Cup | Part con tag `LeanStation` (dentro de `Plot_N` = privada; en la plaza = pública). |
| Tienda | Parts con tag `ShopCounter` y atributo `ShopId` (`Clothes`, `Tech`, `Drinks`), en la plaza. |
| Spawn de calle | `SpawnLocation` con tag `StreetSpawn`. |

`build()` termina con una **validación del contrato**: cuenta cada tag y cada hijo obligatorio, y falla con un error claro si falta algo. Esa validación también se ejecuta en los tests de lune donde se pueda, sobre la parte pura de `MapLayoutConfig`.

---

## 7. `docs/QA.md`: canal principal entre el Tester y Claude Code

`docs/QA.md` es **el canal principal de comunicación y control** del proyecto. Créalo en la Fase 0 con esta estructura exacta y mantenla siempre:

```markdown
# QA — Fase actual: N (nombre)

## 1. Checklist de pruebas de la fase actual
<!-- Claude Code escribe las pruebas; el Tester las marca. -->
- [ ] Prueba concreta y verificable (qué hacer → qué debe pasar)
- [x] Prueba ya superada

## 2. Cambios / Bugs reportados por el Tester
<!-- Escribe aquí libremente: mapa, balance, UI, errores. Un punto por línea. -->
- QA-001 · [Bug|Mapa|Balance|UI|Diseño] · descripción libre del Tester

## 3. Estado / Respuesta de Claude Code
| ID | Estado | Respuesta | PR / commit |
|---|---|---|---|
| QA-001 | Hecho / En curso / Necesito más info / No se hará | qué se cambió o por qué no | #12 |

## 4. Historial
<!-- Puntos cerrados de fases anteriores (checklist + reportes + respuestas). -->
```

### Reglas de `docs/QA.md`

1. **El Tester puede editar `docs/QA.md` cuando quiera** para pedir cambios. Lo hace directamente en `main` desde la web de GitHub; es el único archivo que edita. Puede escribir sin formato: si un punto no tiene ID, Claude Code le asigna el siguiente `QA-NNN` sin cambiar el texto del Tester.
2. **Al inicio de cada fase, Claude Code lee `docs/QA.md` primero** (sección 0) y **prioriza** corregir o implementar todo lo pendiente de la sección 2 **antes** de las tareas nuevas de la fase.
3. **Nunca borres ni reescribas el texto del Tester.** Responde siempre en la sección 3, una fila por ID:
   - `Hecho`, con el PR o commit.
   - `Necesito más info`, con una pregunta concreta. En ese caso, sigue con el resto sin detenerte.
   - `No se hará`, con el motivo.
4. **Peticiones de tipo `Diseño`** (cambian reglas de la sección 2: reseteo, zonas seguras, endgame, rangos): se aplican y se registran en `docs/DECISIONS.md`. Si una petición sin la etiqueta `Diseño` contradice la sección 2, no la apliques: responde `Necesito más info` y pide que se confirme con la etiqueta `Diseño`.
5. **Conflictos de Git:** antes de editar `docs/QA.md` en tu rama, haz `git merge origin/main` para traer los últimos cambios del Tester, conservando siempre su texto.
6. **Al abrir el PR**, reescribe la sección 1 con la checklist de la fase. Mueve al Historial lo ya marcado `[x]` y los puntos con estado `Hecho` que el Tester haya confirmado.
7. **Ronda de correcciones** (cuando se pide `Revisa docs/QA.md y corrige en la rama actual`):
   - Lee la versión de `main` (`git fetch origin && git show origin/main:docs/QA.md`).
   - Corrige en la **misma rama** del PR abierto.
   - Actualiza la sección 3 y haz push.
   - Detente.

---

## 8. Seguridad (checklist que cada fase debe cumplir)

- [ ] Toda recompensa (dinero, fama, ítem, buff) se calcula y concede **solo** en servidor y pasa por `EconomyService` / `InventoryService` con un `reason` para el log.
- [ ] Compras transaccionales: comprobar saldo, cobrar y entregar en una sola operación; si falla la entrega, se revierte.
- [ ] Validación de distancia (personaje ↔ objetivo) en toda interacción.
- [ ] Cooldowns y topes de ingresos por hora por fuente (anti-granja).
- [ ] Ningún RemoteFunction invocado del servidor al cliente.
- [ ] Datos con session locking. Guardado al salir, autosave cada N minutos y `BindToClose`.
- [ ] Logs de economía (`AnalyticsService:LogEconomyEvent` cuando aplique) para detectar anomalías.

---

## 9. Fases

Cada fase: arranque según la sección 0 (primero `docs/QA.md`), rama propia y PR. También actualiza:

- `docs/QA.md`, según la sección 7.
- `docs/DECISIONS.md`, con las decisiones tomadas.
- `docs/MAP_CONTRACT.md`, si la fase añade algo al mapa.

### Fase 0 — Base del proyecto y ciudad base
- `rokit.toml`, `wally.toml`, `default.project.json`, selene/stylua y CI de GitHub Actions (incluido el artefacto `build.rbxlx` para el Tester).
- `CLAUDE.md` con las convenciones de las secciones 0, 3, 4 y 7 (resumidas).
- `Boot` de servidor y de cliente, `Net` (creación de remotes + rate limit), utilidades (`Signal`, `Maid`/limpieza, validación de tipos).
- **Framework de minijuegos:** par de remotes compartido y `SessionManager` (una sesión por jugador, cooldown por tipo, rate limit), integrado desde el código existente si lo hay.
- **`MapBuilder` (núcleo):**
  - `MapBuilder.luau`, `MapLayoutConfig.luau` y `Parts.luau`.
  - La regla de respeto a modelos hechos a mano, el presupuesto de Parts, la validación del contrato y `preview()` / `clear()`.
- **Ciudad base:**
  - `Streets` (calles, plaza, zona PvP, `StreetSpawn`), `Lighting` y `Signage` básica.
  - Solares reservados y marcados en el suelo donde irán las parcelas, los locales de trabajo y la tienda.
- Documentación: `docs/ARCHITECTURE.md`, `docs/MAP_CONTRACT.md`, `docs/QA.md` (con la estructura de la sección 7), `docs/DECISIONS.md` y `README.md` (cómo prueba el Tester un PR).
- **Hecho cuando:** `rojo build -o build.rbxlx` funciona, la CI pasa y al pulsar Play en Studio aparece la ciudad base iluminada con su spawn.

### Fase 1 — Datos del jugador
- `DataService` con ProfileStore (vía Wally) o DataStoreService con session locking propio (elige y justifica). Esquema versionado con migraciones.
- **Esquema:** `money`, `fame`, `rank`, `ownedClothes`, `equippedClothes`, `inventory` (cargas de Double Cup…), `gpus` (tipo + slot), `studioUpgrades`, `stats` (muertes, resets, tiempo jugado), `version`.
- El estado visible se replica al cliente (atributos del Player o snapshot por remote) **solo de lectura**.
- Tests con lune de las migraciones y los valores por defecto.

### Fase 2 — Economía, fama y rangos
- `EconomyService` (`addMoney`, `trySpend` con reason) y `FameService`.
- `RankService`: el rango 1–5 se deriva de umbrales de fama más requisitos opcionales (p. ej., el rango 5 exige N GPUs). Notificación al subir.
- `tools/balance.luau`: simula la progresión y genera `docs/BALANCE.md` con la tabla de tiempo estimado por rango. **Objetivos de balance** (ajustables):
  - Primera GPU en unos 30 min de trabajo.
  - Rango 4 en unas 3–4 h.
  - Rango 5 (Cantante Consolidado) en unas 15–20 h.
  - Un reseteo debe doler, pero recuperarse hasta el rango 3 en menos de 1 h.
  - **Comprobación de endgame:** con rango 5 y el set de GPUs objetivo, `regalías de rango + GPUs ≥ mantenimiento × 1,2`. Con rangos 1–3 los pasivos **no** deben cubrir el mantenimiento (hay que trabajar).

### Fase 3 — Parcelas y estudio
- **`MapBuilder/Plots.luau`:**
  - Construye las 16 parcelas `Plot_1..16` en los solares reservados.
  - Cada una con `Bounds`, `Spawn`, mesa de mezclas (`MixingDesk`), rack de GPUs (`GpuSlots/Slot_N`), sofá y zona de bebida (`LeanStation`), puerta y cartel.
  - Todo según la sección 6.3, con medidas y estilo en `MapLayoutConfig`.
- **`PlotService`:**
  - Al entrar, asigna una parcela libre de `Plot_1..16`; al salir, la libera.
  - Pone al jugador el atributo `AssignedPlot` y lo teletransporta al `Spawn` de su parcela.
  - Actualiza el cartel con el nombre del dueño.
- **GPUs:** carga y colocación desde datos. Los modelos de GPU **también se generan por código** (constructor de modelos simple en `MapBuilder`, por tipo de GPU, guardados en `ServerStorage/Assets`).
- **Mantenimiento del estudio:** coste cada intervalo, pagado primero con los ingresos pasivos y después con el saldo. Si no se puede pagar, las GPUs se pausan (no se pierden).
- `resetPlot(player)`: vacía la parcela y la reasigna limpia. Lo usará `ResetService` en la Fase 6.

### Fase 4 — Trabajos (los 4 trabajos iniciales)

**`MapBuilder/JobSites.luau`** construye los 4 locales con todo lo que pide la sección 6.3, más su cartel:

- El local de `FastFood`.
- La obra (`Construction`).
- El parque (`Gardening`).
- Las casas `House_1..3` (`HouseCleaning`).

**`JobService`** gestiona los trabajos, con un módulo por trabajo en `src/server/Jobs/`. Todos los números (pagos, cooldowns, topes, tiempos) van en `Config/Jobs.luau`.

**Reglas comunes a los 4 trabajos:**
- **Turno:**
  - Se ficha la entrada en `JobClockIn` (ProximityPrompt validado en servidor). Solo un trabajo activo a la vez.
  - Si el jugador sale de su `JobZone` más de 10 s, se le ficha la salida automáticamente.
  - Toda `JobZone` es zona segura (`InSafeZone = true`).
- **Tareas:** las **asigna el servidor**; solo paga la tarea asignada, nunca una que elija el cliente.
- **Validación en servidor de cada tarea:**
  - Turno activo de ese `JobId`.
  - Distancia al objetivo ≤ `MaxTaskDistance`.
  - Tiempo mínimo por tarea.
  - Cooldown por tarea y cooldown global del jugador.
  - **Tope de ingresos por hora** por trabajo (`HourlyCap`).
- **Pago:** dinero más algo de fama, mediante `EconomyService` / `FameService` con reason `Job:<JobId>`.

**`FastFood` — Echar las papas en la bolsa (minijuego):**
- Se inicia en `FriesStation` con el turno activo.
- **El servidor genera la secuencia:** N papas con carril, instante de aparición y algunas marcadas como **quemadas**.
- El cliente mueve la bolsa (arrastrar / flechas / táctil) y reporta cada atrapada como `{index, t}`.
- **El servidor valida** que cada `t` cae dentro de la ventana esperada (aparición + caída ± tolerancia de latencia) y que ningún índice se reporta dos veces. Las papas quemadas atrapadas restan.
- Pago del turno = `base × precisión`, con un mínimo de precisión para cobrar.
- **Cooldown** entre turnos de unos 15 s y tope por hora.
- UI con toque de meme: la bolsa se deforma y las papas que caen fuera rebotan.

**`Construction` — Obra:**
- Recoger material en `MaterialPickup`: el servidor marca al jugador con `CarryingMaterial` y suelda un modelo visual. Entregar en `MaterialDropoff`.
- **El servidor valida:**
  - El tiempo mínimo de trayecto: `distancia / (WalkSpeed × 1,2)`, contra teletransportes.
  - Que lleva material y que la entrega es en el dropoff asignado.
- Cooldown de unos 2 s entre recogidas. Pago por entrega.
- El material se pierde si muere, sale de la zona o ficha la salida.

**`Gardening` — Jardinería:**
- Cada `GrassPatch` tiene estado `Grown` / `Cut`, guardado en el servidor. El servidor asigna los parches.
- Se corta con un prompt de mantener pulsado. El servidor mide el hold con `PromptButtonHoldBegan` → `Triggered` y exige un tiempo mínimo.
- **Cooldown por parche:** el césped vuelve a crecer en 60–90 s. Pago por parche.

**`HouseCleaning` — Limpiar casas:**
- El servidor asigna una `House_N` libre y K `Spot_N` aleatorios de su carpeta `DirtSpots`. Solo esos spots cuentan.
- Cada spot se limpia con un hold validado en servidor.
- Completar todos los spots dentro del tiempo límite da pago más un bonus. Si se abandona, se cobran solo los spots hechos y no hay bonus.
- **Cooldown por casa** de unos 120 s, para que nadie acampe la misma casa. Una casa solo puede estar asignada a un jugador a la vez.

- **Tests con lune:** fórmulas de pago, topes por hora, validación de ventanas de las papas y del tiempo de trayecto.
- **Actualiza `docs/MAP_CONTRACT.md`** con los locales generados y `docs/QA.md` con la prueba de cada trabajo.

### Fase 5 — Tienda, ropa, Double Cup, GPUs e ingresos pasivos
- **`MapBuilder/Shops.luau`:** mostradores `ShopCounter` (`Clothes`, `Tech`, `Drinks`) en la plaza y la `LeanStation` pública de la zona de encuentro.
- `ShopService` con catálogo en config (precio, rango mínimo, categoría). Compra transaccional.
- **Ropa:**
  - Se define en config con IDs de accesorios y ropa del catálogo de Roblox, y se aplica con `HumanoidDescription`. No hace falta modelar nada.
  - Persiste equipada y se ve en los demás jugadores.
- **Double Cup (minijuego):** integrar el existente, o implementarlo con esta especificación:
  - Las cargas se compran en `ShopId = "Drinks"`.
  - Se sirve en una `LeanStation`: mantener pulsado para llenar, con zona verde y velocidad aleatorias por sesión.
  - Pasar del 100 % = se rebalsa y se pierde la carga.
  - Resultados Perfecto, Bien, Flojo y Derrame, que dan un buff (multiplicador + duración) en `BuffService`.
  - Tolerancia de latencia de 0,3 s.
- **GPUs:** tipos con ingreso por minuto y coste de mantenimiento. Se colocan en un slot libre del rack del estudio.
- **`PassiveIncomeService`:** tick en servidor cada 60 s, con `ingreso = regalías de rango + Σ GPUs activas − mantenimiento`.
  - Las regalías de rango están en `Config/Ranks.luau`: son 0 o muy bajas en rangos bajos y suficientes en el rango 5 para el endgame (sección 2.3).
  - Sin ganancias offline, o con ganancias offline limitadas por config; decide y documenta.

### Fase 6 — Zonas, PvP y reseteo
- **`MapBuilder/SafeZones.luau`:** revisa que todos los volúmenes seguros (`Bounds`, `JobZone`, `SafeZone`) cubren su área completa y añade la marca visual del borde y los carteles "ZONA SEGURA" / "CALLE · PvP".
- **`ZoneService`:**
  - Aplica exactamente la sección 2.1: dentro de cualquier `Bounds` de `Plot_1..16`, de cualquier `JobZone` o de cualquier `SafeZone` → `InSafeZone = true`; en otro caso, `false`.
  - Usa consultas espaciales (`GetPartBoundsInBox` / `GetPartsInPart`) con un intervalo razonable, no `Touched`.
  - Escribe el atributo `InSafeZone` en el Player.
- **Combate:**
  - Herramienta cuerpo a cuerpo simple, validada en servidor (alcance, cooldown, línea de visión básica).
  - Sin daño si atacante **o** víctima tienen `InSafeZone = true`.
- **`ResetService`:** aplica exactamente la tabla de la sección 2.2.
  - En el momento de la muerte, el servidor evalúa `InSafeZone` y el rango.
  - **Solo** si `InSafeZone == false` y `rank >= 4`, aplica `fullReset(player, reason)`: dinero, fama y rango a valores iniciales, sin ropa, GPUs ni mejoras, y `PlotService.resetPlot`.
  - Con rango 1–3 o en zona segura, el jugador reaparece sin perder nada.
  - Atribución del asesino por el último daño en los últimos X s. Registrar en `stats` y en los logs.
- **Protecciones** (en config):
  - Escudo al reaparecer (s).
  - Aviso de UI al salir a la calle con rango ≥ 4.
  - Combat log: salir del juego con daño PvP reciente en la calle cuenta como muerte en la calle.
  - Tiempo mínimo entre resets causados por el mismo atacante, contra el abuso.
- **Tests con lune:** la decisión de reseteo para cada combinación de zona × rango, y la regla de daño (seguro / calle).

### Fase 7 — Minijuego de mezcla (EQ) en el estudio
- **Inicio:** en la `MixingDesk` de la **propia** parcela del jugador, validado con `AssignedPlot` y la distancia. Opcional: `MapBuilder` añade faders 3D a la mesa que se mueven con la mezcla (solo visual).
- **Sesión creada por el servidor:** genera posiciones objetivo para 5 bandas (Sub, Bass, Mid, High-Mid, Air) en el rango 0–1 y **no las envía nunca al cliente**.
- **Feedback visual en tiempo real:**
  - El cliente envía las posiciones de las palanquillas (máx. 5 envíos/s).
  - El servidor responde con:
    - `quality` de 0 a 100, redondeada a múltiplos de 5.
    - Un nivel de cercanía por banda: frío, tibio o caliente.
  - La UI lo muestra así:
    - Cada palanquilla cambia de color (rojo → amarillo → verde) al acercarse a su punto óptimo.
    - Una barra de "calidad de mezcla" sube y baja suavizada entre respuestas.
  - El feedback va agrupado en niveles y con límite de envíos, para que no se pueda resolver por fuerza bruta.
- **"Terminar mezcla":** exige un tiempo mínimo en la sesión y un máximo de duración. La calidad final la calcula el servidor con las últimas posiciones recibidas.
- **Recompensa** (en `Config/Minigames.luau`):
  - **Fama** = `base × quality / 100`, multiplicada por el buff de Double Cup si está activo.
  - **Bonificación de ingresos pasivos** si `quality ≥ umbral`: +X % durante N min, aplicada por `PassiveIncomeService`.
- **Cooldown** entre mezclas y tope de mezclas recompensadas por hora.
- **Tests con lune:** fórmula de calidad, agrupación del feedback y cálculo de recompensa.
- Actualiza `docs/QA.md` (prueba de la mezcla) y `docs/BALANCE.md` (el aporte de la mezcla a la fama y al endgame).

### Fase 8 — UI
- UI creada por código con un módulo `Theme` (colores, fuentes y radios en un solo sitio).
- **HUD:**
  - Dinero, fama, barra de rango (1–5) y temporizador de buffs.
  - Ingresos pasivos netos por minuto.
  - Indicador de zona: **ZONA SEGURA** / **CALLE · PvP**, con una advertencia roja si el jugador tiene rango ≥ 4 ("si mueres aquí lo pierdes todo").
- **Pantallas:** tienda (pestañas Ropa / Tech / Bebidas), panel del estudio (GPUs, mantenimiento, mejoras, estado del endgame), menú de trabajo (fichar, tarea asignada, progreso y tope por hora), notificaciones y pantalla de reseteo.
- **Minimapa o guía** sencilla con la ubicación de la parcela propia, los 4 trabajos y la tienda, tomada de `MapLayoutConfig`.
- Compatible con PC, móvil y mando (`ContextActionService`, tamaños con escala, botones grandes en táctil).

### Fase 9 — Pulido y QA
- Revisión completa de seguridad con la checklist de la sección 8, para cada remote.
- **Pase visual del mapa:** atender todos los puntos `Mapa` del Tester, revisar el presupuesto de Parts y el rendimiento con 16 jugadores, y revisar los puntos donde los jugadores puedan atascarse o salirse del mapa.
- Recalibrar el balance con `tools/balance.luau` (incluida la comprobación de endgame) y actualizar `docs/BALANCE.md`.
- `docs/QA.md` final: plan de prueba con 2+ jugadores en Studio (Test > Clients and Servers). Debe cubrir:
  - PvP en la calle frente a zona segura.
  - Muerte en la calle con rango 3 (sin pérdida) y con rango 4 (reseteo).
  - Los 4 trabajos.
  - Los 3 minijuegos.
  - Desconexión a mitad de una compra.
  - Servidor lleno (16 jugadores).
- `README.md` final: instalación (rokit, wally, rojo serve), cómo prueba el Tester un PR, cómo usar `docs/QA.md`, cómo hacer la vista previa del mapa y cómo sustituir un edificio por un modelo hecho a mano.

---

## 10. Límites y forma de trabajar

- No puedes abrir Studio. Verifica con:
  - `rojo build`.
  - `luau-lsp analyze` (con sourcemap y definiciones de Roblox).
  - selene y stylua.
  - Tests de lune para la lógica pura: fórmulas de balance, tiers de minijuegos, reglas de reseteo, migraciones, validadores y la parte pura de `MapLayoutConfig` (sin solapes entre parcelas, distancias mínimas, conteos del contrato).
- Lo que solo se puede probar en Studio (aspecto del mapa, sensaciones de juego, UI) va a la checklist de `docs/QA.md`, nunca se da por probado.
- Prefiere módulos pequeños, de menos de 300 líneas. Si un servicio o constructor crece, divídelo.
- Al final de cada fase, **tras abrir el PR**, responde con:
  - Qué se hizo.
  - Qué puntos del Tester se resolvieron.
  - Cómo probarlo.
  - Qué decisiones tomaste.

  Después, **detente** (sección 0).

---

## 11. Nota de moderación (revisar con el equipo)

Las normas de Roblox restringen las referencias a drogas. "Lean" y "Double Cup" pueden provocar moderación del juego. Mantén el ID interno `DoubleCup`, pero toma el nombre y la descripción visibles de config (`DisplayName`). La decisión final sobre el nombre la toma el equipo. Anótalo en `docs/DECISIONS.md` como pendiente.
