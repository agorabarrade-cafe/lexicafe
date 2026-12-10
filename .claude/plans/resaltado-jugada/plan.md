# Resaltar las palabras de la jugada confirmada

Al confirmar una palabra, las fichas que forman esa palabra y sus cruces se resaltan en ambos tableros durante cuatro segundos. La persona que recibe el turno ve el aviso «¡Es tu turno!» durante el mismo intervalo. La persona que jugó ve el resaltado sin recibir el aviso de turno. Si la jugada termina la partida, ambos pueden identificar la jugada final.

**Flujo:** el motor valida y guarda las coordenadas → la respuesta actualiza al autor de la jugada y PubSub actualiza al rival → cada sesión muestra el resaltado, con el aviso de turno cuando corresponde → su temporizador lo retira.

## Fase 1 · Coordenadas de la jugada [COMPLETED]

- [x] [P1-T1][elixir] Exponer desde `Rules.evaluate/2` la unión sin duplicados de las posiciones de todas las palabras válidas. Incluir letras que ya estaban en el tablero y aprovechar los recorridos usados para puntuar. Guardar esas posiciones en la última jugada de `Engine.place/3`, disponible en las vistas de ambos jugadores. Tratar los registros históricos sin el campo como jugadas sin resaltado. Los pases, cambios de fichas y jugadas rechazadas no aportan posiciones. — `positions` reutiliza los recorridos y se guarda en `last` e historial.

## Fase 2 · Resaltado y relevo [COMPLETED]

- [x] [P2-T1][liveview] Procesar los snapshots de una jugada confirmada por la misma ruta en `apply_move/2` y `handle_info(:game_updated, ...)`. Usar un solo temporizador de cuatro segundos por sesión para retirar el resaltado y el aviso que correspondan. Distinguir la autoría del relevo. Detectar jugadas nuevas por la versión, sin reactivar el efecto con notificaciones duplicadas, al abrir o recargar una sala. Si llega una jugada más reciente, reemplazar el efecto e ignorar el vencimiento anterior. Mantener el aviso de turno tras un pase sin resaltar fichas. En práctica individual se muestra el resaltado sin aviso. — Ambas rutas aplican solo versiones nuevas y comparten una referencia de temporizador por sesión.
- [x] [P2-T2][liveview] Añadir un realce dorado de alto contraste dentro de las fichas confirmadas. Mantener legibles las letras y los puntos y evitar cambios de dimensión. Si se añade animación de entrada, respetar la preferencia de movimiento reducido. Conservar el uso actual del marco para indicar si el borrador es válido. — Fondo dorado y borde interior fijo con texto oscuro, sin animación.

## Fase 3 · Verificación [BLOCKED]

- [ ] [P3-T1][testing] [BLOCKED] Cubrir una palabra simple y un cruce que produzca dos palabras, incluyendo fichas antiguas y una intersección compartida. Verificar en dos sesiones que ambos tableros resaltan las mismas posiciones y que el receptor ve y pierde el aviso al mismo tiempo que el resaltado. Cubrir reenvío de eventos, temporizador anterior, recarga, paso de turno, modo individual, final de partida y registros antiguos sin posiciones. Revisar el tablero en móvil, compilar con advertencias como errores, revisar formato de los cambios y ejecutar `mix precommit`. Identificar cualquier fallo distinto de los seis preexistentes. — Pruebas, formato y compilación verificados. Pendiente la revisión visual móvil por falta de acceso al navegador.
