# Jugada y LiveView

- `GameLive` guarda el borrador como un mapa de posición a índice de atril. El clic en el atril alterna selección múltiple y el clic en una casilla libre usa el último índice seleccionado. El clic en una provisional la devuelve al atril.
- El render calcula palabras y puntos desde el borrador con `Rules.evaluate`. La confirmación convierte el mapa en colocaciones para `Games.place`. La recolocación provisional puede resolverse en el mismo LiveView.
- `game_live_feedback_test.exs` cubre confirmación, práctica y sincronización de duelos. Los botones ya tienen IDs `rack-N` y `cell-N`.
