class_name CardView
extends BaseButton
## Una carta dibujada a mano: estilo clásico (óvalo blanco inclinado, número grande, esquinas)
## con el reverso de Mano Loca.

const FONT := preload("res://fonts/LilitaOne-Regular.ttf")
const RATIO := 1.5

var card = null  ## Diccionario de la carta, o null para el reverso.
var state := ""  ## "ok" se puede tirar, "no" no se puede, "" neutro.
var jump := false
var interactive := false
var lift := 0.0
var _lift_to := 0.0
var t := 0.0

func _init(c = null) -> void:
	card = c
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE

func set_card(c) -> void:
	var nc = c.duplicate() if c is Dictionary else null
	if str(nc) != str(card):
		card = nc
		queue_redraw()

func set_state(s: String, j := false) -> void:
	if s != state or j != jump:
		state = s
		jump = j
		queue_redraw()

func make_interactive() -> void:
	interactive = true
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _process(delta: float) -> void:
	var want := 0.0
	if interactive:
		if has_focus() or is_hovered():
			want = 0.16
		elif state == "ok":
			want = 0.06
	if absf(lift - want) > 0.002:
		lift = move_toward(lift, want, delta * 1.2)
		queue_redraw()
	if card != null and card.v == "+99":
		t += delta
		queue_redraw()

func _has_point(p: Vector2) -> bool:
	# la carta levantada sigue respondiendo en su lugar original y en la parte que sobresale
	return Rect2(Vector2(0, -size.y * lift), Vector2(size.x, size.y * (1.0 + lift))).has_point(p)

# ---------- dibujo ----------

static func col_of(c) -> Color:
	if c == null:
		return Color("#111")
	if c.v == "+99":
		return ML.CARD_COLORS.x
	return ML.CARD_COLORS.get(c.c, ML.CARD_COLORS[""])

func _sb(col: Color, r: float, border := 0.0, bcol := Color.WHITE) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(int(r))
	s.anti_aliasing = true
	if border > 0:
		s.set_border_width_all(int(border))
		s.border_color = bcol
	return s

static func oval(center: Vector2, rx: float, ry: float, rot: float, n := 48) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n:
		var a := TAU * k / n
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return pts

func _draw() -> void:
	var w := size.x
	var h := size.y
	var off := Vector2(0, -h * lift)
	var rect := Rect2(off, size)
	var r := w * 0.1
	# sombra
	draw_style_box(_sb(Color(0, 0, 0, 0.35), r), Rect2(off + Vector2(w * 0.03, h * 0.025), size))
	if interactive and state == "ok":
		draw_style_box(_sb(Color(1, 0.85, 0.3, 0.0), r + 4, 4, Color("#ffd166")), rect.grow(4))
	if card == null:
		draw_back(self, rect)
	else:
		draw_face(self, card, rect, t)
	if interactive and state == "no":
		draw_style_box(_sb(Color(0, 0, 0, 0.42), r), rect)
	if jump:
		draw_style_box(_sb(Color(0, 0, 0, 0), r + 3, 3, Color("#3dffb5")), rect.grow(3))
	if has_focus():
		draw_style_box(_sb(Color(0, 0, 0, 0), r + 6, 4, Color("#ffd400")), rect.grow(6))

static func _flat(col: Color, r: float, border := 0.0, bcol := Color.WHITE) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(int(r))
	s.anti_aliasing = true
	if border > 0:
		s.set_border_width_all(int(border))
		s.border_color = bcol
	return s

static func text_c(ci: CanvasItem, txt: String, center: Vector2, fs: int, col: Color, outline: int, ocol := Color(0, 0, 0, 0.85)) -> void:
	var sz := FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var pos := center + Vector2(-sz.x / 2.0, FONT.get_ascent(fs) - sz.y / 2.0)
	if outline > 0:
		ci.draw_string_outline(FONT, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline, ocol)
	ci.draw_string(FONT, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

static func draw_back(ci: CanvasItem, rect: Rect2) -> void:
	var w := rect.size.x
	var h := rect.size.y
	var r := w * 0.1
	ci.draw_style_box(_flat(Color.WHITE, r), rect)
	var inset := w * 0.06
	var inner := rect.grow(-inset)
	ci.draw_style_box(_flat(Color("#141018"), r * 0.7), inner)
	var c := rect.get_center()
	var ov := oval(c, w * 0.36, h * 0.4, deg_to_rad(28))
	ci.draw_colored_polygon(ov, Color("#e3262f"))
	ci.draw_polyline(ov + PackedVector2Array([ov[0]]), Color("#e3262f"), 1.0, true)
	ci.draw_set_transform(rect.position + (c - rect.position), deg_to_rad(-22), Vector2.ONE)
	var fs := int(w * 0.25)
	var ol := maxi(2, int(w * 0.06))
	text_c(ci, "MANO", Vector2(0, -fs * 0.42), fs, Color("#ffd400"), ol, Color("#141018"))
	text_c(ci, "LOCA", Vector2(0, fs * 0.5), fs, Color("#ffd400"), ol, Color("#141018"))
	ci.draw_set_transform(Vector2.ZERO)

static func draw_face(ci: CanvasItem, c: Dictionary, rect: Rect2, t := 0.0) -> void:
	var w := rect.size.x
	var h := rect.size.y
	var r := w * 0.1
	var wild := ML.is_wild(c)
	var col := col_of(c)
	var legend: bool = c.v == "+99"
	ci.draw_style_box(_flat(Color("#ffcf4a") if legend else Color.WHITE, r), rect)
	var inset := w * 0.06
	ci.draw_style_box(_flat(col, r * 0.7), rect.grow(-inset))
	var ctr := rect.get_center()
	var rot := deg_to_rad(28)
	var rx := w * 0.35
	var ry := h * 0.41
	if wild:
		# óvalo de cuatro colores, como los comodines de siempre
		var cols := [ML.CARD_COLORS.r, ML.CARD_COLORS.b, ML.CARD_COLORS.y, ML.CARD_COLORS.g]
		var n := 48
		for q in 4:
			var pts := PackedVector2Array([ctr])
			for k in range(q * n / 4, (q + 1) * n / 4 + 1):
				var a := TAU * k / n
				pts.append(ctr + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
			ci.draw_colored_polygon(pts, cols[q])
		var ov := oval(ctr, rx, ry, rot)
		ov.append(ov[0])
		ci.draw_polyline(ov, Color.WHITE, maxf(1.5, w * 0.025), true)
	else:
		var ov := oval(ctr, rx, ry, rot)
		ci.draw_colored_polygon(ov, Color.WHITE)
		ov.append(ov[0])
		ci.draw_polyline(ov, Color.WHITE, 1.0, true)
	var ink := Color.WHITE if wild else col
	var big := int(w * 0.5)
	var ol := maxi(2, int(w * 0.07))
	if ML.is_num(c.v):
		text_c(ci, c.v, ctr + Vector2(w * 0.015, h * 0.012), big, Color(0, 0, 0, 0.9), ol)
		text_c(ci, c.v, ctr, big, ink, ol, Color(0, 0, 0, 0.9))
		if c.v == "6" or c.v == "9":
			var y := ctr.y + big * 0.42
			ci.draw_line(Vector2(ctr.x - w * 0.12, y), Vector2(ctr.x + w * 0.12, y), ink, maxf(2, w * 0.035))
	elif ML.dv(c):
		var fs := int(w * (0.3 if c.v.length() > 2 else 0.38))
		text_c(ci, c.v, ctr + Vector2(w * 0.015, h * 0.012), fs, Color(0, 0, 0, 0.9), ol)
		text_c(ci, c.v, ctr, fs, ink, ol, Color(0, 0, 0, 0.9))
	else:
		var s := w * 0.016
		icon(ci, c.v, ctr + Vector2(w * 0.02, w * 0.02), s, Color(0, 0, 0, 0.8))
		icon(ci, c.v, ctr, s, ink)
	# esquinas
	var cs := int(w * 0.2)
	var tl := rect.position + Vector2(w * 0.19, h * 0.13)
	var br := rect.end - Vector2(w * 0.19, h * 0.13)
	for k in 2:
		var p := tl if k == 0 else br
		ci.draw_set_transform(p, PI if k == 1 else 0.0, Vector2.ONE)
		if ML.is_num(c.v) or ML.dv(c):
			var fs := cs if c.v.length() < 3 else int(cs * 0.75)
			text_c(ci, c.v, Vector2.ZERO, fs, Color.WHITE, maxi(1, int(w * 0.035)), Color(0, 0, 0, 0.8))
		else:
			icon(ci, c.v, Vector2.ZERO, w * 0.0058, Color.WHITE)
		ci.draw_set_transform(Vector2.ZERO)
	# marca de rareza: un rombo brillante arriba a la derecha
	var rar := ML.rarity(c)
	if rar != "":
		var gc: Color = {"rare": Color("#3fd0ff"), "epic": Color("#c77dff"), "leg": Color("#ffd400")}[rar]
		var g := rect.position + Vector2(w * 0.82, h * 0.1)
		var gs := w * 0.07
		var pulse := 0.75 + 0.25 * sin(t * 4.0)
		ci.draw_colored_polygon(PackedVector2Array([g + Vector2(0, -gs), g + Vector2(gs * 0.75, 0), g + Vector2(0, gs), g + Vector2(-gs * 0.75, 0)]), Color(gc, pulse))
		ci.draw_colored_polygon(PackedVector2Array([g + Vector2(0, -gs * 0.45), g + Vector2(gs * 0.3, 0), g + Vector2(0, gs * 0.45), g + Vector2(-gs * 0.3, 0)]), Color(1, 1, 1, 0.8))
	if c.get("copy", false):
		var cr := rect.grow(-w * 0.03)
		ci.draw_style_box(_flat(Color(0, 0, 0, 0), r, maxf(2, w * 0.03), Color("#ff7ae6")), cr)

## Íconos de las cartas especiales, en una cuadrícula de 40 x 40 centrada en `c`.
static func icon(ci: CanvasItem, kind: String, c: Vector2, s: float, col: Color) -> void:
	var P := func(x: float, y: float) -> Vector2: return c + Vector2(x - 20, y - 20) * s
	match kind:
		"skip":
			ci.draw_arc(P.call(20, 20), 13 * s, 0, TAU, 40, col, 5 * s, true)
			ci.draw_line(P.call(11, 29), P.call(29, 11), col, 5 * s, true)
		"rev":
			for k in 2:
				var rot := PI * k
				var cc := c
				var arc := PackedVector2Array()
				for i in 13:
					var a := deg_to_rad(200 + i * 10) + rot
					arc.append(cc + Vector2(cos(a), sin(a)) * 12 * s)
				ci.draw_polyline(arc, col, 4.5 * s, true)
				var end := arc[arc.size() - 1]
				var dirv := (arc[arc.size() - 1] - arc[arc.size() - 2]).normalized()
				var nrm := Vector2(-dirv.y, dirv.x)
				ci.draw_colored_polygon(PackedVector2Array([end + dirv * 6 * s, end + nrm * 5 * s, end - nrm * 5 * s]), col)
		"all":
			ci.draw_arc(P.call(20, 20), 10 * s, 0, TAU, 32, col, 4.5 * s, true)
			ci.draw_line(P.call(13, 27), P.call(27, 13), col, 4.5 * s, true)
			for k in 14:
				var a0 := TAU * k / 14
				ci.draw_arc(P.call(20, 20), 17 * s, a0, a0 + TAU / 28, 4, col, 2.5 * s, true)
		"dis":
			var back := PackedVector2Array([P.call(9, 7), P.call(25, 4.5), P.call(28.5, 24.5), P.call(12.5, 27)])
			ci.draw_colored_polygon(back, Color(col, col.a * 0.45))
			ci.draw_rect(Rect2(P.call(14, 9), Vector2(16, 20) * s), col)
			ci.draw_line(P.call(22, 31), P.call(22, 37), col, 3 * s, true)
			ci.draw_polyline(PackedVector2Array([P.call(18, 34), P.call(22, 38), P.call(26, 34)]), col, 3 * s, true)
		"trade":
			ci.draw_line(P.call(6, 14), P.call(29, 14), col, 4.5 * s, true)
			ci.draw_polyline(PackedVector2Array([P.call(24, 7), P.call(31, 14), P.call(24, 21)]), col, 4.5 * s, true)
			ci.draw_line(P.call(34, 27), P.call(11, 27), col, 4.5 * s, true)
			ci.draw_polyline(PackedVector2Array([P.call(16, 20), P.call(9, 27), P.call(16, 34)]), col, 4.5 * s, true)
		"gift":
			ci.draw_circle(P.call(14, 16), 6 * s, col)
			ci.draw_circle(P.call(21, 12.5), 8 * s, col)
			ci.draw_circle(P.call(28.5, 16), 6 * s, col)
			ci.draw_rect(Rect2(P.call(11, 15), Vector2(20, 7) * s), col)
			for x in [13.0, 20.0, 27.0]:
				ci.draw_line(P.call(x, 26), P.call(x - 2, 32 if x != 20.0 else 34), col, 3.5 * s, true)
		"shield":
			var pts := PackedVector2Array([P.call(20, 4), P.call(33, 9), P.call(33, 18), P.call(31, 25), P.call(26, 31), P.call(20, 36), P.call(14, 31), P.call(9, 25), P.call(7, 18), P.call(7, 9)])
			ci.draw_colored_polygon(pts, col)
			ci.draw_polyline(PackedVector2Array([P.call(14, 19), P.call(19, 24), P.call(27, 15)]), Color.WHITE if col != Color.WHITE else Color("#222"), 3.5 * s, true)
		"rr":
			ci.draw_circle(P.call(20, 20), 16 * s, col)
			var hole := Color.WHITE if col != Color.WHITE else Color("#333")
			for k in 6:
				var a := k * PI / 3
				ci.draw_circle(P.call(20 + 9.5 * sin(a), 20 - 9.5 * cos(a)), 3.8 * s, Color("#ff4d4d") if k == 0 else hole)
			ci.draw_circle(P.call(20, 20), 2.6 * s, hole)
		"w":
			ci.draw_colored_polygon(PackedVector2Array([P.call(20, 3), P.call(24.5, 14.5), P.call(36, 20), P.call(24.5, 24.5), P.call(20, 37), P.call(15.5, 24.5), P.call(4, 20), P.call(15.5, 14.5)]), col if col.a < 1 else Color.WHITE)
		"spy":
			var eye := PackedVector2Array()
			for i in 17:
				var x := 3.0 + 34.0 * i / 16.0
				eye.append(P.call(x, 20 - 12 * sin(PI * i / 16.0)))
			for i in range(15, 0, -1):
				var x := 3.0 + 34.0 * i / 16.0
				eye.append(P.call(x, 20 + 12 * sin(PI * i / 16.0)))
			ci.draw_colored_polygon(eye, col)
			var white := Color.WHITE if col != Color.WHITE else Color("#333")
			ci.draw_circle(P.call(20, 20), 7 * s, white)
			ci.draw_circle(P.call(20, 20), 3.5 * s, col)
		"copy":
			var light := Color.WHITE if col.a >= 1 else col
			var dash := PackedVector2Array([P.call(5, 9), P.call(22, 9), P.call(22, 33), P.call(5, 33), P.call(5, 9)])
			ci.draw_dashed_line(dash[0], dash[1], light, 3 * s, 4 * s, true, true)
			ci.draw_dashed_line(dash[1], dash[2], light, 3 * s, 4 * s, true, true)
			ci.draw_dashed_line(dash[2], dash[3], light, 3 * s, 4 * s, true, true)
			ci.draw_dashed_line(dash[3], dash[4], light, 3 * s, 4 * s, true, true)
			ci.draw_rect(Rect2(P.call(16, 5), Vector2(18, 25) * s), light)
			if col.a >= 1:
				text_c(ci, "?", P.call(25, 18), int(20 * s), Color("#333"), 0)
