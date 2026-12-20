# Contrato de mapa

Qué **genera** `MapBuilder` y qué **esperan** los servicios. También es la especificación que debe
cumplir cualquier modelo hecho a mano que sustituya a una pieza generada.

- Raíz única: `workspace.Map` (Folder). Subcarpetas: `Streets`, `Plots`, `JobSites`, `Houses`, `Shops`, `SafeZones`, `Props`.
- Los servicios encuentran todo **por nombre y tag**, nunca por posición. Toda la geometría sale de
  `src/shared/Config/MapLayoutConfig.luau`.
- Toda instancia generada lleva el atributo `Generated = true`. Las carpetas contenedoras llevan
  `MapContainer = true` (no se borran enteras).
- `MapBuilder.build()` termina validando este contrato y falla con un error claro si algo no cuadra.
  Los tests de lune validan la parte pura del layout (solapes, calles, plaza, conteos, presupuesto).

## Estado por fase

| Elemento | Fase | Qué genera `MapBuilder` / cómo lo encuentra el código |
|---|---|---|
| Suelo | 0 | `Map.Streets.Ground` (Part). |
| Límites | 0 | `Map.Props.Boundary_N/S/E/W` (Parts, muros altos en el borde del suelo). |
| Calles y zona PvP | 0 | `Map.Streets.<Calle>` (Part con tag `Road`) y `Map.Streets.Sidewalk_<Calle>_1/2`. Sin zonas seguras: es la calle. |
| Plaza (zona de encuentro) | 0 | `Map.Streets.Plaza` (Model, tag `MeetingZone`) con `Floor` y `Monument` (`Base`, `Pillar`). Es calle (PvP). |
| Pasos de cebra | 0 | `Map.Streets.Crosswalk_*` (Model con `Stripe_N`). |
| Farolas | 0 | `Map.Streets.StreetLights.StreetLight_<Calle>_<N>` (Model, tag `StreetLight`) con `Pole`, `Arm` y `Lamp` (con `PointLight`). |
| Spawn de calle | 0 | `Map.Streets.StreetSpawn_1` (`SpawnLocation`, tag `StreetSpawn`, `Neutral = true`). Mínimo 1. |
| Carteles PvP | 0 | `Map.Streets.PvpSign_*` (Model, tag `Sign`) con texto "CALLE · PvP". |
| Solares reservados | 0 | `Map.<Carpeta>.Lot_<id>` (Model, tag `ReservedLot`) con `Slab` y `Border_N/S/E/W`. Atributos: `LotType` (`Plot`/`Job`/`Shop`), `LotId`, `PlotIndex` (parcelas) o `JobId` (trabajos). 16 `Plot` en `Map.Plots`, 4 `Job` en `Map.JobSites` (uno por `JobId`) y 1 `Shop` en `Map.Shops` (dentro de la plaza). |
| Carteles de solar | 0 | `Map.<Carpeta>.Sign_<id>` (Model, tag `Sign`, atributo `LotId`) con `Board.Display.Title` y `Board.Display.Subtitle` (TextLabel). |
| Iluminación | 0 | Propiedades de `Lighting` y `Lighting.Atmosphere`, `Lighting.Bloom`, `Lighting.ColorCorrection` (con `Generated = true`). |
| Parcelas (zona segura) | 3 | `Map.Plots.Plot_1..16` (Model, tag `Plot`, atributos `PlotIndex`, `LotId` y, con dueño, `OwnerUserId`). Hijos: `Bounds` (Part invisible, CanCollide false, CanQuery true, tag `PlotBounds`, cubre todo el solar × `PlotStudio.boundsHeight`), `Spawn` (Part), `MixingDesk` (Part, tag `MixingDesk`, atributo `PlotIndex`) con `Screen`, `Rack` + `GpuSlots` (Folder con `Slot_1..8`, atributo `SlotIndex`), `Sofa` (Model con `Seat_N` y `Back`), `LeanStation` (Part, tag `LeanStation`, atributo `PlotIndex` = privada), muros `Wall_*` con `Trim_*` y `Door`. El cartel es `Map.Plots.Sign_Plot_N` (subtítulo = dueño). En runtime `StudioService` añade `GpuVisuals` (Folder con `Gpu_<slot>`). |
| Modelos de GPU | 3 | `ServerStorage.Assets.Gpus.<id>` (Model por tipo de `Config/Gpus`, origen en la base) con `Case`, `Glow` y `Fan_N` (atributo `Glow = true` en las piezas que se apagan en pausa). |
| Zona segura (atributo) | 4, 6 | `ZoneService` marca `Player:GetAttribute("InSafeZone")` si el personaje está dentro de una Part con tag `PlotBounds`, `JobZone` o `SafeZone` (consulta espacial `GetPartBoundsInBox` filtrada a esas Parts, que deben tener `CanQuery = true`). El contrato comprueba que cada solar de parcela y de trabajo queda cubierto entero (centro y esquinas). |
| Zonas seguras extra | 6 | Parts con tag `SafeZone` (invisibles, CanCollide false, CanQuery true) para modelos manuales, en `Map.SafeZones`. El mapa generado no necesita ninguna. |
| Marcas «ZONA SEGURA» | 6 | `Map.SafeZones.SafeMark_<LotId>` (Part de neón fina, sin colisión ni consulta) a la entrada de cada parcela y cada trabajo, con el texto en la cara superior. La plaza y la tienda son calle. |
| Locales de trabajo | 4 | `Map.JobSites.<JobId>` (Model, tag `JobSite`, atributo `JobId`) para `FastFood`, `Construction`, `Gardening` y `HouseCleaning`. Cada uno con `JobZone` (Part invisible, CanCollide/CanTouch false, CanQuery true, tag `JobZone`, atributo `JobId`, cubre todo el solar × `JobSiteStyle.zoneHeight`; es zona segura) y `JobClockIn` (Part de neón verde, tag `JobClockIn`, atributo `JobId`, dentro de la zona; en runtime lleva el ProximityPrompt de fichar). |
| FastFood | 4 | Edificio (suelo, `Wall_*`, `Glass_1/2` con hueco de entrada), `Counter`, `Kitchen` y `FriesStation` (Part, tag `FriesStation`, `JobId = FastFood`). |
| Construction | 4 | Suelo, valla `Fence_*` con puerta, `Pickup_1/2` (tag `MaterialPickup`, atributos `JobId = Construction` y `PointIndex`) con pilas `Pile_*`, `Dropoff_1/2` (tag `MaterialDropoff`, atributos `JobId` y `PointIndex`) y `Scaffold`. Cada pickup está a ≥ 40 studs de cada dropoff. En runtime el jugador que carga tiene el atributo `CarryingMaterial = true` y una Part `CarriedMaterial` soldada. |
| Gardening | 4 | Césped `Lawn`, `GrassPatches/Patch_1..12` (tag `GrassPatch`, atributos `JobId = Gardening`, `PatchIndex` y `State` = `Grown`/`Cut`), árboles `Trunk_N`/`Canopy_N` y bancos `Bench_N`. |
| HouseCleaning | 4 | `Map.Houses.House_1..3` (Model, tag `House`, atributos `HouseIndex`, `JobId`) con `Floor`, `Wall_*`, `Lintel` y `DirtSpots/Spot_1..8` (atributo `SpotIndex`; invisibles hasta que el servidor los asigna). Todas dentro de la `JobZone` de HouseCleaning. |
| Tienda y LeanStation pública | 5 | `Map.Shops.Shop` (Model, tag `Shop`) sobre el solar de la tienda: `Counter_<ShopId>` (Part, tag `ShopCounter`, atributo `ShopId` = `Clothes`/`Tech`/`Drinks`; en runtime lleva el prompt «Comprar»), `Trim_<ShopId>` (neón), `Sign_<ShopId>` (cartel) y `LeanStation` (Part, tag `LeanStation`, atributo `Public = true`: la barra pública de la zona de encuentro). Las `LeanStation` de los estudios llevan `PlotIndex` y solo las usa el dueño. |

## Tags requeridos (validados por `build()`)

Definidos en `MapLayoutConfig.Contract.RequiredTags`:

| Tag | Mínimo |
|---|---|
| `StreetSpawn` | 1 (y debe ser `SpawnLocation`) |
| `ReservedLot` | 21 |
| `StreetLight` | 1 |
| `MixingDesk` | 16 |
| `LeanStation` | 17 (16 de las parcelas + 1 pública con `Public = true`) |
| `ShopCounter` | 3 (uno por `ShopId` de `Contract.ShopIds`) |
| `JobZone` / `JobClockIn` | 4 / 4 (una por `JobId`) |
| `FriesStation` | 1 |
| `MaterialPickup` / `MaterialDropoff` | 2 / 2 (≥ `Contract.MinPickupDropoffDistance` = 40 studs entre cada par) |
| `GrassPatch` | 8 |

Todas las Parts con tag de trabajo llevan el atributo `JobId`. Puede haber más de una `JobZone` por trabajo (p. ej. una
ampliación hecha a mano); los servicios usan cualquiera de ellas. Además `build()` comprueba que cada `JobClockIn`, `FriesStation`, punto de obra, parche y mancha está dentro de la
`JobZone` de su trabajo, y que existen `Contract.MinHouses` (3) casas con al menos `Contract.MinDirtSpots` (6) manchas.
`JobSiteLayout.validate` (puro, testeado con lune) comprueba antes el layout de la config.

Además, cada `Plot_N` debe tener los hijos de `MapLayoutConfig.Contract.PlotChildren` y al menos
`PlotStudio.gpuRack.slots` slots; si es un modelo hecho a mano y falta algo, solo se avisa con `warn`.

## Sustituir una pieza por un modelo hecho a mano

1. Coloca el modelo en su ruta esperada (por ejemplo `workspace.Map.Streets.Plaza`) con el mismo nombre.
2. Ponle el atributo `ManualModel = true` (o simplemente no le pongas `Generated = true`).
3. Opcional: desactiva su generación en `MapLayoutConfig.ManualOverrides["Streets/Plaza"] = true`.
4. El modelo debe cumplir esta tabla (tags, atributos e hijos). Los hijos obligatorios por pieza están en
   `MapLayoutConfig.Contract.PieceRequirements` (p. ej. `Streets/Plaza` necesita `Monument`); si faltan, `build()` avisa con `warn`.

Si una pieza existe con `Generated = true` (una vista previa guardada en el place), `build()` la destruye y la regenera.
