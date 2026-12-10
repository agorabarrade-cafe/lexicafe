# Reducir la saturación del tablero

Reducir de **97 a 72 fichas totales** en partidas nuevas de ambos modos. Con 7 fichas por atril, quedan **65 en solo o en espera** y **58 al completar el duelo**. En las 121 casillas del tablero quedarán al menos 49 vacías, aun si se colocan todas las fichas. Los cruces pueden bloquear una partida con espacio disponible, por lo que los pases mantienen su función de cierre.

## Fase 1 · Bolsa y reglas [COMPLETED]

- [x] [P1-T1] Ajustar la distribución en `TileBag`. Propuesta de 72 fichas, con 33 vocales y representación de las 25 letras actuales. — Distribución aplicada en TileBag.

  | Cantidad por letra | Letras |
  | --- | --- |
  | 9 | A, E |
  | 7 | O |
  | 4 | I, U, N, R, S |
  | 3 | L, T, D, C |
  | 2 | M, P |
  | 1 | B, G, V, H, F, J, Ñ, Q, X, Z, Y |

- [x] [P1-T2] Documentar el reparto en el README y explicar en la ayuda de la partida cómo cerrar cuando nadie logra colocar. Mantener los valores de letra, la bonificación de 35 puntos por jugar siete fichas, las reglas de cruce y el cierre a 2 turnos sin jugada en solo o 4 en duelo. Aplicar la nueva distribución al crear una sala y conservar los inventarios de las partidas guardadas. — README y ayuda contextual actualizados.

## Fase 2 · Verificación [BLOCKED]

- [x] [P2-T1] Probar las 72 fichas y los recuentos de bolsa tras cada reparto. Confirmar que bolsa, atriles y tablero conservan el inventario al unirse, jugar y cambiar fichas. Probar reposición parcial, cierre con bolsa y atril vacíos y apertura de un estado con inventario anterior. — Verificados reparto, conservación, reposición parcial, agotamiento y reapertura de 97 fichas.
- [x] [P2-T2] [liveview] Verificar una partida densa con casillas libres y sin jugadas para los atriles del escenario. Comprobar el cierre por pases, el cambio habilitado solo con fichas suficientes, el reinicio del contador con una jugada válida y el resultado sincronizado en ambas pantallas. — Dos sesiones verificadas con 57 casillas libres y sin jugadas posibles para los atriles del escenario.
- [ ] [P2-T3] [BLOCKED] Ejecutar `mix precommit` y jugar una partida en solo y otra en duelo hasta el final. Registrar fichas colocadas, fichas de bolsa al cierre y motivo de cierre. Si ambas se bloquean con una parte importante de la bolsa sin repartir o el duelo se acorta demasiado, revisar el reparto con esos resultados. — Partidas completas registradas en progress.md. Pendiente resolver cinco fallos del lobby por falta de LazyHTML y repetir precommit.

## Flujo

`TileBag` → `Engine.new/4` y `Engine.join/2` → estado persistido por `Games` y `Server` → `Engine.public_view/2` → bolsa, acciones y resultado en `GameLive`. Las acciones regresan por `Games` al motor, que valida el turno y delega palabras y puntuación en `Rules`.
