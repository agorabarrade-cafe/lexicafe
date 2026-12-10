# Progreso

- Started: P1-T1 · Ajustar la distribución.
- P1-T1 completada. Formato y compilación sin advertencias.
- Started: P1-T2 · Documentar reparto y cierre.
- P1-T2 completada. Formato, compilación estricta y 9 pruebas de reglas y LiveView correctas. Credo no está instalado. La prueba de reposición del motor esperaba 7 en lugar de 6 con una bolsa insuficiente, se corrige en P2-T1.
- Started: P2-T1 · Verificar reparto, conservación y reapertura.
- P2-T1 completada. Formato y compilación estricta correctos. 14 pruebas de motor y LiveView pasaron.
- Started: P2-T2 · Verificar cierre y sincronización en un tablero denso.
- P2-T2 completada. Formato, compilación estricta y 20 pruebas dirigidas correctas.
- Started: P2-T3 · Ejecutar partidas completas y precommit.

### Partidas completas

Se crearon dos salas nuevas con la API `Games`, PostgreSQL y el diccionario extendido local. Un buscador recorrió palabras alineadas que podía formar cada atril. El motor validó los cruces y se eligió la jugada de mayor puntuación. Semillas de barajado solo `{21, 34, 55}` y duelo `{89, 144, 233}`.

| Modo | Turnos | Fichas colocadas | Bolsa al cierre | Motivo |
| --- | ---: | ---: | ---: | --- |
| Solo | 21 | 72 | 0 | Bolsa y atril agotados |
| Duelo | 25 | 60 | 0 | Cuatro pases consecutivos |

El duelo tuvo 21 jugadas válidas antes del bloqueo. Ambas partidas repartieron la bolsa completa. Se mantuvo el reparto propuesto con base en estas dos partidas automatizadas.

- `mix precommit` ejecutó 27 pruebas. Las cinco del lobby fallaron porque falta `lazy_html` en las dependencias de pruebas. Las otras 22 pasaron.
- La comprobación visual quedó pendiente porque el entorno no expuso un navegador. El render y la sincronización se verificaron con dos sesiones de prueba.
- Credo no está instalado en el proyecto.
- BLOCKED P2-T3: pendiente autorización para declarar LazyHTML como dependencia solo de pruebas.
