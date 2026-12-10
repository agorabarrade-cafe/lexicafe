# Investigación

- [x] Coordenadas y persistencia de la jugada. Ver [motor](research/motor.md).
- [x] Actualización de ambos tableros y caducidad. Ver [LiveView](research/liveview.md).

Decisión: resaltar las palabras completas, incluidos los cruces y las fichas que ya estaban en el tablero. Reutilizar los 4 segundos del aviso de turno.

### DEAD-END · Navegador móvil
El servidor local y la sala de prueba respondieron, pero el host del navegador y el descubrimiento de apps no estuvieron disponibles.

### HANDOFF · Resaltado de jugada
Estado: 3/4 tareas. P3-T1 conserva únicamente la revisión visual móvil como pendiente.
Próximo paso: abrir una sala de prueba con un cruce, reducir la ventana a ancho móvil y comprobar contraste, legibilidad, dimensiones y caducidad. La cobertura automatizada usa los callbacks de LiveView, PubSub y selectores Floki porque el proyecto no tiene `lazy_html`.
