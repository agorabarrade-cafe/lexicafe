# Sonidos para los movimientos del tablero

Agregar efectos cortos y diferenciables en práctica y duelo, con un control de sonido accesible en el tablero. El sonido comienza desactivado y la preferencia se guarda en el navegador.

## Fase 1 · Eventos y reproducción

- [x] [liveview] Emitir un efecto al colocar o recolocar una ficha, con el mismo clic suave para toque y arrastre. Usar un efecto más corto al devolver una ficha o limpiar un borrador con fichas. Emitir únicamente después de una modificación aceptada.
- [x] [liveview] Dar a la palabra aceptada un acorde breve, al cambio de fichas un repique y al pase un tono descendente. Usar un tono suave de error si el servidor rechaza la confirmación. En duelo, usar un aviso propio cuando llega el turno tras el movimiento del rival. Emitir los sonidos de turno según el avance de versión y reproducir un solo efecto por acción en cada sesión, incluso si también llega el mensaje de PubSub. Abrir o recargar una partida debe ser silencioso.
- [x] [liveview] Agregar el botón de sonido y registrar un hook en `priv/static/assets/app.js`. Generar los efectos con Web Audio, usar volumen bajo y activar o reanudar el contexto a partir de una interacción de la persona. Si el navegador restringe el audio o el almacenamiento local, el tablero debe seguir respondiendo. Mantener el estado del botón visible y accesible.

Flujo del tablero → LiveView valida y aplica → el hook recibe el efecto → el navegador lo reproduce si el sonido está habilitado.

## Fase 2 · Verificación

- [x] [liveview] Ampliar las pruebas de retroalimentación para comprobar eventos en colocación, retiro y confirmación, silencio al soltar en una casilla ocupada o al reabrir una partida y ausencia de duplicados con dos sesiones. Verificar también cambio, pase y rechazo de palabra.
- [x] Verificar en navegador con sonido activado y desactivado, mediante toque y arrastre y en un duelo con dos clientes. Comprobar la preferencia tras recargar y la distinción entre efectos. Formatear los archivos Elixir modificados y ejecutar `mix precommit`.
