extends Control
## Pantalla principal: encabezado, mesa con asientos y abanicos, mano propia y ventanas.

const HEADER_H := 54.0

var ov: Overlays
var header: HFlowContainer
var header_panel: PanelContainer
var b_snd: Button
var b_mus: Button
var b_help: Button
var b_onl: Button
var b_setup: Button
var b_again: Button

var table: TableView
var deck_view: CardView
var deck_cnt: Label
var discard_box: Control
var discard_nodes := {}
var seats_box: Control
var seat_nodes: Array[SeatView] = []
var fans_box: Control
var fans: Array[Node2D] = []
var pend_pill: PanelContainer
var pend_lbl: Label
var fx_lbl: Label
var log_lbl: RichTextLabel
var dock: Control
var bar: HFlowContainer
var emo_row: HFlowContainer
var hand_box: Control
var hand_nodes := {}
var hand_vi := -99
var fly_layer: Control
var tip: PanelContainer
var tip_lbl: RichTextLabel
var tip_card: CardView = null
var clock_lbl: Label = null

var sort_mode := "color"
var emo_open := false
var help_open := false
var hist_open := false
var draft = null

var seat_pos: Array[Vector2] = []
var fan_pos: Array[Vector2] = []
var pile_w := 70.0
var card_w := 80.0
var prev := {}
var last_bar_sig := ""
var _music_started := false
var _pad_mode := false
var _drag := {}
var _press := {}
var _title := ""
var all_open := false
var hand_scroll := 0.0
var hand_scroll_max := 0.0
var _scroll_instant := false
var arrow_l: Button
var arrow_r: Button

func _ready() -> void:
	theme = UITheme.make()
	sort_mode = str(Store.get_v("ml-sort", "color"))
	_add_joy_axes()
	var bg := ColorRect.new()
	bg.color = UITheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_build_table()
	_build_header()
	_build_dock()
	fly_layer = Control.new()
	fly_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	fly_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fly_layer.z_index = 90
	add_child(fly_layer)
	ov = Overlays.new(self)
	add_child(ov)
	_build_tip()
	Game.changed.connect(render)
	Game.emote.connect(_on_emote)
	Net.ui_changed.connect(_net_changed)
	get_viewport().size_changed.connect(_relayout)
	if Net.onl.code != "":
		Net.onl.open = true
	_relayout()
	render()

func _add_joy_axes() -> void:
	var axes := {"ui_left": [JOY_AXIS_LEFT_X, -1.0], "ui_right": [JOY_AXIS_LEFT_X, 1.0], "ui_up": [JOY_AXIS_LEFT_Y, -1.0], "ui_down": [JOY_AXIS_LEFT_Y, 1.0]}
	for a in axes:
		var e := InputEventJoypadMotion.new()
		e.axis = axes[a][0]
		e.axis_value = axes[a][1]
		if not InputMap.action_has_event(a, e):
			InputMap.action_add_event(a, e)

# ---------- construir ----------

func _button(txt: String, cb: Callable, variation := "") -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_ALL
	if variation != "":
		b.theme_type_variation = variation
	b.pressed.connect(cb)
	return b

func _build_header() -> void:
	var hb := PanelContainer.new()
	header_panel = hb
	var sb := UITheme.box(Color(0.05, 0.02, 0.09, 0.85), 0, 0, Color.WHITE, 6)
	hb.add_theme_stylebox_override("panel", sb)
	hb.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hb.custom_minimum_size.y = HEADER_H
	add_child(hb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	hb.add_child(row)
	var title := Label.new()
	title.text = "Mano Loca"
	title.theme_type_variation = "Title"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_constant_override("outline_size", 5)
	row.add_child(title)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	header = HFlowContainer.new()
	header.alignment = FlowContainer.ALIGNMENT_END
	header.add_theme_constant_override("h_separation", 6)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(header)
	b_snd = _button("Sonido", func():
		Sfx.toggle_sound()
		_sync_header())
	b_mus = _button("Música", func():
		Sfx.toggle_music()
		_sync_header())
	b_help = _button("?", func():
		help_open = true
		ov.refresh())
	b_onl = _button("Jugar en línea", open_online)
	b_setup = _button("Mesa y reglas", open_setup)
	b_again = _button("Nueva partida", again)
	for b in [b_snd, b_mus, b_help, b_onl, b_setup, b_again]:
		header.add_child(b)

func _build_table() -> void:
	table = TableView.new()
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(table)
	fans_box = Control.new()
	fans_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table.add_child(fans_box)
	seats_box = Control.new()
	seats_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table.add_child(seats_box)
	deck_view = CardView.new(null)
	deck_view.make_interactive()
	deck_view.focus_mode = Control.FOCUS_NONE
	deck_view.pressed.connect(func(): act("draw"))
	table.add_child(deck_view)
	deck_cnt = Label.new()
	deck_cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	deck_cnt.theme_type_variation = "Small"
	table.add_child(deck_cnt)
	discard_box = Control.new()
	discard_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table.add_child(discard_box)
	pend_pill = PanelContainer.new()
	pend_pill.add_theme_stylebox_override("panel", UITheme.box(UITheme.WARN, 999, 3, Color.WHITE, 2))
	pend_lbl = Label.new()
	pend_lbl.add_theme_font_override("font", UITheme.TITLE_FONT)
	pend_lbl.add_theme_font_size_override("font_size", 26)
	pend_pill.add_child(pend_lbl)
	pend_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table.add_child(pend_pill)
	fx_lbl = Label.new()
	fx_lbl.add_theme_font_override("font", UITheme.TITLE_FONT)
	fx_lbl.add_theme_font_size_override("font_size", 64)
	fx_lbl.add_theme_color_override("font_outline_color", Color("#1a0a10"))
	fx_lbl.add_theme_constant_override("outline_size", 14)
	fx_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fx_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fx_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_lbl.modulate.a = 0
	table.add_child(fx_lbl)
	log_lbl = RichTextLabel.new()
	log_lbl.bbcode_enabled = true
	log_lbl.fit_content = true
	log_lbl.scroll_active = false
	log_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	log_lbl.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	log_lbl.tooltip_text = "Ver todo el historial"
	log_lbl.add_theme_font_size_override("normal_font_size", 15)
	log_lbl.add_theme_font_size_override("bold_font_size", 15)
	log_lbl.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			hist_open = true
			ov.refresh())
	add_child(log_lbl)

func _build_dock() -> void:
	dock = Control.new()
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dock)
	bar = HFlowContainer.new()
	bar.alignment = FlowContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("h_separation", 6)
	bar.add_theme_constant_override("v_separation", 6)
	dock.add_child(bar)
	emo_row = HFlowContainer.new()
	emo_row.alignment = FlowContainer.ALIGNMENT_CENTER
	emo_row.add_theme_constant_override("h_separation", 6)
	dock.add_child(emo_row)
	for i in ML.PHRASES.size():
		var b := _button(ML.PHRASES[i], func():
			emo_open = false
			Game.send_emote(i))
		emo_row.add_child(b)
	emo_row.visible = false
	hand_box = Control.new()
	hand_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.add_child(hand_box)
	arrow_l = _button("‹", func(): _set_scroll(hand_scroll - vsize().x * 0.6))
	arrow_r = _button("›", func(): _set_scroll(hand_scroll + vsize().x * 0.6))
	for b in [arrow_l, arrow_r]:
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 34)
		b.custom_minimum_size = Vector2(40, 70)
		b.z_index = 5
		b.visible = false
		dock.add_child(b)

func _build_tip() -> void:
	tip = PanelContainer.new()
	tip.theme_type_variation = "TipPanel"
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_lbl = RichTextLabel.new()
	tip_lbl.bbcode_enabled = true
	tip_lbl.fit_content = true
	tip_lbl.scroll_active = false
	tip_lbl.custom_minimum_size.x = 240
	tip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_lbl.add_theme_font_size_override("normal_font_size", 15)
	tip_lbl.add_theme_font_size_override("bold_font_size", 17)
	tip.add_child(tip_lbl)
	tip.visible = false
	tip.z_index = 120
	add_child(tip)

# ---------- medidas ----------

func vsize() -> Vector2:
	return get_viewport_rect().size

func _hand_rows(n: int, w: float, cw: float) -> int:
	if n <= 1:
		return 1
	var step := (w - cw) / (n - 1)
	return 1 if step >= cw * 0.36 or n <= 10 else 2

func _relayout() -> void:
	var V := vsize()
	card_w = clampf(minf(V.x / 8.6, V.y / 7.6), 54, 108)
	render()

func _layout(n_hand: int) -> void:
	var V := vsize()
	var bar_h := bar.get_combined_minimum_size().y
	if bar_h < 1:
		bar_h = 48
	bar.position = Vector2(8, 0)
	bar.size = Vector2(V.x - 16, bar_h)
	bar_h = bar.get_combined_minimum_size().y
	var emo_h := 0.0
	if emo_row.visible:
		emo_row.position = Vector2(8, bar_h + 6)
		emo_row.size = Vector2(V.x - 16, 10)
		emo_h = emo_row.get_combined_minimum_size().y + 6
	var rows := _hand_rows(n_hand, V.x - 24, card_w)
	var cw := card_w * (0.82 if rows == 2 else 1.0)
	var hand_h := cw * 1.5 * (1.0 + (rows - 1) * 0.55) + cw * 0.3
	var dock_h := bar_h + emo_h + hand_h + 8
	if n_hand == 0:
		dock_h = bar_h + emo_h + 16
	dock.position = Vector2(0, V.y - dock_h)
	dock.size = Vector2(V.x, dock_h)
	hand_box.position = Vector2(0, bar_h + emo_h + 4)
	hand_box.size = Vector2(V.x, hand_h)
	var log_h := 64.0
	var top := maxf(HEADER_H, header_panel.size.y) + 18
	var tr := Rect2(0, top, V.x, V.y - top - dock_h - log_h)
	table.position = tr.position
	table.size = tr.size
	log_lbl.position = Vector2(V.x * 0.08, tr.end.y + 2)
	log_lbl.size = Vector2(V.x * 0.84, log_h)
	var w := tr.size.x
	var h := tr.size.y
	var felt := Rect2(w * 0.06, h * 0.08, w * 0.88, h * 0.84)
	table.felt = felt
	var c := felt.get_center()
	pile_w = clampf(minf(felt.size.x * 0.13, felt.size.y * 0.27), 46, 100)
	table.arrow_r = pile_w * 1.55
	deck_view.size = Vector2(pile_w, pile_w * 1.5)
	deck_view.position = c + Vector2(-pile_w * 1.25, -pile_w * 0.75)
	deck_cnt.position = deck_view.position + Vector2(0, pile_w * 1.5 + 2)
	deck_cnt.size = Vector2(pile_w, 20)
	discard_box.position = c + Vector2(pile_w * 0.25, -pile_w * 0.75)
	discard_box.size = Vector2(pile_w, pile_w * 1.5)
	pend_pill.position = c + Vector2(-pend_pill.size.x / 2.0, -pile_w * 0.75 - 44)
	fx_lbl.size = Vector2(w, 90)
	fx_lbl.position = Vector2(0, c.y - 45)
	fx_lbl.pivot_offset = fx_lbl.size / 2.0

## Los contenedores calculan su tamaño un cuadro después: se vuelve a acomodar ya medido.
func _relayout_after(n: int) -> void:
	await get_tree().process_frame
	var old := hand_box.position.y
	_layout(n)
	if absf(hand_box.position.y - old) > 0.5 and Game.S != null:
		render()

func discard_global_rect() -> Rect2:
	return Rect2(discard_box.global_position, discard_box.size)

# ---------- render ----------

func render() -> void:
	_sync_header()
	var S = Game.S
	table.show_arrows = S != null
	if S == null:
		_clear_table()
		_layout(0)
		ov.refresh()
		return
	var vi := Game.viewer()
	var p = Game.cur()
	var mine: bool = vi == S.turn and S.phase == "play" and not p.bot
	var snap := _snapshot(S, vi)
	var hand: Array = []
	if vi >= 0:
		hand = S.players[vi].hand.duplicate()
		hand.sort_custom(_sorter())
	_render_bar(S, vi, mine)
	_layout(hand.size())
	table.color_key = S.color
	table.dir = S.dir
	table.queue_redraw()
	var base := vi
	if base < 0:
		base = 0
		var hs := []
		for i in S.players.size():
			if not S.players[i].bot:
				hs.append(i)
		if hs.size() == 1:
			base = hs[0]
	_render_seats(S, base, vi)
	_render_fans(S, vi)
	deck_view.visible = true
	deck_view.disabled = not mine or (S.drew and not S.pending)
	deck_view.set_state("ok" if mine and not S.drew and not S.players[S.turn].hand.any(func(c): return Game.can_play(c)) else "")
	deck_cnt.text = "∞" if Game.R.infinite else "%d en el mazo" % S.deck.size()
	_render_discard(S, snap)
	pend_pill.visible = S.pending > 0
	pend_lbl.text = " +%d " % S.pending
	pend_pill.reset_size()
	_render_log(S)
	_render_hand(S, vi, mine, hand, snap)
	_effects(S, vi, snap)
	prev = snap
	_relayout_after(hand.size())
	ov.refresh()
	if tip.visible and (tip_card == null or not is_instance_valid(tip_card) or not tip_card.is_inside_tree()):
		hide_tip()

func _clear_table() -> void:
	for n in seat_nodes:
		n.queue_free()
	seat_nodes.clear()
	for f in fans:
		f.queue_free()
	fans.clear()
	for k in discard_nodes:
		discard_nodes[k].queue_free()
	discard_nodes.clear()
	for k in hand_nodes:
		hand_nodes[k].queue_free()
	hand_nodes.clear()
	for c in bar.get_children():
		c.queue_free()
	last_bar_sig = ""
	deck_view.visible = false
	deck_cnt.text = ""
	pend_pill.visible = false
	log_lbl.text = ""

func _sorter() -> Callable:
	var ord := func(c) -> int:
		if ML.is_num(c.v):
			return int(c.v)
		if ML.dv(c):
			return 20 + ML.dv(c)
		return 200 if ML.is_wild(c) else 15
	if sort_mode == "num":
		return func(a, b):
			var oa: int = ord.call(a)
			var ob: int = ord.call(b)
			if oa != ob:
				return oa < ob
			return (a.c if a.c != "" else "z") < (b.c if b.c != "" else "z")
	return func(a, b):
		var ca: String = a.c if a.c != "" else "z"
		var cb: String = b.c if b.c != "" else "z"
		if ca != cb:
			return ca < cb
		return ord.call(a) < ord.call(b)

func _snapshot(S, vi: int) -> Dictionary:
	var t = Game.top_card()
	var counts := []
	for q in S.players:
		counts.append(q.hand.size())
	return {"gid": S.gid, "top": t.id if t != null else -1, "pend": S.pending, "counts": counts, "turn": S.turn, "phase": S.phase,
		"ch": S.rr.ch if S.rr != null and S.rr.mode == "gun" else -1, "done": S.rr != null and S.rr.get("done", false),
		"vi": vi, "mine": S.players[vi].hand.size() if vi >= 0 else 0, "lastBy": S.get("lastBy", -1), "pile": S.pile.size()}

func _seat_angle(i: int, base: int, n: int) -> float:
	return deg_to_rad(90.0 + (i - base) * 360.0 / n)

func _render_seats(S, base: int, vi: int) -> void:
	var n: int = S.players.size()
	while seat_nodes.size() > n:
		seat_nodes.pop_back().queue_free()
	while seat_nodes.size() < n:
		var sv := SeatView.new()
		sv.mouse_filter = Control.MOUSE_FILTER_PASS
		seats_box.add_child(sv)
		seat_nodes.append(sv)
	seat_pos.resize(n)
	fan_pos.resize(n)
	var felt := table.felt
	var c := felt.get_center()
	var sw := clampf(table.size.x * 0.2, 118, 190)
	var sh := 40.0
	for i in n:
		var q = S.players[i]
		var a := _seat_angle(i, base, n)
		var u := Vector2(cos(a), sin(a))
		var pos := c + Vector2(u.x * felt.size.x * 0.5, u.y * felt.size.y * 0.5)
		pos.x = clampf(pos.x, sw / 2 + 4, table.size.x - sw / 2 - 4)
		pos.y = clampf(pos.y, sh / 2 + 14, table.size.y - sh / 2 - 2)
		seat_pos[i] = pos
		fan_pos[i] = c + Vector2(u.x * felt.size.x * 0.3, u.y * felt.size.y * 0.36)
		var tag := ""
		if q.hand.size() == 1 and not q.out:
			tag = "¡Última!"
		elif Game.R.points:
			tag = "%d pts" % int(q.get("pts", 0))
		elif int(q.wins) > 0:
			tag = "★".repeat(mini(int(q.wins), 3))
		var sv := seat_nodes[i]
		sv.setup(q, i, i == S.turn and S.phase != "over", tag)
		sv.size = Vector2(sw, sh)
		sv.position = pos - sv.size / 2

func _render_fans(S, vi: int) -> void:
	var n: int = S.players.size()
	while fans.size() > n:
		fans.pop_back().queue_free()
	while fans.size() < n:
		var f := Node2D.new()
		fans_box.add_child(f)
		fans.append(f)
	var rev: int = S.peek.target if S.phase == "peek" and S.peek != null else -1
	var fw := clampf(pile_w * 0.5, 24, 50)
	for i in n:
		var f := fans[i]
		var q = S.players[i]
		var hide: bool = i == vi or q.out
		var cnt: int = 0 if hide else q.hand.size()
		var show := mini(cnt, 16)
		var open := rev == i
		var cards: Array = []
		if open:
			cards = S.peek.cards if S.peek.get("cards") is Array else q.hand
			show = cards.size()
		var c := table.felt.get_center()
		var u := (seat_pos[i] - c).normalized() if seat_pos[i] != c else Vector2.DOWN
		f.position = fan_pos[i]
		f.rotation = 0.0 if open else u.angle() - PI / 2
		f.z_index = 5 if open else 0
		var cw := fw * (1.9 if open else 1.0)
		var chh := cw * 1.5
		var kids := f.get_children()
		while kids.size() > show:
			kids.pop_back().queue_free()
		while kids.size() < show:
			var cv := CardView.new(null)
			f.add_child(cv)
			kids.append(cv)
		var spread := minf(7.0, 80.0 / maxf(1, show)) if not open else 0.0
		for k in show:
			var cv: CardView = kids[k]
			cv.set_card(cards[k] if open else null)
			cv.size = Vector2(cw, chh)
			if open:
				var step := minf(cw * 0.7, (table.size.x * 0.8) / maxf(1, show))
				cv.rotation = 0
				cv.pivot_offset = Vector2.ZERO
				cv.position = Vector2(-((show - 1) * step + cw) / 2.0 + k * step, -chh / 2.0)
			else:
				var r := chh * 1.6
				cv.pivot_offset = Vector2(cw / 2.0, chh / 2.0 + r)
				cv.position = Vector2(-cw / 2.0, -chh / 2.0 - r * 0.15)
				cv.rotation = deg_to_rad((k - (show - 1) / 2.0) * spread)

func _render_discard(S, snap: Dictionary) -> void:
	var last: Array = S.pile.slice(maxi(0, S.pile.size() - 3))
	var keep := {}
	for k in last.size():
		var c = last[k]
		keep[int(c.id)] = true
		var cv: CardView = discard_nodes.get(int(c.id))
		if cv == null:
			cv = CardView.new(c)
			discard_box.add_child(cv)
			discard_nodes[int(c.id)] = cv
		cv.set_card(c)
		cv.size = Vector2(pile_w, pile_w * 1.5)
		cv.pivot_offset = cv.size / 2
		cv.position = Vector2.ZERO
		cv.rotation = deg_to_rad(int(c.id) * 37 % 30 - 15)
		discard_box.move_child(cv, -1)
	for id in discard_nodes.keys():
		if not keep.has(id):
			discard_nodes[id].queue_free()
			discard_nodes.erase(id)

func _render_log(S) -> void:
	var lines := []
	for k in mini(3, S.log.size()):
		lines.append("[center][color=#ffffff%s]%s[/color][/center]" % [["ff", "aa", "66"][k], S.log[k]])
	var txt := "\n".join(lines)
	if log_lbl.text != txt:
		log_lbl.text = txt

# ---------- barra de botones ----------

func _render_bar(S, vi: int, mine: bool) -> void:
	emo_row.visible = emo_open and vi >= 0
	var items := []
	if vi >= 0:
		var me = S.players[vi]
		var left: int = me.hand.size()
		items.append(["who", me.name + (" (eliminado)" if me.out else ""), left, mine, vi])
		if mine and S.deadline:
			items.append(["clock"])
		items.append(["btn", "draw", ("Robar %d" % S.pending) if S.pending and mine else "Robar", mine and (not S.drew or S.pending), "WarnButton" if S.pending and mine else ""])
		if mine and Game.R.challenge and S.chal != null and S.pending == 4 and int(S.chal.by) != S.turn:
			items.append(["btn", "chal", "Desafiar", true, "HotButton"])
		if S.phase == "peek" and S.peek != null and S.peek.by == vi:
			items.append(["btn", "peekok", "Listo", true, "HotButton"])
		items.append(["btn", "pass", "Pasar", mine and S.drew and not S.pending, ""])
		var catch_me: bool = S.catchable != null and S.catchable.who == vi
		if Game.R.last:
			items.append(["btn", "last", "¡Última!", (mine and me.hand.size() == 2) or catch_me, "HotButton" if me.said or catch_me else ""])
		if S.catchable != null and S.catchable.who != vi and S.catchable.who < S.players.size():
			items.append(["btn", "catch", "¡Atrapar a %s!" % S.players[S.catchable.who].name, true, "CatchButton"])
		if left > 12:
			items.append(["btn", "all", "Ver todas (%d)" % left, true, "HotButton" if mine else ""])
		items.append(["btn", "emo", "Frases", true, "OnButton" if emo_open else ""])
		items.append(["btn", "sort", "Ordenar: " + ("número" if sort_mode == "num" else "color"), true, ""])
	var sig := str(items)
	if sig == last_bar_sig:
		return
	last_bar_sig = sig
	var had_focus := get_viewport().gui_get_focus_owner()
	var focus_act := ""
	if had_focus and had_focus.get_parent() == bar:
		focus_act = had_focus.get_meta("act", "")
	for ch in bar.get_children():
		bar.remove_child(ch)
		ch.queue_free()
	clock_lbl = null
	for it in items:
		match it[0]:
			"who":
				var pc := PanelContainer.new()
				pc.theme_type_variation = "Pill"
				var hb := HBoxContainer.new()
				hb.add_theme_constant_override("separation", 8)
				pc.add_child(hb)
				var lamp := ColorRect.new()
				lamp.custom_minimum_size = Vector2(14, 14)
				lamp.color = Color(ML.LIGHTS[it[4] % 8]) if it[3] else Color(0.35, 0.3, 0.4)
				lamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				hb.add_child(lamp)
				var nm := Label.new()
				nm.text = it[1]
				hb.add_child(nm)
				var cnt := Label.new()
				cnt.text = "%d %s por tirar" % [it[2], "carta" if it[2] == 1 else "cartas"]
				cnt.add_theme_color_override("font_color", UITheme.HOT if it[2] == 1 else UITheme.MUTED)
				hb.add_child(cnt)
				if Game.R.points:
					var pts := Label.new()
					pts.text = "· %d de %d pts" % [int(S.players[vi].get("pts", 0)), Game.R.points]
					pts.add_theme_color_override("font_color", UITheme.MUTED)
					hb.add_child(pts)
				bar.add_child(pc)
			"clock":
				var pc := PanelContainer.new()
				pc.theme_type_variation = "Pill"
				clock_lbl = Label.new()
				clock_lbl.custom_minimum_size.x = 44
				clock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				pc.add_child(clock_lbl)
				bar.add_child(pc)
			"btn":
				var a: String = it[1]
				var b := _button(it[2], func(): act(a), it[4])
				b.disabled = not it[3]
				b.set_meta("act", a)
				bar.add_child(b)
				if a == focus_act:
					b.call_deferred("grab_focus")

# ---------- mano ----------

func _render_hand(S, vi: int, mine: bool, hand: Array, snap: Dictionary) -> void:
	var instant: bool = vi != hand_vi
	if vi != hand_vi:
		for k in hand_nodes:
			hand_nodes[k].queue_free()
		hand_nodes.clear()
	var new_gid: bool = prev.get("gid") != S.gid
	hand_vi = vi
	var V := vsize()
	var n := hand.size()
	var rows := _hand_rows(n, V.x - 24, card_w)
	var cw := card_w * (0.82 if rows == 2 else 1.0)
	var chh := cw * 1.5
	var per_row := ceili(n / float(rows)) if n else 0
	var avail := V.x - 24
	# con muchas cartas no se aprietan de más: la mano se desliza de lado
	var step := 0.0
	if per_row > 1:
		step = clampf((avail - cw) / (per_row - 1), cw * 0.46, cw * 0.86)
	var row_w := step * (maxi(per_row, 1) - 1) + cw
	hand_scroll_max = maxf(0.0, row_w - avail)
	hand_scroll = clampf(hand_scroll, 0.0, hand_scroll_max)
	var keep := {}
	var deck_local := deck_view.global_position - hand_box.global_position
	var order := 0
	var focus_owner := get_viewport().gui_get_focus_owner()
	for k in n:
		var c = hand[k]
		var id := int(c.id)
		keep[id] = true
		var row := k / per_row if per_row else 0
		var col := k - row * per_row
		var in_row := mini(per_row, n - row * per_row)
		var total := step * (in_row - 1) + cw
		var x0 := 12.0 - hand_scroll if hand_scroll_max > 0 else (V.x - total) / 2.0
		var target := Vector2(x0 + col * step, cw * 0.22 + row * chh * 0.55)
		var jump: bool = not mine and Game.can_jump(vi, c)
		var ok: bool = Game.can_play(c) if mine else jump
		var cv: CardView = hand_nodes.get(id)
		var fresh := false
		if cv == null:
			cv = CardView.new(c)
			cv.make_interactive()
			cv.pressed.connect(_card_pressed.bind(cv))
			cv.gui_input.connect(_card_input.bind(cv))
			cv.mouse_entered.connect(func(): if not _drag.get("on", false): show_tip(cv))
			cv.mouse_exited.connect(func(): if tip_card == cv and not _press.get("tip", false): hide_tip())
			cv.focus_entered.connect(func():
				_ensure_visible(cv)
				show_tip(cv))
			cv.focus_exited.connect(func(): if tip_card == cv: hide_tip())
			hand_box.add_child(cv)
			hand_nodes[id] = cv
			fresh = true
		cv.set_card(c)
		cv.set_meta("id", id)
		cv.set_state(("ok" if ok else "no") if mine or jump else "", jump)
		cv.size = Vector2(cw, chh)
		cv.set_meta("ord", k)
		if not (_drag.get("on", false) and _drag.get("cv") == cv):
			cv.z_index = 0
		hand_box.move_child(cv, -1)
		if _drag.get("on", false) and _drag.get("cv") == cv:
			continue
		if fresh and not instant and prev.has("gid"):
			cv.position = deck_local
			cv.scale = Vector2(0.6, 0.6)
			var tw := cv.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			var delay := order * (0.07 if new_gid else 0.09)
			order += 1
			tw.tween_property(cv, "position", target, 0.38).set_delay(delay)
			tw.tween_property(cv, "scale", Vector2.ONE, 0.38).set_delay(delay)
		elif fresh or _scroll_instant:
			cv.position = target
		elif cv.position.distance_to(target) > 1:
			var tw := cv.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(cv, "position", target, 0.22)
	for id in hand_nodes.keys():
		if not keep.has(id):
			var cv: CardView = hand_nodes[id]
			hand_nodes.erase(id)
			if cv == focus_owner:
				_refocus_hand.call_deferred()
			var top = Game.top_card()
			if top != null and int(top.id) == id:
				_played_from_hand[id] = Rect2(cv.global_position, cv.size * cv.scale)
			cv.queue_free()
	_link_hand_focus(hand)
	var ay := hand_box.position.y + cw * 0.22 + (chh * (1.0 + (rows - 1) * 0.55) - 70) / 2.0
	arrow_l.visible = hand_scroll > 1
	arrow_r.visible = hand_scroll < hand_scroll_max - 1
	arrow_l.position = Vector2(4, ay)
	arrow_r.position = Vector2(V.x - 44, ay)
	if _pad_mode and mine and not ov.is_open() and (get_viewport().gui_get_focus_owner() == null):
		_refocus_hand.call_deferred()

func _set_scroll(v: float) -> void:
	var nv := clampf(v, 0.0, hand_scroll_max)
	if absf(nv - hand_scroll) < 0.5:
		return
	hand_scroll = nv
	_scroll_instant = true
	render()
	_scroll_instant = false

func _ensure_visible(cv: CardView) -> void:
	if hand_scroll_max <= 0 or not is_instance_valid(cv):
		return
	var x := cv.position.x
	var V := vsize()
	if x < 12:
		_set_scroll(hand_scroll + x - 12)
	elif x + cv.size.x > V.x - 12:
		_set_scroll(hand_scroll + (x + cv.size.x) - (V.x - 12))

func _ordered_hand_nodes() -> Array:
	var a := hand_nodes.values()
	a.sort_custom(func(x, y): return x.get_meta("ord", 0) < y.get_meta("ord", 0))
	return a

func _link_hand_focus(_hand: Array) -> void:
	var a := _ordered_hand_nodes()
	for i in a.size():
		var cv: CardView = a[i]
		cv.focus_neighbor_left = cv.get_path_to(a[i - 1]) if i > 0 else NodePath()
		cv.focus_neighbor_right = cv.get_path_to(a[i + 1]) if i < a.size() - 1 else NodePath()
		var first_btn := _first_enabled_bar_button()
		cv.focus_neighbor_top = cv.get_path_to(first_btn) if first_btn else NodePath()

func _first_enabled_bar_button() -> Button:
	for b in bar.get_children():
		if b is Button and not b.disabled:
			return b
	return null

func _refocus_hand() -> void:
	if ov.is_open():
		return
	var a := _ordered_hand_nodes()
	for cv in a:
		if cv.state == "ok":
			cv.grab_focus()
			return
	if a.size():
		a[0].grab_focus()

func _card_pressed(cv: CardView) -> void:
	if _press.get("eat", false):
		_press.eat = false
		return
	if not is_instance_valid(cv) or cv.card == null:
		return
	Game.ui_act({"a": "play", "id": int(cv.card.id), "c": "", "j": 0, "v": ""})

## Arrastrar una carta hasta la pila y dejarla presionada para ver qué hace.
func _card_input(e: InputEvent, cv: CardView) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press = {"cv": cv, "t": Time.get_ticks_msec(), "pos": e.global_position, "tip": false}
			var id := cv.get_instance_id()
			get_tree().create_timer(0.45).timeout.connect(func():
				if _press.get("cv") == cv and is_instance_valid(cv) and not _drag.get("on", false) and cv.get_instance_id() == id:
					_press.tip = true
					_press.eat = true
					show_tip(cv))
		else:
			if _drag.get("on", false) and _drag.cv == cv:
				var over := discard_global_rect().grow(pile_w * 0.5).has_point(e.global_position)
				_drag = {}
				_press = {"eat": true}
				if over and cv.card != null:
					Game.ui_act({"a": "play", "id": int(cv.card.id), "c": "", "j": 0, "v": ""})
				render()
				return
			if _press.get("scroll") != null:
				_press = {"eat": true}
				return
			if _press.get("tip", false):
				_press = {"eat": true}
				get_tree().create_timer(1.6).timeout.connect(hide_tip)
				return
			_press = {}
	elif e is InputEventMouseMotion and _press.get("cv") == cv and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		var dv: Vector2 = e.global_position - _press.pos
		if _press.get("scroll") != null:
			_set_scroll(_press.scroll - dv.x)
			return
		if not _drag.get("on", false) and hand_scroll_max > 0 and dv.length() > 14 and absf(dv.x) > absf(dv.y):
			_press.scroll = hand_scroll + dv.x
			_press.eat = true
			hide_tip()
			_set_scroll(_press.scroll - dv.x)
			return
		if not _drag.get("on", false) and e.global_position.distance_to(_press.pos) > 14 and cv.state == "ok":
			_drag = {"on": true, "cv": cv, "grab": e.global_position - cv.global_position}
			hide_tip()
			cv.z_index = 100
		if _drag.get("on", false):
			cv.global_position = e.global_position - _drag.grab

# ---------- descripción de cartas ----------

func show_tip(cv: CardView) -> void:
	if not is_instance_valid(cv) or cv.card == null:
		return
	var c = cv.card
	var st := ""
	if cv.state == "ok":
		st = "\n[color=#3dffb5]Puedes tirarla ahora.[/color]"
	elif cv.state == "no":
		st = "\n[color=#ff8fa3]Ahora no se puede tirar.[/color]"
	var ink: Color = ML.CARD_COLORS.get(c.c, UITheme.HOT) if c.c != "" else UITheme.HOT
	if ink.get_luminance() < 0.35:
		ink = ink.lightened(0.4)
	tip_lbl.text = "[b][color=#%s]%s[/color][/b]\n%s%s" % [ink.to_html(false), ML.label(c), ML.desc(c, Game.R), st]
	tip.visible = true
	tip.reset_size()
	tip_card = cv
	var r := Rect2(cv.global_position, cv.size)
	var V := vsize()
	var w := tip.size.x
	tip.position = Vector2(clampf(r.get_center().x - w / 2.0, 6, V.x - w - 6), maxf(6, r.position.y - tip.size.y - 26))

func hide_tip() -> void:
	tip.visible = false
	tip_card = null

# ---------- efectos ----------

func _seat_global(i: int) -> Vector2:
	if i >= 0 and i < fan_pos.size():
		return table.global_position + fan_pos[i]
	return table.global_position + table.felt.get_center()

func _fly(c, from: Vector2, from_rot: float, to_rect: Rect2, to_rot: float, from_size: Vector2, dur := 0.42, delay := 0.0, done := Callable()) -> void:
	var cv := CardView.new(c)
	cv.size = from_size
	cv.pivot_offset = from_size / 2
	cv.position = from
	cv.rotation = from_rot
	fly_layer.add_child(cv)
	var sc := to_rect.size.x / from_size.x
	var target := to_rect.position + to_rect.size / 2 - from_size / 2
	var tw := cv.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(cv, "position", target, dur).set_delay(delay)
	tw.tween_property(cv, "rotation", to_rot, dur).set_delay(delay)
	tw.tween_property(cv, "scale", Vector2(sc, sc), dur).set_delay(delay)
	tw.chain().tween_callback(func():
		if done.is_valid():
			done.call()
		cv.queue_free())

func _effects(S, vi: int, now: Dictionary) -> void:
	var p := prev
	if p.is_empty():
		return
	if now.gid != p.gid:
		Sfx.play("shuffle")
		return
	var t = Game.top_card()
	if now.top != p.top and t != null:
		var by: int = now.lastBy
		var cv: CardView = discard_nodes.get(int(t.id))
		var from_size := Vector2(pile_w, pile_w * 1.5)
		var from: Vector2
		if _played_from_hand.has(int(t.id)):
			var r: Rect2 = _played_from_hand[int(t.id)]
			from = r.position
			from_size = r.size
		else:
			from = _seat_global(by) - from_size / 2
		_played_from_hand.clear()
		if cv:
			cv.modulate.a = 0.0
			_fly(t, from - fly_layer.global_position, 0.0, Rect2(discard_box.global_position - fly_layer.global_position, discard_box.size), cv.rotation, from_size, 0.36, 0.0, func():
				if is_instance_valid(cv):
					cv.modulate.a = 1.0)
		var d := ML.dv(t)
		Sfx.play("card")
		if d:
			Sfx.play("penalty", d)
			fx_text("+%d" % now.pend, d >= 10)
			if d >= 10:
				shake()
		elif t.v == "rev":
			Sfx.play("rev")
			fx_text("¡Reversa!")
		elif t.v == "skip" or t.v == "all":
			Sfx.play("skip")
			fx_text("¡Todos!" if t.v == "all" else "¡Salto!")
		elif t.v == "shield":
			Sfx.play("shield")
			fx_text("¡Escudo!")
		elif ML.is_wild(t):
			Sfx.play("wild")
	var total_now := 0
	var total_prev := 0
	for x in now.counts:
		total_now += x
	for x in p.counts:
		total_prev += x
	if total_now > total_prev and now.top == p.top:
		var n := total_now - total_prev
		Sfx.play("eat" if p.pend and not now.pend else "draw", n)
		# las cartas salen del mazo hacia cada rival que robó
		if now.counts.size() == p.counts.size():
			for i in now.counts.size():
				var k: int = now.counts[i] - p.counts[i]
				if k > 0 and i != vi:
					for j in mini(k, 6):
						_fly(null, deck_view.global_position - fly_layer.global_position, 0.0, Rect2(_seat_global(i) - fly_layer.global_position - Vector2(pile_w * 0.25, pile_w * 0.37), Vector2(pile_w * 0.5, pile_w * 0.75)), 0.0, deck_view.size, 0.4, j * 0.06)
		if vi >= 0 and now.mine > p.mine + 3:
			Input.vibrate_handheld(120)
	if now.ch > p.ch and now.ch > 0 and not now.done:
		Sfx.play("click")
	if now.done and not p.done:
		Sfx.play("bang")
		Input.vibrate_handheld(200)
		shake()
	if now.phase == "over" and p.phase != "over":
		Sfx.play("win" if vi < 0 or vi == S.winner else "lose")
		if Game.R.points == 0 or S.matchOver:
			confetti()
	elif now.phase == "play" and vi == S.turn and vi >= 0 and not S.players[vi].bot and (p.turn != now.turn or p.phase != "play"):
		Sfx.play("turn")
	_stats(S, vi)

var _played_from_hand := {}

func fx_text(t: String, big := false) -> void:
	fx_lbl.text = t
	fx_lbl.add_theme_color_override("font_color", UITheme.WARN if big else UITheme.HOT)
	fx_lbl.modulate.a = 1.0
	fx_lbl.scale = Vector2(0.4, 0.4)
	var tw := fx_lbl.create_tween()
	tw.tween_property(fx_lbl, "scale", Vector2(1.5 if big else 1.1, 1.5 if big else 1.1), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.35)
	tw.tween_property(fx_lbl, "modulate:a", 0.0, 0.35)

func shake() -> void:
	var tw := table.create_tween()
	var base := table.position
	for k in 6:
		tw.tween_property(table, "position", base + Vector2(randf_range(-9, 9), randf_range(-6, 6)), 0.04)
	tw.tween_property(table, "position", base, 0.05)

func confetti() -> void:
	var V := vsize()
	for k in 4:
		var pt := CPUParticles2D.new()
		pt.position = Vector2(V.x * (0.15 + 0.23 * k), -10)
		pt.amount = 40
		pt.lifetime = 3.2
		pt.one_shot = true
		pt.explosiveness = 0.7
		pt.direction = Vector2(0, 1)
		pt.spread = 50
		pt.initial_velocity_min = 120
		pt.initial_velocity_max = 320
		pt.gravity = Vector2(0, 240)
		pt.angular_velocity_min = -300
		pt.angular_velocity_max = 300
		pt.scale_amount_min = 5
		pt.scale_amount_max = 9
		pt.color = [Color(ML.CARD_COLORS.r), Color(ML.CARD_COLORS.y), Color(ML.CARD_COLORS.g), Color(ML.CARD_COLORS.b)][k]
		pt.z_index = 200
		fly_layer.add_child(pt)
		pt.emitting = true
		get_tree().create_timer(4.0).timeout.connect(pt.queue_free)

func _on_emote(p: int, i: int) -> void:
	Sfx.play("emote", i)
	if p < 0 or p >= seat_nodes.size():
		return
	var lbl := Label.new()
	lbl.text = ML.PHRASES[i]
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UITheme.box(Color.WHITE, 14, 0, Color.WHITE, 6))
	lbl.add_theme_color_override("font_color", Color("#1a1024"))
	lbl.add_theme_font_size_override("font_size", 18)
	pc.add_child(lbl)
	pc.z_index = 150
	fly_layer.add_child(pc)
	pc.reset_size()
	var sp := seat_nodes[p].global_position + Vector2(seat_nodes[p].size.x / 2.0, 0)
	pc.position = sp - Vector2(pc.size.x / 2.0, pc.size.y + 6) - fly_layer.global_position
	pc.scale = Vector2(0.5, 0.5)
	pc.pivot_offset = pc.size / 2
	var tw := pc.create_tween()
	tw.tween_property(pc, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.4)
	tw.tween_property(pc, "modulate:a", 0.0, 0.4)
	tw.tween_callback(pc.queue_free)

var _stat_gid := ""

func _stats(S, vi: int) -> void:
	if S.phase != "over":
		return
	var key := "%s:%s" % [S.gid, S.winner]
	if key == _stat_gid:
		return
	_stat_gid = key
	if Game.R.points and not S.matchOver:
		return
	var me := vi
	if me < 0:
		var hs := []
		for i in S.players.size():
			if not S.players[i].bot:
				hs.append(i)
		if hs.size() == 1:
			me = hs[0]
	if me < 0:
		return
	var st = Store.get_v("ml-stats", {"played": 0, "won": 0})
	st.played = int(st.get("played", 0)) + 1
	if S.winner == me:
		st.won = int(st.get("won", 0)) + 1
	Store.set_v("ml-stats", st)

# ---------- acciones ----------

func act(a: String) -> void:
	match a:
		"emo":
			emo_open = not emo_open
			render()
		"all":
			all_open = true
			ov.refresh()
		"sort":
			sort_mode = "color" if sort_mode == "num" else "num"
			Store.set_v("ml-sort", sort_mode)
			render()
		_:
			Game.ui_act({"a": a, "id": 0, "c": "", "j": 0, "v": ""})

func play_card_from_hand(id: int) -> void:
	Game.ui_act({"a": "play", "id": id, "c": "", "j": 0, "v": ""})

func again() -> void:
	if Net.role == "guest":
		return
	draft = null
	Net.onl.open = false
	if Net.role == "host" and not Net.playing:
		Net.start_match()
		return
	Game.new_game(true)

func open_setup() -> void:
	if Net.role == "guest":
		return
	var seats := []
	for s in Game.SEATS:
		seats.append(s.duplicate())
	draft = {"R": ML.normalize(Game.R.duplicate(true)), "seats": seats}
	ov.refresh()

func open_online() -> void:
	Net.onl.open = true
	Net.onl.view = "lobby" if Net.role != "" else "menu"
	Net.onl.err = ""
	Net.onl.started = true
	ov.refresh()

func _net_changed() -> void:
	_sync_header()
	ov.refresh()

func _sync_header() -> void:
	b_snd.theme_type_variation = "OnButton" if Sfx.on else ""
	b_mus.theme_type_variation = "OnButton" if Sfx.music else ""
	b_snd.text = "Sonido" if Sfx.on else "Sin sonido"
	b_mus.text = "Música" if Sfx.music else "Sin música"
	b_onl.text = ("Sala " + Net.code) if Net.role != "" else "Inicio"
	var title := ("Mano Loca · Sala " + Net.code) if Net.role != "" and Net.code != "" else "Mano Loca"
	if title != _title:
		_title = title
		DisplayServer.window_set_title(title)
	b_setup.disabled = Net.role == "guest"
	b_again.disabled = Net.role == "guest"
	var narrow := Net.role != "" or vsize().x < 1000
	b_setup.text = "Reglas" if narrow else "Mesa y reglas"
	b_again.text = "Nueva" if narrow else "Nueva partida"

# ---------- reloj, teclado y mando ----------

func _process(_d: float) -> void:
	var S = Game.S
	if clock_lbl and S != null and S.deadline:
		var left := maxi(0, ceili((S.deadline - Game.now()) / 1000.0))
		var txt := "%d s" % left
		if clock_lbl.text != txt:
			clock_lbl.text = txt
			clock_lbl.add_theme_color_override("font_color", UITheme.WARN if left <= 3 else UITheme.INK)
			if left <= 3 and left > 0:
				Sfx.play("tick")
	if _drag.get("on", false) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_drag = {}
		render()

func _input(e: InputEvent) -> void:
	if not _music_started and (e is InputEventMouseButton or e is InputEventKey or e is InputEventScreenTouch or e is InputEventJoypadButton) and e.is_pressed():
		_music_started = true
		Sfx.sync_music()
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		if not _pad_mode and e.is_pressed():
			_pad_mode = true
			if get_viewport().gui_get_focus_owner() == null:
				if ov.is_open():
					ov.focus_first()
				else:
					_refocus_hand()
				get_viewport().set_input_as_handled()
				return
	elif e is InputEventMouseMotion and _pad_mode and e.relative.length() > 4:
		_pad_mode = false
	if e is InputEventJoypadButton and e.pressed:
		_joy(e.button_index)
	if e is InputEventMouseButton and e.pressed and hand_scroll_max > 0 and not ov.is_open() and Rect2(hand_box.global_position, hand_box.size).has_point(e.global_position):
		var d := 0.0
		if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT]:
			d = card_w * 1.5
		elif e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT]:
			d = -card_w * 1.5
		if d != 0.0:
			_set_scroll(hand_scroll + d)
			get_viewport().set_input_as_handled()

func _joy(btn: int) -> void:
	var S = Game.S
	match btn:
		JOY_BUTTON_X:
			if ov.is_open() or S == null:
				return
			var vi := Game.viewer()
			if vi == S.turn and S.drew and not S.pending:
				act("pass")
			else:
				act("draw")
		JOY_BUTTON_Y:
			if not ov.is_open():
				act("last")
		JOY_BUTTON_START:
			if not ov.is_open():
				open_setup()
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
			var a := _ordered_hand_nodes()
			var f := get_viewport().gui_get_focus_owner()
			var i := a.find(f)
			if i >= 0:
				var j := clampi(i + (5 if btn == JOY_BUTTON_RIGHT_SHOULDER else -5), 0, a.size() - 1)
				a[j].grab_focus()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		if ov.close_top():
			get_viewport().set_input_as_handled()
		return
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is SpinBox or ov.is_open():
		return
	var S = Game.S
	if S == null:
		return
	var k: int = e.keycode
	if k >= KEY_1 and k <= KEY_9:
		var playable := _ordered_hand_nodes().filter(func(cv): return cv.state == "ok")
		var i := k - KEY_1
		if i < playable.size():
			_card_pressed(playable[i])
	elif k == KEY_R:
		act("draw")
	elif k == KEY_P:
		act("pass")
	elif k == KEY_U:
		act("last")
	elif k == KEY_O:
		act("sort")
	elif k == KEY_V:
		act("all")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_SIZE_CHANGED:
		_relayout()
