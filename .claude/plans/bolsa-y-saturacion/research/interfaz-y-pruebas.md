# Interfaz y pruebas

- `GameLive` muestra el recuento de `Engine.public_view/2`, ofrece Pasar turno durante el turno propio, deshabilita Cambiar si faltan fichas para la selección y muestra el resultado al cerrar.
- `engine_test.exs` cubre reposición, puntuación, alternancia, dos pases en solo, cambios múltiples y falta de fichas. Usa bolsas inyectadas, por lo que esas pruebas no fijan la distribución predeterminada.
- `rules_test.exs` y `game_live_feedback_test.exs` son los puntos de verificación de jugadas y sincronización del cierre. El README describe dos formas de terminar, pero no la cantidad inicial.
- `mix.exs` define `precommit` como compilación con advertencias tratadas como errores y ejecución de pruebas. `mix help precommit` falló en el entorno restringido al abrir el socket de Mix.PubSub. La revisión de esta fase se basó en el código.
