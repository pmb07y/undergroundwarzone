# Fase 9 — Pulido y QA

## Qué se hizo
- **Seguridad:** revisión de cada remote y de cada entrada del cliente frente a la checklist de la sección 8. El resultado está en `docs/SECURITY.md`. Las 5 rutas cliente→servidor pasan por rate limit, comprobación de tipos y validación en el servidor. No hay RemoteFunctions. Las compras son transaccionales.
- **Mapa:**
  - No había puntos `Mapa` del Tester pendientes.
  - Presupuesto estimado: ~1000 Parts de 6000.
  - Rescate al caer del mapa: vuelves a tu estudio sin morir.
  - «Volver al estudio» para quien se atasca. Sustituye al botón Reiniciar de Roblox, que en la calle con rango ≥ 4 provocaría un reseteo total.
- **Balance:** la simulación cumple los 9 objetivos, incluida la comprobación de endgame. No hizo falta cambiar números (D-072).
- **QA:** plan de prueba final con 2 o más jugadores. Cubre PvP frente a zona segura, la muerte con rango 3 y con rango 4, los 4 trabajos, los 3 minijuegos, la desconexión a mitad de una compra, el servidor lleno, el rescate y el botón Reiniciar.
- **README final:** instalación (rokit, wally, `rojo serve`, 16 jugadores máximo), verificación, cómo prueba el Tester un PR (también con varios jugadores), cómo usar `docs/QA.md`, vista previa del mapa, sustitución de un edificio por un modelo hecho a mano, controles y documentación.

## Verificación
- stylua, selene y luau-lsp en modo estricto: sin errores.
- Tests de lune: 176/176.
- Balance: en OK. `rojo build`: correcto.
- **Revisión independiente:** encontró 2 problemas medios y 7 menores, todos corregidos.
  - **Medios:**
    - Caer del mapa servía para huir de una pelea. Ahora, con daño PvP reciente, la caída mata y se aplica la regla 2.2.
    - El rescate sin parcela recargaba el personaje, lo que borraba el último golpe y daba escudo. Ahora mueve al personaje al spawn de la calle.
  - **Menores:**
    - «Volver al estudio» ahora va ligado al personaje que lo pide.
    - Ya no se repite el aviso de caída.
    - Pasos de QA que no se podían hacer: comando de caída, rango 3 y servidor lleno.
    - Texto de la espera.
    - Línea demasiado larga.
    - Matices en `SECURITY.md`.

## Riesgos
Ver `docs/SECURITY.md` (riesgos aceptados) y `docs/reports/RESUMEN_FINAL.md`.

## Decisiones
D-071 y D-072.
