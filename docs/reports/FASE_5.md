# Fase 5 — Tienda, ropa, bebida y GPUs

## Qué se hizo
- **Mapa** (`MapBuilder/Shops.luau`): la tienda de la plaza sobre su solar.
  - 3 mostradores (`ShopCounter` con `ShopId` = `Clothes`, `Tech` y `Drinks`), cada uno con franja de neón y cartel.
  - La barra pública de la zona de encuentro (`LeanStation` con `Public = true`).
  - `ShopLayout` (puro, con tests) valida el layout.
  - El contrato comprueba que hay un mostrador por tienda, que todos están en la plaza y que hay exactamente una barra pública. Cada barra es pública o de un estudio, nunca las dos cosas.
- **Catálogo** (`Config/Shop.luau`): precio, rango mínimo y mostrador.
  - Las GPUs toman precio, rango y nombre de `Config/Gpus`.
  - La bebida toma el nombre de `Config/Items` («Bebida Morada», `DisplayName`).
  - Los nombres de la ropa están en `Texts`.
- **`ShopService`**: compra transaccional. Valida la distancia al mostrador, el rango, el saldo, la propiedad, el máximo del inventario y el hueco del rack.
  - Comprar una GPU la coloca en el estudio.
  - Comprar ropa la pone.
  - También se puede poner y quitar ropa.
- **`AvatarService`**: la ropa se aplica con `HumanoidDescription` en el servidor, así que la ven todos. Se reaplica al aparecer y al cargar los datos, y las aplicaciones van en serie por jugador.
- **Servir la bebida** (minijuego `DoubleCup`): se juega en la barra pública o en la del propio estudio. Se mantiene pulsado para llenar, con zona verde y velocidad aleatorias.
  - El resultado se calcula con el reloj del servidor.
  - Los resultados son Perfecto, Bien, Flojo y Derrame.
  - La carga se gasta al empezar a servir.
- **`BuffService`**: la bebida da el buff «fama de mezcla» (×1,5 / ×1,25 / ×1,1). Los buffs no se acumulan ni se encadenan y caducan solos. La mezcla de la Fase 7 lo aplicará.
- **Cliente**: catálogo mínimo de la tienda (la Fase 8 le dará estilo) y vaso de la bebida (teclado, ratón, táctil y mando, con botón para cancelar).
- **Ingresos pasivos**: ya estaban desde la Fase 3, sin ganancias offline (D-059).

## Verificación
- stylua, selene y luau-lsp (modo estricto): sin errores.
- Tests de lune: 142/142. Cubren:
  - Reglas de compra y nombres.
  - Ropa a `HumanoidDescription`.
  - Resultados de la bebida y latencia.
  - Fusión de buffs.
  - Layout de la tienda y presupuesto de Parts.
- Simulación de balance: sin cambios, todo en OK.
- `rojo build`: correcto.
- **Revisión independiente:** encontró 2 problemas críticos, ya corregidos.
  - Con el tiempo del cliente se podía forzar siempre el «Perfecto». Ahora el resultado se calcula con el reloj del servidor.
  - Encadenando bebidas «Flojo» se podía mantener el ×1,5 sin fin. Ahora un buff menor no alarga uno mayor.

  También se corrigieron:
  - La espera sin plazo de la apariencia.
  - Quitar una prenda sin descripción base.
  - La carrera entre aplicaciones de ropa.
  - La caducidad de los atributos de buff.
  - El titular roto del resultado.
  - Soltar el ratón fuera del botón.
  - El redibujado constante de la tienda.
  - Nombres visibles fuera de `Texts` y `Config/Items`.
  - Barras privadas sin `PlotIndex`.
  - Motivos de error más precisos.
  - Cartel demasiado cerca del cartel PvP sur.

## Riesgos y pendientes
- **IDs de la ropa sin verificar (D-056):** el equipo debe comprobarlos en Studio. Hoy son todos sombreros.
- Los buffs no se guardan: se pierden al salir del servidor (D-058).

## Decisiones
D-054 a D-059 en `docs/DECISIONS.md`.

## Qué debe probar el Tester
La sección «Fase 5» de `docs/QA.md`.
