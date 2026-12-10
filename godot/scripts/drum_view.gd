class_name DrumView
extends Control
## El tambor del revólver de la ruleta rusa.

var ch := 0
var done := false
var rot := 0.0

func spin() -> void:
	rot = -PI / 3
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "rot", 0.0, 0.45)
	tw.tween_callback(queue_redraw)

func _process(_d: float) -> void:
	if rot != 0.0:
		queue_redraw()

func _draw() -> void:
	var c := size / 2
	var R := minf(size.x, size.y) / 2 - 4
	draw_circle(c, R, Color("#c9c2b0"))
	draw_circle(c, R - 6, Color("#3d3d44"))
	draw_circle(c, R * 0.87, Color("#55555e"))
	for k in 6:
		var a := k * PI / 3 + rot
		var p := c + Vector2(sin(a), -cos(a)) * R * 0.565
		var used := k < ch
		var fill := Color("#ff5d5d") if done and k == ch else (Color("#2a2a2f") if used else Color("#111"))
		draw_circle(p, R * 0.24, fill)
		draw_arc(p, R * 0.24, 0, TAU, 32, Color("#ffd166") if k == ch else Color("#777"), 5.0 if k == ch else 2.0, true)
	draw_circle(c, R * 0.15, Color("#c9c2b0"))
