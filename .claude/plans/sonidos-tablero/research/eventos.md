# Eventos del tablero

- `cell` y `drop_tile` validan antes de modificar el borrador. `update_draft/2` es el punto común para colocar, mover y retirar fichas. `clear` vacía el borrador por separado.
- `apply_move/2` recibe el resultado de confirmar, pasar o cambiar. `apply_snapshot/2` también recibe cambios por PubSub y filtra versiones ya aplicadas.
- El motor ya registra las posiciones de una palabra recién colocada. Las partidas históricas y las rendiciones pueden mostrar jugadas anteriores, por lo que el montaje o el texto de la última jugada no deben disparar audio.
