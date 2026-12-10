class_name SeatView
extends Control
## Asiento de un jugador: luz con su inicial, nombre, cuántas cartas tiene y etiquetas.

const FONT := preload("res://fonts/LilitaOne-Regular.ttf")
var pname := ""
var count := 0
var bot := false
var on := false
var out := false
var lost := false
var tag := ""
var light := Color.WHITE
var pulse := 0.0
var f: FontVariation = UITheme.body(800)

func setup(p: Dictionary, i: int, turn: bool, tagtxt: String) -> void:
	pname = p.name
	count = p.hand.size()
	bot = p.bot
	out = p.out
	lost = p.get("lost", false)
	on = turn
	tag = tagtxt
	light = Color(ML.LIGHTS[i % 8])
	tooltip_text = pname + (" (bot)" if bot else "")
	queue_redraw()

func _process(delta: float) -> void:
	if on:
		pulse += delta * 3.0
		queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	var alpha := 0.45 if out else 1.0
	var bg := UITheme.box(Color(0.06, 0.03, 0.1, 0.82 * alpha), int(h / 2), 3 if on else 1, light if on else Color(1, 1, 1, 0.15), 0)
	if on:
		var g := 0.5 + 0.5 * sin(pulse)
		draw_style_box(UITheme.box(Color(light, 0.0), int(h / 2) + 6, 6, Color(light, 0.25 + 0.3 * g), 0), Rect2(Vector2(-6, -6), size + Vector2(12, 12)))
	draw_style_box(bg, Rect2(Vector2.ZERO, size))
	var lr := h * 0.36
	var lc := Vector2(h / 2.0, h / 2.0)
	draw_circle(lc, lr, Color(light, alpha) if on or not out else Color(0.3, 0.3, 0.3))
	if on:
		draw_arc(lc, lr + 3, 0, TAU, 32, Color.WHITE, 2.0, true)
	var ini := "B" if bot else (pname.strip_edges().left(1).to_upper() if pname.strip_edges() != "" else "?")
	if bot:
		_robot(lc, lr)
	else:
		CardView.text_c(self, ini, lc, int(lr * 1.25), Color("#1a1024"), 0)
	var fs := int(clampf(h * 0.36, 12, 18))
	var name_w := w - h - 44
	var nm := pname
	while nm.length() > 3 and f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > name_w:
		nm = nm.left(nm.length() - 2) + "…"
		nm = nm.replace("……", "…")
	draw_string(f, Vector2(h * 0.95, h / 2.0 + fs * 0.36), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, alpha))
	# cuántas cartas tiene
	var bc := Vector2(w - 20, h / 2.0)
	draw_circle(bc, 15, Color("#ffd166") if count == 1 and not out else Color(1, 1, 1, 0.14))
	CardView.text_c(self, "×" if out else str(count), bc, 17, Color("#2a1300") if count == 1 and not out else Color.WHITE, 0)
	if tag != "":
		var tw := f.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 14
		var tr := Rect2(Vector2(w / 2.0 - tw / 2.0, -14), Vector2(tw, 20))
		draw_style_box(UITheme.box(Color("#ffd166") if tag == "¡Última!" else Color("#3b2a5a"), 10, 0, Color.WHITE, 0), tr)
		draw_string(f, tr.position + Vector2(7, 15), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#2a1300") if tag == "¡Última!" else Color("#ffd166"))

func _robot(c: Vector2, r: float) -> void:
	var dark := Color("#1a1024")
	draw_rect(Rect2(c + Vector2(-r * 0.55, -r * 0.4), Vector2(r * 1.1, r * 0.85)), dark, false, 2.0)
	draw_circle(c + Vector2(-r * 0.25, 0), r * 0.13, dark)
	draw_circle(c + Vector2(r * 0.25, 0), r * 0.13, dark)
	draw_line(c + Vector2(0, -r * 0.4), c + Vector2(0, -r * 0.7), dark, 2.0)
	draw_circle(c + Vector2(0, -r * 0.72), r * 0.1, dark)
