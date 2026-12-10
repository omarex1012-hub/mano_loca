# Mano Loca

Juego de cartas de descarte para jugar con amigos, cada quien desde su teléfono o computadora.

- **Jugar:** https://omarex1012-hub.github.io/mano_loca/
- **En línea:** uno crea una sala, comparte el código de 5 letras (o la liga) y los demás entran desde la página de inicio.
- La conexión es directa entre navegadores (WebRTC con [PeerJS](https://peerjs.com)); el anfitrión corre la partida. No hace falta servidor propio.
- Si alguien se desconecta, un bot juega por esa persona hasta que vuelva a entrar con el mismo nombre.

## Versión en Godot (en pruebas)

- **Jugar:** https://omarex1012-hub.github.io/mano_loca/juego/
- El código está en [`godot/`](godot/) y la exportación web en `juego/`. Mientras tanto, la versión de arriba sigue siendo la principal.
