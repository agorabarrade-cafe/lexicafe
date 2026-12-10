# Coordenadas y persistencia

- `Rules.check_words/3` ya obtiene recorridos completos de posiciones para la palabra principal y cada cruce. Los usa para validar y puntuar, y luego devuelve solo los textos, el tablero y el puntaje.
- `Engine.place/3` construye el mapa JSON de última jugada, lo guarda también en el historial e incrementa la versión. Pasar y cambiar fichas ya reemplazan ese mapa con un resumen sin coordenadas.
- `Engine.public_view/2` ya entrega la última jugada a ambos jugadores. Se puede añadir una clave opcional al mapa JSON existente, sin migración, sin consultar el diccionario por segunda vez y sin exponer el atril ni el borrador.
