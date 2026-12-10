class_name TableView
extends Control
## La mesa: fieltro ovalado y las flechas del centro que marcan sentido y color.

var color_key := "r"
var dir := 1
var felt := Rect2()
var center := Vector2.ZERO
var arrow_r := 80.0
var spin := 0.0
var show_arrows := false

func _process(delta: float) -> void:
	if show_arrows:
		spin += delta * 0.35 * dir
		queue_redraw()

func _draw() -> void:
	if felt.size.x <= 0:
		return
	var c := felt.get_center()
	var rx := felt.size.x / 2.0
	var ry := felt.size.y / 2.0
	# borde de madera y fieltro con degradado
	draw_colored_polygon(CardView.oval(c, rx + 10, ry + 10, 0, 96), Color("#120a1d"))
	draw_colored_polygon(CardView.oval(c, rx + 6, ry + 6, 0, 96), Color("#4a2f1c"))
	var steps := 14
	for k in steps:
		var f := 1.0 - float(k) / steps
		var col := Color("#26103f").lerp(Color("#4a2378"), 1.0 - f)
		draw_colored_polygon(CardView.oval(c, rx * f, ry * f, 0, 96), col)
	var rim := CardView.oval(c, rx, ry, 0, 96)
	rim.append(rim[0])
	draw_polyline(rim, Color("#ffd16633"), 2.0, true)
	if not show_arrows:
		return
	var col: Color = ML.CARD_COLORS.get(color_key, Color.WHITE)
	var r := arrow_r
	for k in 2:
		var a0 := spin + PI * k + 0.35
		var a1 := a0 + PI - 0.7
		if dir < 0:
			var tmp := a0
			a0 = a1
			a1 = tmp
		var pts := PackedVector2Array()
		for i in 25:
			var a := lerpf(a0, a1, i / 24.0)
			pts.append(c + Vector2(cos(a) * r, sin(a) * r * 0.82))
		draw_polyline(pts, Color(col, 0.9), 6.0, true)
		var end := pts[pts.size() - 1]
		var d := (pts[pts.size() - 1] - pts[pts.size() - 3]).normalized()
		var n := Vector2(-d.y, d.x)
		draw_colored_polygon(PackedVector2Array([end + d * 14, end + n * 10, end - n * 10]), col)
