# Entrega y caducidad

- `Game.Server.persist/2` guarda la partida y publica `:game_updated`. La respuesta de la jugada actualiza a quien la envió vía `apply_move/2`; el rival recibe el cambio y solicita su snapshot.
- `GameLive.update_turn_notice/2` reconoce el relevo en un duelo activo y usa un temporizador de 4 segundos. La referencia impide que una expiración anterior quite un aviso más reciente.
- Cada casilla tiene un ID estable. El marco usa colores propios de la vista previa del borrador. El resaltado debe ir dentro de la ficha confirmada y no afectar la cuadrícula ni reutilizar los colores de validación.
- `mix precommit` arrastra seis fallos conocidos: cinco pruebas de LiveView por `lazy_html` y una expectativa sobre el tamaño del atril. Hay que verificar el caso nuevo de forma aislada y comparar el resultado completo con esa línea base.
