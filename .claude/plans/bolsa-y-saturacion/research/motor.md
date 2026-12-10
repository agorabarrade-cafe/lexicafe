# Distribución, reposición y cierre

- `TileBag.new/0` baraja 97 fichas de 25 letras. `Engine.new/4` reparte 7 y `Engine.join/2` reparte las siguientes 7 en duelo. La bolsa empieza con 90 en solo o en sala de espera y baja a 83 al entrar el rival.
- `Engine.place/3` repone hasta 7 con las fichas disponibles, reinicia el contador de pases y termina si se agotan la bolsa y el atril de quien jugó. El cambio conserva el número de fichas de cada zona y cuenta como turno sin jugada. El límite consecutivo es 2 en solo y 4 en duelo.
- `Rules.evaluate/2` exige continuidad, conexión y validez de todos los cruces. La cantidad de casillas vacías no indica cuántas jugadas son posibles.
- `Server.init/1` carga el estado persistido, incluida la bolsa, y guarda las mutaciones antes de difundirlas. Reducir la distribución predeterminada afecta a las salas nuevas sin alterar la integridad de las existentes.
