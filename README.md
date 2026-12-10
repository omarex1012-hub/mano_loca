# Mano Loca

El juego está hecho en Godot 4.7: el código vive en [`godot/`](godot/) y su exportación web es el `index.html` de la raíz. La versión anterior en HTML/TypeScript sigue en `src/` y se puede jugar en https://omarex1012-hub.github.io/mano_loca/clasico/ (`npm run build` la genera en `clasico/index.html`).

Juego de cartas de descarte para jugar con amigos, cada quien desde su teléfono o computadora.

- **Jugar:** https://omarex1012-hub.github.io/mano_loca/
- **En línea:** uno crea una sala, comparte el código de 5 letras (o la liga) y los demás entran desde la página de inicio.
- La conexión es directa entre navegadores (WebRTC con [PeerJS](https://peerjs.com)); el anfitrión corre la partida. No hace falta servidor propio.
- Si alguien se desconecta, un bot juega por esa persona hasta que vuelva a entrar con el mismo nombre.
