# Investigación

- [x] Distribución, reposición y cierre. Evidencia en research/motor.md.
- [x] LiveView y cobertura de reglas. Evidencia en research/interfaz-y-pruebas.md.

Propuesta inicial de 72 fichas para ambos modos. El límite conserva 49 casillas vacías como mínimo y reduce el máximo de ocupación del 80 % al 60 % aproximadamente. La conectividad real se comprueba con partidas de prueba.

### DEAD-END · Suite completa

`mix precommit` falla en las cinco pruebas del lobby que usan LiveViewTest y requieren LazyHTML. AGENTS.md pide autorización para instalar dependencias adicionales.

### HANDOFF · Bolsa y saturación

Estado: 4/5 tareas. P2-T3 tiene las dos partidas completas registradas, y queda pendiente repetir `mix precommit` tras resolver LazyHTML. Se verificaron 20 pruebas dirigidas, incluido el cierre sincronizado en dos sesiones. El host del navegador no estuvo disponible para una comprobación visual.

Próximo paso: con autorización para LazyHTML solo en pruebas, resolver la dependencia y ejecutar de nuevo `mix precommit` con la base local de pruebas `lexicafe_bolsa_test`.
