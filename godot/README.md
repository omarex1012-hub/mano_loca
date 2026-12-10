# Mano Loca en Godot

Versión principal del juego, hecha en Godot 4.7 (GDScript). La exportación web es el `index.html`
(y sus `index.*`) de la raíz del repo, que se sirve en https://omarex1012-hub.github.io/mano_loca/
La versión HTML anterior quedó en `/clasico/`.

## Qué hay

- `scripts/data.gd`: cartas, modos y reglas.
- `scripts/game.gd`: el motor (turnos, castigos, ruleta, bots, cortar, atrapar, puntos).
- `scripts/net.gd`: salas en línea por WebRTC. Usa el servidor público de PeerJS solo para que
  los navegadores se encuentren; el anfitrión corre la partida. Las salas de esta versión no se
  mezclan con las de la versión HTML.
- `scripts/main.gd`, `overlays.gd`, `card_view.gd`, `seat_view.gd`, `table_view.gd`: la mesa,
  las ventanas y el dibujo de las cartas (estilo clásico con reverso de Mano Loca).
- `scripts/sfx.gd`: efectos y música sintetizados, sin archivos de audio.

## Exportar a la web

```
godot --headless --export-release "Web" ../index.html
```

Hace falta tener las plantillas de exportación de Godot 4.7. La exportación es de un solo hilo,
así que funciona en GitHub Pages sin cabeceras especiales.

## Pruebas

- `godot --headless res://tests/bots.tscn`: 12 partidas solo de bots con cada modo.
- `godot res://tests/shot.tscn -- table /tmp/mesa.png`: captura de una escena (menu, table,
  setup, help, color, spy, gun, over, many).
- Para probar salas sin internet, se puede abrir el juego con `?senal=ws://localhost:9000/peerjs`
  y un servidor local que reenvíe los mensajes como el de PeerJS.
