# Acción y confirmación

- `GameLive` muestra las acciones debajo del atril, el resultado en `#game-result` y la última jugada por separado. Conviene dejar «Rendirse» como última acción, con una confirmación explícita en contexto.
- El primer evento puede abrir la confirmación con la versión visible. Cancelar solo modifica la vista. Confirmar usa el token de sesión y la versión guardada en el socket.
- `apply_snapshot/2` limpia borrador, selección y feedback al cambiar la versión. Puede cerrar también una confirmación pendiente. Se debe evitar que el cierre de la partida muestre un aviso de turno.
- La confirmación debe ser alcanzable con teclado y recuperar el foco al cancelar. La opción inicial debe favorecer cancelar. Los botones deben tener IDs para probar ambos pasos.
