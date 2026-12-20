# Fase 6 — Zonas, PvP y reseteo

## Qué se hizo
- **Zonas seguras (2.1):** son seguras las `Bounds` de las 16 parcelas, las `JobZone` de los trabajos y cualquier Part con tag `SafeZone`. Todo lo demás es calle (también la plaza y la tienda).
  - `ZoneService` usa una consulta espacial (`GetPartBoundsInBox` filtrada a esos volúmenes) cada medio segundo y escribe `InSafeZone` en el jugador. Solo lo escribe el servidor.
- **Mapa:** una placa verde «ZONA SEGURA» en el suelo, a la entrada de cada parcela y de cada trabajo. Los carteles «CALLE · PvP» ya estaban.
  - El contrato comprueba que cada solar seguro queda cubierto entero y que los volúmenes se pueden consultar.
- **Combate:** herramienta «Puños» en cada personaje. El servidor elige a quién golpea:
  - el más cercano dentro de 7 studs, de frente y sin paredes en medio;
  - con cooldown;
  - sin daño si cualquiera de los dos está en zona segura o si la víctima tiene escudo de reaparición.
- **Reseteo (2.2):** al morir, el servidor mira dónde estaba el personaje y su rango. Solo en la calle y con rango ≥ 4 hay reseteo total:
  - dinero, fama y rango iniciales;
  - sin ropa, GPUs ni mejoras;
  - sin buffs;
  - parcela limpia.

  En los demás casos no se pierde nada.
  - Se apuntan muertes, kills y resets. Cada muerte deja una línea `[Reset]` en Output y el dinero perdido queda en el log de economía.
- **Protecciones (en `Config/Combat`):**
  - Escudo de 8 s al reaparecer.
  - Aviso al salir a la calle con rango ≥ 4.
  - Combat log: salir del juego en la calle con daño reciente cuenta como muerte.
  - Anti-abuso: el mismo atacante no puede resetear a la misma víctima más de una vez cada 30 min.

## Verificación
- stylua y selene: sin errores. luau-lsp en modo estricto: sin errores.
- Tests de lune: 153/153. Incluyen la tabla de zona × rango completa, la regla de daño, el anti-abuso, el combat log, el borrado y el presupuesto de Parts.
- Balance: sin cambios. `rojo build`: correcto.
- **Revisión independiente:** 1 problema importante y 11 menores. Todos corregidos salvo dos, que quedan como riesgos.
  - El importante: salir del juego en la pantalla de muerte contaba la muerte dos veces.
  - Menores corregidos:
    - Las zonas invisibles tapaban la línea de visión.
    - El objetivo elegido podía estar en zona segura aunque hubiera otro válido.
    - Las ventanas del combat log y de la atribución no coincidían.
    - El combat log usaba el atributo con retraso.
    - El aviso de calle salía al entrar al juego y se repetía.
    - Se teletransportaba el cadáver.
    - El registro anti-abuso crecía sin límite.
    - El cierre del servidor contaba como combat log.
    - El dinero perdido no quedaba en el log de economía.

## Riesgos
- Las posiciones las envía el cliente, como en cualquier juego de Roblox. Un cliente con trampas podría teletransportarse para golpear o para morir dentro de una zona segura. Queda pendiente un anti-teleport.
- Los kills no tienen límite: se pueden farmear con una cuenta secundaria. Hoy es solo una estadística.
- El registro anti-abuso es por servidor: no se comparte entre servidores.

## Decisiones
D-060 a D-064 en `docs/DECISIONS.md`.

## Qué debe probar el Tester
La sección «Fase 6» de `docs/QA.md`.
