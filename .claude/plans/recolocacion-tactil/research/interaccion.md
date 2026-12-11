# Interacción y dimensiones

- `priv/static/assets/app.js` registra los hooks del LiveSocket. `style.css` contiene la cuadrícula 11 × 11, el ancho máximo de página de 640 px y ajustes a 380 y 700 px. En 320 px cada celda dispondría de menos de 30 px incluso sin márgenes.
- Atril y tablero son secciones vecinas. Conviene delegar eventos desde un ancestro estable y mantener la representación flotante fuera del árbol que actualiza LiveView.
- La captura del puntero mantiene la secuencia fuera del origen. Se necesita detectar el destino con coordenadas de viewport y aplicar `touch-action` desde el inicio solo a las fichas movibles. [Pointer Events](https://developer.mozilla.org/en-US/docs/Web/API/Pointer_events) · [touch-action](https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/Properties/touch-action)
