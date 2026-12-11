# Rendirse y cerrar una partida

## Resultado

«Rendirse» aparece como última acción de una partida abierta. Al activarla se explica la consecuencia y se ofrecen «Cancelar» y «Confirmar rendición». Solo la confirmación cierra la partida. Ambos jugadores ven el cierre y pueden consultar el resultado al reabrir la sala.

| Estado | Consecuencia al confirmar |
| --- | --- |
| Duelo iniciado | Gana el rival aunque tenga menos puntos. Cualquiera de los dos puede rendirse desde su sesión, incluso fuera de su turno. |
| Práctica | Termina la sesión con la puntuación lograda y sin declarar ganador. |
| Sala en espera | El anfitrión puede cerrar la sala sin ganador. El enlace deja de admitir incorporaciones. |
| Partida terminada | La acción queda oculta y cualquier intento tardío se rechaza. |

## Flujo

1. El jugador pulsa «Rendirse». LiveView abre la confirmación y registra la versión visible de la partida.
2. «Cancelar» cierra la confirmación, conserva el borrador y devuelve el foco a «Rendirse».
3. «Confirmar rendición» envía al servidor la identidad de sesión y la versión registrada. Si el estado cambió mientras se decidía, se cierra la confirmación para que el jugador revise el nuevo estado antes de volver a intentarlo.
4. El servidor persiste el cierre y lo difunde. La vista anuncia el resultado, limpia el borrador y deshabilita las jugadas.

## Fase 1 · Motor y sincronización

- [x] **[game] Definir la transición en `Engine`.** Validar pertenencia, estado abierto y versión esperada. Terminar de inmediato, registrar el motivo y el asiento del jugador que se rindió, y registrar el asiento ganador cuando exista rival. Incrementar la versión una sola vez y conservar tablero, atriles, bolsa y puntuación. Publicar el resultado sin exponer identificadores de sesión. Leer el campo opcional para que partidas antiguas mantengan sus resultados por puntuación. Resultado persistido por asiento y lectura compatible con partidas anteriores.
- [x] **[ecto] Conectar `Games` y `Game.Server`.** Reutilizar la ruta serializada de mutación, persistencia y PubSub. El estado se guarda en el mapa existente. Verificar que una confirmación simultánea con una jugada, incorporación o cierre solo se aplica si coincide con la versión vigente, y que una repetida no genera una segunda escritura. La mutación serializada pasa las pruebas de incorporación, jugada y confirmación simultáneas.

## Fase 2 · Confirmación y resultado

- [x] **[liveview] Añadir la última acción y confirmar explícitamente.** Dar IDs estables a la acción y a los controles. Mostrar el efecto concreto según el modo, enfocar «Cancelar» al abrir y permitir salir con Escape y teclado. Conservar borrador, selección y partida al cancelar. Validar que exista una confirmación abierta antes de procesar el evento final y cerrarla cuando se actualice la versión. Diálogo modal con Escape, foco inicial en Cancelar y restauración de foco verificados en Chrome.
- [x] **[liveview] Mostrar el cierre para cada participante.** En el duelo mostrar la rendición y el ganador; en práctica mostrar los puntos logrados y en espera indicar que se cerró la sala. Mantener visible la última jugada confirmada si existe. Limpiar borrador, selección, actividad y realce provisional sin anunciar un nuevo turno. Revisar el texto de ayuda donde se enumeran las formas de terminar. Resultado sincronizado, última palabra conservada y borrador limpio al cerrar.

## Fase 3 · Pruebas

- [x] **[game] Cubrir reglas y compatibilidad.** Probar victoria del rival aun cuando vaya perdiendo, rendición fuera de turno, práctica, sala en espera, visitante ajeno, partida terminada, versiones obsoletas y confirmación repetida. Comprobar que se reabra el resultado persistido y que los cierres por pases o agotamiento sigan usando la puntuación. Motor y persistencia verificados con pruebas de concurrencia y reapertura tras reinicio.
- [x] **[liveview] Probar los dos pasos y ejecutar las comprobaciones.** Cubrir apertura y cancelación sin mutación, confirmación con propagación al rival, evento final sin confirmación abierta, cambio de estado con confirmación visible y restauración de foco. Verificar en navegador con teclado y toque. Consultar la ayuda de Mix, ejecutar formato sobre archivos modificados, compilar con advertencias como errores y ejecutar `mix precommit`. Ejecutar Credo si el proyecto lo tiene disponible. Formato y compilación correctos, 39 pruebas de precommit y flujo de teclado y toque en Chrome. Credo no está instalado.
