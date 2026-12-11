# Colocación táctil y recolocación de fichas

## Resultado

En teléfonos y tabletas, arrastrar una ficha del atril a una casilla vacía o mover una ficha provisional a otra casilla vacía. La jugada y sus puntos se actualizan al soltar. Con ratón, teclado o toque breve se conserva la interacción actual. Con ratón, una ficha provisional se puede devolver al atril con un clic y volver a colocar mediante la selección habitual.

La recolocación directa se limita al borrador del turno activo. Una ficha confirmada permanece fija. Una suelta inválida conserva la ficha en su origen.

## Mapa de interacción

| Origen | Acción | Destino | Resultado |
| --- | --- | --- | --- |
| Atril | Clic o toque breve | Casilla libre con otro clic o toque | Se coloca la última ficha seleccionada |
| Atril | Arrastre táctil | Casilla libre | Se coloca la ficha arrastrada |
| Tablero provisional | Arrastre táctil | Otra casilla libre | Se mueve la misma ficha |
| Tablero provisional | Clic o toque breve | Atril | La ficha queda disponible para volver a seleccionarla |
| Origen movible | Arrastre táctil | Casilla ocupada, mismo origen, fuera del tablero o cancelación | Se conserva el estado |

El navegador muestra el gesto y envía un evento al soltar. `GameLive` valida y modifica el borrador. El render vuelve a evaluar la jugada y `Games.place` recibe las posiciones finales al confirmar.

## Fase 1 · Estado de la jugada

- [x] **[liveview] Validar y aplicar la suelta en `lib/lexicafe_web/live/game_live.ex`.** Identificar el origen por índice de atril o posición provisional y enviar la versión de partida renderizada. Para una ficha del tablero, comprobar también el índice que ocupaba el origen al iniciar el gesto. Validar turno, versión, índices, disponibilidad del origen y destino vacío en tablero y borrador. Aplicar la recolocación con una sola actualización del mapa. Consumir únicamente la selección de la ficha que sale del atril y reutilizar las actualizaciones de actividad y vista previa. Conservar la confirmación mediante `Games.place`. Validado con compilación y pruebas de GameLive.

## Fase 2 · Interacción y diseño adaptable

- [x] **[liveview] Conectar el gesto en `priv/static/assets/app.js`.** Registrar un hook en un ancestro estable del tablero y el atril. Exponer el origen, los destinos y la versión mediante atributos de datos. Distinguir un toque de un arrastre con un umbral de movimiento y activar el gesto por tipo de puntero. Usar captura de puntero y detección de casilla por coordenadas de viewport. Mostrar una ficha flotante que deje visible la casilla resaltada y permita detectar elementos debajo. Enviar una sola suelta y suprimir solo el clic generado por ese arrastre. Limpiar el estado visual al cancelar, perder captura, cambiar de turno o desmontar el hook. Las casillas vacías deben poder detectarse durante el arrastre aunque el botón esté deshabilitado para clic. Hook integrado y sintaxis validada. La prueba táctil en navegador sigue pendiente.
- [x] **[liveview] Ajustar el tablero y el atril en `priv/static/assets/style.css`.** Usar el ancho disponible en teléfonos y comprobar que en tabletas y pantallas bajas haya un recorrido práctico entre el atril y el tablero. Reducir márgenes y separaciones donde ayude a mantener visibles las once columnas. Dar a cada casilla toda su superficie como destino y mantener visibles sus bordes bajo el dedo. Aplicar `touch-action` a fichas movibles y conservar zonas de desplazamiento. Si el atril y la fila objetivo quedan fuera de vista por la altura, incorporar desplazamiento vertical al acercar la ficha a un borde durante el gesto. Chrome mostró las 11 columnas sin desbordamiento horizontal en los 10 tamaños.

## Fase 3 · Verificación

- [x] **[liveview] Cubrir la colocación y recolocación en pruebas de LiveView.** Usar `rack-N` y `cell-N` para comprobar destino, liberación del origen, uso único del índice, actualización de vista previa y confirmación en la posición nueva. Cubrir letras repetidas, casillas ocupadas o confirmadas, índices inválidos y eventos obsoletos o fuera de turno. Verificar el flujo de clic y la selección para intercambio. 8 pruebas de GameLive, 0 fallos con PostgreSQL aislado.
- [ ] **[liveview] Verificar dimensiones y gestos en navegador.** Probar anchos de 320, 375 y 430 px para teléfonos y de 768 y 1024 px para tabletas, en vertical y horizontal. Comprobar Safari en iOS o iPadOS y Chrome en Android, además de ratón y teclado en escritorio. Incluir extremos del tablero, cancelación, desplazamiento, toque breve, cambio de orientación y ausencia de eventos duplicados. Registrar qué casos se verificaron en dispositivo y cuáles se emularon. [BLOCKED] La emulación táctil vía CDP no entregó eventos de puntero al tablero. Falta completar la validación táctil, de teclado y en iOS/Android.
- [x] **[liveview] Ejecutar las comprobaciones del proyecto.** Consultar la ayuda de las tareas Mix, verificar sintaxis de JS con `node --check priv/static/assets/app.js`, revisar formato de los archivos Elixir cambiados y ejecutar `mix precommit`, que compila con advertencias como errores y ejecuta la suite. Ejecutar Credo si está disponible en el proyecto. Pasaron el formato, la compilación, la sintaxis de JavaScript y mix precommit (30 pruebas, 0 fallos). Credo no figura como dependencia.
