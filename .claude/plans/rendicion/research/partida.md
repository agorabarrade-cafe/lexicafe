# Reglas y persistencia

- `Engine.active_player/2` exige turno activo y se reutiliza para jugar, pasar e intercambiar. La rendición necesita validar pertenencia, estado y versión sin exigir que sea el turno de quien se rinde.
- `Games` envía acciones al GenServer de la sala. `Server.mutate/3` serializa, persiste y difunde el cambio. Allí se puede rechazar una confirmación obsoleta aunque la vista todavía no haya recibido el aviso.
- El resultado actual se calcula por puntuación en `GameLive.winner_label/1`. Para rendición se necesita un resultado explícito con los asientos, ya que el rival puede llevar menos puntos. `Match.state` es un mapa. Se puede añadir un campo opcional y conservar la lectura de partidas antiguas.
- El motor ya permite reabrir una partida terminada a sus participantes. Una sala cerrada antes de recibir rival debe seguir rechazando incorporaciones.
