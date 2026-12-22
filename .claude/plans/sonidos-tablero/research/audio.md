# Audio y verificación

- El JavaScript del tablero vive en `priv/static/assets/app.js`, donde se registran los hooks de LiveView. El layout ya carga ese archivo.
- Propuesta de alcance: sintetizar efectos breves en el navegador, habilitarlos mediante un botón y guardar la preferencia localmente. Mantener la retroalimentación visual como parte del flujo habitual.
- `game_live_feedback_test.exs` ya cubre arrastre válido e inválido, sincronización de duelo, pases y reapertura de partidas. `mix precommit` ejecuta compilación con advertencias como errores y las pruebas. Complementar con una prueba de audio real en navegador.
