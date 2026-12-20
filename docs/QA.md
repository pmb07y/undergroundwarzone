# QA — Fase actual: 9 (Pulido y plan de prueba final)

## 1. Checklist de pruebas de la fase actual
<!-- Claude Code escribe las pruebas; el Tester las marca. -->
### Fase 9 — Plan de prueba final (2+ jugadores)
**Preparación.** En Studio: Test → Clients and Servers, con 2 jugadores (y con 16 para la última prueba). En la barra de comandos del **servidor**:
- `S = game.ServerScriptService.Server.Services`
- `P1, P2 = game.Players:GetPlayers()[1], game.Players:GetPlayers()[2]`
- Dinero: `require(S.EconomyService).addMoney(P1, 50000, "Admin:Test")`
- Rango 4: `require(S.DataService).update(P1, function(d) d.rank = 4 end)` (para rango 3, `d.rank = 3`)

**PvP y zonas**
- [ ] P1 y P2 en la calle: los golpes quitan vida. Si uno de los dos está en una parcela, un trabajo o la mesa de su estudio, no hay daño y sale «Zona segura».
- [ ] Muerte en la calle con **rango 3** → reaparece en su estudio sin perder nada.
- [ ] Muerte en la calle con **rango 4** → pantalla «RESETEO TOTAL», con dinero, fama y rango iniciales y el estudio vacío. Morir en zona segura con rango 4 no quita nada.
- [ ] El botón **Reiniciar** del menú de Roblox (Esc → Reset) ya no mata: inicia «Volviendo a tu estudio en 5 s». Con daño reciente lo rechaza; si te golpean durante la espera, se cancela.
- [ ] Caída fuera del mapa (barra del servidor: `P1.Character:PivotTo(CFrame.new(0, -60, 0))`) → «Te has caído del mapa: vuelves a tu estudio» y apareces en tu estudio, sin morir.
- [ ] Caída con combate: P2 golpea a P1 (rango 4) en la calle y, antes de 15 s, P1 cae (mismo comando) → P1 muere y hay reseteo total (caer no sirve para huir).

**Trabajos**
- [ ] Comida rápida: papas a la bolsa, con pago según la precisión.
- [ ] Obra: llevar material de la pila a la entrega.
- [ ] Jardinería: cortar el césped marcado.
- [ ] Limpieza: limpiar las manchas de la casa asignada.
- [ ] En todos: el panel de trabajo muestra la tarea y lo ganado frente al tope; al llegar al tope sale el aviso y no se cobra más.

**Minijuegos**
- [ ] Papas (Comida rápida): se puede jugar con teclado, con el dedo y con mando.
- [ ] Bebida: comprar, servir en la barra pública y en la del estudio, y comprobar los resultados y el buff en el HUD.
- [ ] Mezcla: en tu mesa; la calidad sube al acercar las bandas; la fama sale ×buff si la bebida está activa, y con calidad ≥ 80 hay bonus pasivo.

**Compras y desconexión**
- [ ] Comprar ropa, una GPU y bebidas. Con 2 jugadores, el otro ve la ropa.
- [ ] **Desconexión a mitad de una compra:** P1 pulsa «Comprar» y cierra el cliente justo después (o en la barra del servidor: `P1:Kick()` inmediatamente después del clic). Al volver a entrar, o tiene el artículo y se le ha cobrado, o no tiene ninguna de las dos cosas: nunca un cobro sin artículo.

**Servidor lleno**
- [ ] Con 16 jugadores (Clients and Servers, 16): todos reciben parcela y estudio (16 parcelas con dueño) y el juego va fluido. (Con *Max Players = 16* no puede entrar un 17.º; si se subiera el máximo, el 17.º vería el aviso de servidor lleno y jugaría sin estudio.)
- [ ] Output sin errores rojos durante toda la prueba.

### Fase 8 — Interfaz
Probar en PC y con el emulador de móvil de Studio (Test → Device). Si hay mando, también con él.
- [ ] **HUD arriba a la izquierda:**
  - Dinero (con puntos de miles), fama, «Rango N · nombre» y barra hacia el siguiente rango (con «faltan N GPU» si hace falta) y «Pasivos: +X/min».
  - Al trabajar o comprar, los números cambian al momento.
- [ ] **Temporizadores:** tras una bebida aparece «Fama de mezcla ×1.50 · m:ss», que cuenta hacia atrás. Tras una mezcla de calidad ≥ 80 aparece «Bonus pasivo +15 % · m:ss».
- [ ] **Indicador de zona arriba en el centro:**
  - Verde «ZONA SEGURA» en el estudio o en un trabajo; rojo «CALLE · PvP» en la calle y en la plaza.
  - Con rango 4, en la calle aparece debajo el aviso rojo «si mueres aquí lo pierdes todo».
- [ ] **Notificaciones:** salen como tarjetas arriba a la derecha con título y color según el tipo, y desaparecen solas. Nunca hay más de 4 a la vez.
- [ ] **Menú abajo en el centro:**
  - «Estudio» (o tecla B) abre el panel con rango, GPUs (las que no se usan, en gris), ingresos, mantenimiento, neto y estado del endgame.
  - «Mapa» (o tecla M; con mando, cruceta arriba) oculta o muestra el minimapa. Con mando, el botón X sigue usando los prompts sin tocar el mapa.
- [ ] **Minimapa abajo a la derecha:** se ven los 4 trabajos con su nombre, la tienda, «Tu estudio» y tu punto blanco, que se mueve contigo. El norte queda arriba.
- [ ] **Panel de trabajo:**
  - Al fichar aparece abajo a la derecha con la tarea, «Tareas pagadas» y la barra «Ganado esta hora: X / tope», que suben con cada pago.
  - «Fichar salida» lo cierra.
- [ ] **Tienda:**
  - En un mostrador se abre con pestañas Ropa / Tecnología / Bebidas.
  - En la pestaña de otro mostrador, los botones dicen «Ve al mostrador»; al acercarte a ese mostrador se activan solos.
  - Alejarse de la tienda la cierra.
- [ ] **Reseteo:** con rango 4, morir en la calle muestra la pantalla «RESETEO TOTAL» con la explicación y el botón «Entendido».
- [ ] **Móvil (emulador):** los botones son más grandes y se pueden pulsar. El minimapa empieza oculto («Mapa» lo muestra) y no tapa el botón de saltar. Nada se sale de la pantalla en horizontal. Las palanquillas de la mezcla se arrastran con el dedo.
- [ ] **Minijuegos:** durante un minijuego (papas, bebida, mezcla), su panel queda por encima del HUD, del minimapa y del panel de trabajo.
- [ ] Sin errores rojos en Output.

### Fase 7 — Mezcla (EQ) en el estudio
- [ ] En tu estudio, junto a la mesa de mezclas, aparece «Mezclar». Al pulsarlo se abre el panel con 5 palanquillas (Sub, Bass, Mid, High-Mid, Air), la barra de calidad y «Terminar mezcla».
- [ ] La mesa del estudio de otro jugador no deja mezclar (sale un aviso). Lejos de tu mesa: «Acércate más».
- [ ] Al arrastrar una palanquilla (ratón o dedo) cambia de color: rojo (lejos), amarillo (cerca) o verde (en su punto). La barra de calidad sube y baja suavemente y muestra múltiplos de 5.
- [ ] «Terminar mezcla» antes de 20 s → «Sigue mezclando: puedes terminar en N s». Después de 20 s termina y aparece «Mezcla terminada: calidad X %. +Y de fama». La fama sube Y.
- [ ] Con calidad ≥ 80 % → aviso «¡Buena mezcla! Ingresos pasivos +15 % durante 10 min» (atributo de bonificación en el jugador).
- [ ] Con el buff de la bebida activo (Fase 5), el mensaje muestra «(bebida ×1.50)» y la fama es mayor.
- [ ] Volver a mezclar enseguida → «Espera un poco antes de repetir» (3 min). Cancelar no da nada ni activa esa espera.
- [ ] Dejar el panel abierto 150 s sin terminar → se cierra con «Se acabó el tiempo…» y sin fama. Alejarse de la mesa con el panel abierto lo cierra.
- [ ] Sin errores rojos en Output.

### Fase 6 — Zonas, PvP y reseteo
Probar con 2 jugadores (Test → Clients and Servers, 2 jugadores). Barra de comandos del **servidor**: `S` = `game.ServerScriptService.Server.Services`, `P1`/`P2` = `game.Players:GetPlayers()[1]`/`[2]`. Para subir de rango: `require(S.DataService).update(P1, function(d) d.rank = 4 end)`.
- [ ] En la entrada de cada parcela y de cada trabajo hay una placa verde en el suelo que dice «ZONA SEGURA». La plaza y las calles tienen los carteles «CALLE · PvP».
- [ ] Atributo `InSafeZone` del jugador (Properties → Attributes): `true` dentro de una parcela o un trabajo y `false` en la calle o la plaza (cambia en menos de 1 s).
- [ ] Cada jugador tiene la herramienta «Puños» (tecla 1). En la calle, golpear al otro de frente y de cerca le quita vida (unos 5 golpes lo matan). De lejos, de espaldas o tras una pared no hace nada.
- [ ] Si cualquiera de los dos está en zona segura, no hay daño y el atacante ve «Zona segura: aquí no se puede pelear.».
- [ ] Al reaparecer hay unos segundos de escudo (atributo `SpawnShieldUntil`): no se recibe daño. Golpear quita el escudo.
- [ ] Morir en la calle con rango 1–3 → no se pierde nada. Morir en una parcela o un trabajo con cualquier rango (p. ej. `P1.Character.Humanoid.Health = 0`) → no se pierde nada.
- [ ] Con rango 4, salir a la calle → aviso «Estás en la calle con rango 4…». Morir en la calle → «reseteo total»: dinero, fama y rango iniciales, sin ropa ni GPUs, parcela vacía (puede ser otra). Las cargas de bebida se conservan.
- [ ] Anti-abuso: el mismo jugador vuelve a matar en la calle a la víctima (otra vez con rango 4) antes de 30 min → la víctima no pierde nada y ve el aviso.
- [ ] Combat log: con rango 4, recibir un golpe en la calle y salir del juego antes de 15 s → al volver a entrar, el progreso está reseteado.
- [ ] Output: cada muerte deja una línea `[Reset] …` con rango, zona, asesino y resultado. Sin errores rojos.

### Fase 5 — Tienda, ropa, bebida y GPUs
Barra de comandos del **servidor**: `S` = `game.ServerScriptService.Server.Services`, `P` = `game.Players:GetPlayers()[1]`. Para tener dinero: `require(S.EconomyService).addMoney(P, 50000, "Admin:Test")`.
- [ ] En la plaza, en el solar naranja de la tienda, hay 3 mostradores con franja de neón y cartel (ROPA, TECNOLOGÍA y BEBIDAS) y una mesita de cristal morada (la barra pública). El cartel del solar dice «Ropa · Tecnología · Bebidas».
- [ ] Acercarse a un mostrador → «Comprar» → se abre el catálogo de ese mostrador con precio y rango. «Cerrar» o alejarse lo cierra.
- [ ] **Ropa**: comprar «Auriculares de estudio» → baja el dinero, aparece «Has comprado…» y el personaje lleva los auriculares. Con 2 jugadores (Test → Clients and Servers), el otro también los ve. El botón pasa a «Quitar»; quitar y volver a poner funciona. Reaparecer (morir) → se siguen viendo.
- [ ] Ropa con rango insuficiente (p. ej. «Fedora brillante» con rango 1) → el botón está desactivado; si se fuerza, el servidor responde «Necesitas rango 2…».
- [ ] Si alguna prenda no se ve, anotar su nombre en la sección 2: sus IDs de catálogo son de ejemplo (D-056).
- [ ] **GPUs**: en TECNOLOGÍA, comprar «GPU Básica» → aparece en el rack del estudio. Comprar otra con rango 1 → «El rack de tu estudio está lleno…» y no se cobra.
- [ ] **Bebida**: en BEBIDAS, comprar «Bebida Morada ×3» → «Tienes 3». Ir a la barra pública de la plaza o a la mesita del propio estudio → «Servir» → se abre el vaso con una zona verde. Mantener pulsado (espacio, clic o el botón) y soltar dentro de la zona verde → «¡Perfecto! Fama de mezcla ×1.50 durante 10 min»; atributos `Buff_StudioFame = 1.5` y `Buff_StudioFame_EndsAt` en el jugador. La carga baja a 2.
- [ ] Bebida: mantener pulsado sin soltar → «¡Se ha rebosado!» y se pierde la carga. Usar la mesita del estudio de otro jugador → «Esta barra es de otro estudio». Sin cargas → «No tienes cargas…». Abrir el vaso y no hacer nada 15 s (o pulsar «Cancelar» antes de servir) → se cierra sin gastar carga. Soltar el ratón fuera del botón también cuenta como soltar.
- [ ] Comprar más de 5 cargas → «No puedes llevar más de esto».
- [ ] Parar el Play: sin errores rojos en Output.

### Fase 4 — Trabajos
Barra de comandos del **servidor** durante el Play: `S` = `game.ServerScriptService.Server.Services`, `P` = `game.Players:GetPlayers()[1]`.
- [ ] Al sur de la avenida hay 4 locales sobre los solares verdes: un restaurante rojo con frente de cristal (COMIDA RÁPIDA), una obra vallada en naranja con pilas de tablones y un andamio (OBRA), un parque con 12 parches de césped, árboles y bancos (JARDINERÍA) y 3 casas blancas sin techo (LIMPIEZA DE CASAS). Cada local tiene un bloque verde de neón para fichar y nada tapa las puertas.
- [ ] Acercarse al bloque verde → sale «Fichar entrada/salida» → al usarlo aparece «Has fichado en …» y el atributo `ActiveJob` del jugador cambia. Volver a usarlo → «Has fichado la salida».
- [ ] Fichado en un trabajo, usar el bloque de otro → aviso «Ya estás fichado en …» y no cambia de trabajo.
- [ ] Dentro de cualquier local (y en tu estudio) el atributo `InSafeZone` del jugador es `true`; en la calle es `false`.
- [ ] Salir caminando del solar durante más de 10 s → aviso de fichaje automático de salida. Volver antes de 10 s → sigue fichado.
- [ ] **Comida rápida**: fichar y usar la estación amarilla «Echar papas» → se abre el minijuego. Mover la bolsa con A/D, con las flechas o tocando/clicando un carril. La bolsa se aplasta al atrapar y las papas falladas rebotan. Al terminar se ve la precisión y llega el pago («+N de dinero y +M de fama»; máximo 50 por turno). Las papas marrones (quemadas) restan.
- [ ] Comida rápida: con menos del 40 % de precisión no se cobra. Repetir antes de 15 s → «Espera un poco antes de repetir». Usar la estación sin fichar → «Primero ficha la entrada en este trabajo».
- [ ] **Obra**: al fichar se resaltan en amarillo los puntos azules. Recoger material → aparece un tablón delante del personaje, `CarryingMaterial = true` y se resalta un punto naranja. Entregarlo en ese punto → pago de 12. Salir del solar con el material en la mano → se cae al instante. Entregarlo en el otro punto naranja → «Esa no es tu tarea».
- [ ] Obra: con el material en la mano, morir o fichar la salida → el tablón desaparece y aparece «Se te ha caído el material». Teletransportarse con el material (en el servidor: `P.Character:PivotTo(<CFrame del punto naranja>)`) y entregar al instante → «Demasiado rápido…» y no hay pago.
- [ ] **Jardinería**: al fichar se resalta un parche. Mantener pulsado «Cortar césped» 2 s → el parche baja y amarillea, llega el pago y se resalta otro. Cortar un parche no resaltado → «Esa no es tu tarea». Pasado 1–1,5 min el parche vuelve a crecer.
- [ ] **Limpieza**: al fichar sale «Te toca la casa N: limpia las 5 manchas en 120 s» y aparecen 5 manchas oscuras resaltadas en esa casa. Mantener pulsado «Limpiar» en cada una → desaparece. Al limpiar las 5 → «¡Casa limpia!» y pago de 56. Luego se asigna otra casa libre.
- [ ] Limpieza: fichar la salida a medias → se cobran solo las manchas limpias (6 cada una). Dejar pasar 120 s → «Se acabó el tiempo» y cobra solo las hechas.
- [ ] Tope por hora: `require(S.JobService).pay(P, "Gardening", 5000, 0)` → solo concede hasta 4000; repetirlo → aviso de tope en el trabajo.
- [ ] Test → Clients and Servers con 2 jugadores en Limpieza: cada uno recibe una casa distinta y solo ve resaltadas sus manchas.
- [ ] Parar el Play: sin errores rojos en Output; `[MapBuilder] mapa generado` con menos de 6000 Parts.

### Fase 3 — Parcelas y estudio
- [ ] Vista previa (`MapBuilder.preview()`) o Play: en los 16 solares morados hay un estudio con muros, puerta hacia la calle, franja de neón, mesa de mezclas con pantalla, rack de 8 slots al fondo, sofá de 2 asientos y una mesita de cristal (LeanStation).
- [ ] Ningún mueble atraviesa un muro; se puede entrar y salir por la puerta sin atascarse. Los carteles `PARCELA N` se leen desde la calle (no los tapa el muro).
- [ ] Al dar Play el personaje aparece dentro de su estudio; Explorer → `Players.<jugador>` tiene `AssignedPlot = 1` y el cartel de esa parcela dice «Estudio de <nombre>». El resto dicen «Libre».
- [ ] Morir (Humanoid.Health = 0 en el servidor) → reaparece en su estudio.
- [ ] Barra de comandos del servidor: `require(S.EconomyService).addMoney(P, 2000, "Admin:Test")` y luego `require(S.StudioService).placeGpu(P, "Basic")` → aparece una GPU con luces en el slot 1 y una notificación. Repetirlo → devuelve `nil` (rango 1: 1 slot).
- [ ] Esperar ~1 minuto: `Money` baja por el mantenimiento (rango 1: ~10/min con una GPU) y el atributo `PassiveNetPerMinute` es negativo.
- [ ] Gastar todo el dinero (`trySpend` por el saldo exacto) y esperar 1 minuto → aviso «tus GPUs están en pausa», las luces de la GPU se apagan y `GpusPaused = true`. Volver a dar dinero → al siguiente minuto vuelven a encenderse.
- [ ] Test → Clients and Servers con 2 jugadores: cada uno en una parcela distinta y con su nombre en el cartel; al salir uno, su cartel vuelve a «Libre».
- [ ] `require(S.PlotService).resetPlot(P)` → el jugador pasa a otra parcela, la anterior queda «Libre» y sale el aviso de reseteo.

### Fase 2 — Economía, fama y rangos
Comandos en la barra de comandos del **servidor** durante el Play (`S` = `game.ServerScriptService.Server.Services`, `P` = `game.Players:GetPlayers()[1]`):
- [ ] `require(S.EconomyService).addMoney(P, 500, "Admin:Test")` → el atributo `Money` del jugador sube 500.
- [ ] `require(S.EconomyService).trySpend(P, 200, "Admin:Test")` → devuelve `true` y `Money` baja 200; con más de lo que tiene devuelve `false` y no cambia nada.
- [ ] `require(S.EconomyService).addMoney(P, 5000, "Prueba:X")` → solo concede 2000 (tope por defecto de una fuente desconocida); repetirlo da 0.
- [ ] `require(S.FameService).addFame(P, 300, "Admin:Test")` → `Fame = 300`, `Rank = 2` y aparece la notificación «¡Subes a rango 2: Promesa del barrio!».
- [ ] `require(S.FameService).addFame(P, 5000, "Admin:Test")` → el rango se queda en 2 (el 3 exige una GPU colocada), sin errores.
- [ ] Parar el Play: sin errores rojos en Output.
- [ ] Revisar `docs/BALANCE.md`: tabla de tiempo por rango y comprobaciones en «OK». Si algún ritmo no os convence, pedidlo en la sección 2 con la etiqueta `Balance`.

### Fase 1 — Datos del jugador (PR de la Fase 1)
- [ ] Play con `build.rbxlx` sin publicar → en Output sale `[DataStore] sin acceso a DataStore en Studio (...)` y `[DataService] store: Memory`, sin errores rojos.
- [ ] Durante el Play, Explorer → `Players.<tu jugador>` → Atributos: `Money = 0`, `Fame = 0`, `Rank = 1`, `DataLoaded = true`.
- [ ] Explorer → `ReplicatedStorage.Remotes.Data` contiene `Snapshot` y `RequestSnapshot` (RemoteEvent).
- [ ] Solo lectura: en la vista de cliente, cambia a mano el atributo `Money` del jugador a 999 → en la vista de servidor sigue en 0.
- [ ] En la barra de comandos del **servidor**: `require(game.ServerScriptService.Server.Services.DataService).update(game.Players:GetPlayers()[1], function(d) d.money += 100 end)` → el atributo `Money` pasa a 100 en servidor y en cliente.
- [ ] En la barra de comandos del **cliente**: `print(require(game.Players.LocalPlayer.PlayerScripts.Client.Controllers.DataController).get().money)` → imprime 100 tras el paso anterior.
- [ ] Al parar el Play no hay errores ni esperas largas (BindToClose termina en pocos segundos).
- [ ] (Opcional, place publicado con *Enable Studio Access to API Services*) Play → sumar 100 con el comando de arriba → Stop → Play de nuevo → `Money = 100` y `[DataService] store: DataStore` en Output.
- [ ] (Opcional, place publicado) Test → Clients and Servers con 2 jugadores: cada uno carga sus propios datos y salir de uno no afecta al otro.

### Fase 0 — Base y ciudad (PR #1, aún sin probar)
- [ ] Abrir `build.rbxlx` (artefacto de la CI) o conectar con `rojo serve` → pulsar Play → aparece la ciudad nocturna iluminada y el personaje aparece en el spawn morado de la plaza central.
- [ ] En Output, al dar Play: `[MapBuilder] mapa generado: N Parts en X ms` y `[Boot] servidor listo (N servicios)` (2 desde la Fase 1), sin errores rojos.
- [ ] Explorer → `Workspace.Map` tiene las carpetas `Streets`, `Plots`, `JobSites`, `Houses`, `Shops`, `SafeZones` y `Props`.
- [ ] Hay 16 solares con borde morado y cartel `PARCELA 1` … `PARCELA 16` (dos filas a cada lado de la avenida norte-sur, entre la calle norte y la avenida este-oeste).
- [ ] Hay 4 solares con borde verde al sur, con carteles `COMIDA RÁPIDA`, `OBRA`, `JARDINERÍA` y `LIMPIEZA DE CASAS`.
- [ ] En la plaza hay un solar con borde naranja y cartel `TIENDA`, el monumento de neón y 4 carteles rojos `CALLE · PvP` en sus accesos.
- [ ] Las farolas están encendidas a lo largo de las calles, ninguna flota, ninguna está en un cruce ni dentro de un solar.
- [ ] Los carteles se leen de noche y miran hacia la calle (no de espaldas).
- [ ] Caminar por el borde del mapa: los muros de límite impiden salir. Subir y bajar de aceras y plaza sin quedarse atascado.
- [ ] Explorer → `ReplicatedStorage.Remotes.Minigames` contiene `Request` y `Update` (RemoteEvent) durante el Play.
- [ ] Vista previa sin Play: en modo edición, en la barra de comandos, `require(game.ServerScriptService.Server.MapBuilder.MapBuilder).preview()` → aparece el mapa; `...MapBuilder).clear()` → desaparece.
- [ ] Respeto a modelos manuales: tras `preview()`, poner el atributo `ManualModel = true` a `Workspace.Map.Streets.Plaza`, borrar su hijo `Monument` y volver a ejecutar `preview()` → la plaza no se regenera y sale un `warn` avisando de que falta `Monument`. Volver a `clear()` (la plaza manual se conserva; bórrala a mano al terminar).
- [ ] Rendimiento: con Play normal la ciudad va fluida (Shift+F5 para ver FPS) y no hay saltos al caminar con StreamingEnabled.

## 2. Cambios / Bugs reportados por el Tester
<!-- Escribe aquí libremente: mapa, balance, UI, errores. Un punto por línea. -->

## 3. Estado / Respuesta de Claude Code
| ID | Estado | Respuesta | PR / commit |
|---|---|---|---|

## 4. Historial
<!-- Puntos cerrados de fases anteriores (checklist + reportes + respuestas). -->
