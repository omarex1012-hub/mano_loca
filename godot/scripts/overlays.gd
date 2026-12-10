class_name Overlays
extends Control
## Ventanas sobre la mesa: elegir color, ruleta, fin de ronda, reglas, sala en línea, ayuda.

var m  # main.gd
var dim: ColorRect
var box: PanelContainer
var scroll: ScrollContainer
var content: VBoxContainer
var sig := ""
var _pending_sig := ""
var _fade: Tween

func _init(main) -> void:
	m = main
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 100
	dim = ColorRect.new()
	dim.color = Color(0.03, 0.01, 0.06, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	box = PanelContainer.new()
	add_child(box)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	visible = false

func is_open() -> bool:
	return visible and sig != ""

# ---------- elegir qué se muestra ----------

func _not_me(k: int) -> bool:
	return Net.role != "" and Game.viewer() != k

func _which() -> Array:
	var S = Game.S
	var r := ["", Callable()]
	if S != null:
		var p = Game.cur()
		match S.phase:
			"color":
				r = ["wait-color", _b_info.bind("Eligiendo color…", "[b]%s[/b] está eligiendo el color." % ML.esc(p.name))] if _not_me(S.turn) else ["color", _b_color]
			"swap":
				r = ["wait-swap", _b_info.bind("Cambio de mano", "[b]%s[/b] está eligiendo con quién cambiar." % ML.esc(p.name))] if _not_me(S.turn) else ["swap" + _hands_sig(), _b_pick.bind("Cambiar mano", "¿Con quién cambias tu mano?", "swap")]
			"spy":
				r = ["wait-spy", _b_info.bind("Espía", "[b]%s[/b] está eligiendo a quién espiar." % ML.esc(p.name))] if _not_me(S.turn) else ["spy" + _hands_sig(), _b_pick.bind("Espía", "¿A quién le volteas las cartas? Todos las verán.", "spyp")]
			"copy":
				r = ["wait-copy", _b_info.bind("Copia", "[b]%s[/b] está eligiendo en qué carta convertirla." % ML.esc(p.name))] if _not_me(S.turn) else ["copy" + Game.COPYC + str(S.pending), _b_copy]
			"cover":
				r = ["cover%d" % S.turn, _b_cover]
			"roulette":
				if S.rr != null:
					r = ["rr" + str([S.rr.get("ch"), S.rr.get("done"), S.rr.get("shooter"), S.rr.mode, S.rr.get("msg")]), _b_roulette]
			"over":
				r = ["over%d:%d" % [S.gid, S.winner], _b_over]
	if m.all_open and r[0] == "" and S != null and Game.viewer() >= 0:
		r = ["all" + _all_sig(), _b_all]
	if m.hist_open:
		r = ["hist%d" % (S.log.size() if S else 0), _b_hist]
	if Net.onl.open:
		var o: Dictionary = Net.onl
		r = ["onl" + str([Net.role, o.view, o.err, o.msg, o.copied, o.started, Net.seats, Net.playing, Net.code, Net.me, Game.S != null]), _b_online]
	if m.help_open:
		r = ["help", _b_help]
	if m.draft != null:
		r = ["setup" + _draft_sig(), _b_setup]
	return r

func _all_sig() -> String:
	var S = Game.S
	var vi := Game.viewer()
	var a := []
	for c in S.players[vi].hand:
		a.append([c.id, Game.can_play(c) if vi == S.turn and S.phase == "play" else Game.can_jump(vi, c)])
	return str([a, m.sort_mode, S.turn])

func _hands_sig() -> String:
	var a := []
	for p in Game.S.players:
		a.append(p.hand.size())
	return str(a)

func _draft_sig() -> String:
	var d = m.draft
	var bots := []
	for s in d.seats:
		bots.append(s.bot)
	var r: Dictionary = d.R.duplicate()
	for k in ["start", "rrN", "mercyMax"]:
		r.erase(k)
	return str([r, bots, Net.role])

func refresh() -> void:
	var w := _which()
	var new_sig: String = w[0]
	if new_sig == sig:
		return
	# primero se ve la carta caer en la mesa; después se abre su ventana
	if sig == "" and new_sig != "" and Game.S != null and m.prev.get("top") != null and _pending_sig != new_sig and Game.S.phase in ["color", "swap", "spy", "copy", "roulette", "over"] and not m.hist_open and not Net.onl.open and m.draft == null and not m.help_open:
		_pending_sig = new_sig
		get_tree().create_timer(0.55).timeout.connect(func():
			if _pending_sig == new_sig:
				_pending_sig = ""
				_show(_which()))
		return
	_pending_sig = ""
	_show(w)

func _show(w: Array) -> void:
	var new_sig: String = w[0]
	if new_sig == sig:
		return
	var was_open := sig != ""
	var same_kind := was_open and new_sig.left(4) == sig.left(4)
	var keep_scroll := scroll.scroll_vertical if same_kind else 0
	sig = new_sig
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	if new_sig == "":
		if was_open:
			_fade = create_tween()
			_fade.tween_property(self, "modulate:a", 0.0, 0.16)
			_fade.tween_callback(func():
				if sig == "":
					visible = false)
		else:
			visible = false
		return
	if _fade:
		_fade.kill()
		_fade = null
	visible = true
	modulate.a = 1.0
	(w[1] as Callable).call()
	_fit()
	_refit()
	scroll.set_deferred("scroll_vertical", keep_scroll)
	if not same_kind:
		box.pivot_offset = box.size / 2
		box.scale = Vector2(0.92, 0.92)
		box.modulate.a = 0.0
		var tw := box.create_tween().set_parallel(true)
		tw.tween_property(box, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(box, "modulate:a", 1.0, 0.18)
		if not was_open:
			dim.modulate.a = 0.0
			create_tween().tween_property(dim, "modulate:a", 1.0, 0.2)
	if m._pad_mode or not same_kind:
		focus_first.call_deferred()

func _fit() -> void:
	var V: Vector2 = m.vsize()
	var w := minf(V.x - 16, 560.0 if not sig.begins_with("setup") else 640.0)
	content.custom_minimum_size.x = w - 50
	var ch := content.get_combined_minimum_size().y
	scroll.custom_minimum_size = Vector2(w - 44, minf(ch, V.y - 80))
	box.size = Vector2.ZERO
	box.reset_size()
	box.position = ((V - box.size) / 2).floor()

func _refit() -> void:
	for k in 3:
		await get_tree().process_frame
		if sig != "":
			_fit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and visible and sig != "":
		_fit.call_deferred()

func focus_first() -> void:
	if not is_open():
		return
	var b := _first_focusable(content)
	if b:
		b.grab_focus()

func _first_focusable(n: Node) -> Control:
	for c in n.get_children():
		if c is Control and c.visible:
			if (c is Button or c is LineEdit or c is CardView) and c.focus_mode != Control.FOCUS_NONE and not (c is BaseButton and c.disabled) and not (c is LineEdit):
				return c
			var r := _first_focusable(c)
			if r:
				return r
	return null

## Esc o B del mando: cierra la ventana de arriba si se puede cerrar.
func close_top() -> bool:
	if m.draft != null:
		m.draft = null
	elif m.help_open:
		m.help_open = false
	elif m.all_open:
		m.all_open = false
	elif Net.onl.open and Net.role != "" and Net.onl.view == "lobby" and Net.playing:
		Net.onl.open = false
	elif Net.onl.open and Net.role == "" and Game.S != null:
		Net.onl.open = false
	elif m.hist_open:
		m.hist_open = false
	else:
		return false
	refresh()
	return true

# ---------- piezas ----------

func _title(t: String, size := 34) -> Label:
	var l := Label.new()
	l.text = t
	l.theme_type_variation = "Title"
	l.add_theme_font_size_override("font_size", size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(l)
	return l

func _text(t: String, parent: Node = null, center := true, small := false) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.text = ("[center]%s[/center]" % t) if center else t
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if small:
		l.add_theme_font_size_override("normal_font_size", 14)
		l.add_theme_font_size_override("bold_font_size", 14)
		l.add_theme_color_override("default_color", UITheme.MUTED)
	(parent if parent else content).add_child(l)
	return l

func _h3(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.theme_type_variation = "H3"
	content.add_child(l)

func _row(parent: Node = null, align := FlowContainer.ALIGNMENT_CENTER) -> HFlowContainer:
	var r := HFlowContainer.new()
	r.alignment = align
	r.add_theme_constant_override("h_separation", 8)
	r.add_theme_constant_override("v_separation", 8)
	(parent if parent else content).add_child(r)
	return r

func _btn(parent: Node, t: String, cb: Callable, variation := "", disabled := false) -> Button:
	var b := Button.new()
	b.text = t
	b.theme_type_variation = variation
	b.disabled = disabled
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _swatch(parent: Node, col_key: String, cb: Callable, selected := false) -> Button:
	var b := Button.new()
	b.text = ML.CN[col_key]
	b.custom_minimum_size = Vector2(110, 64)
	var c: Color = ML.CARD_COLORS[col_key]
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb := UITheme.box(c if st == "normal" else c.lightened(0.12), 14, 4 if selected else 2, Color.WHITE if selected else Color(1, 1, 1, 0.4), 8)
		b.add_theme_stylebox_override(st, sb)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Color("#1a1024") if col_key == "y" else Color.WHITE)
	b.add_theme_font_override("font", UITheme.TITLE_FONT)
	b.add_theme_font_size_override("font_size", 22)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _lamp(parent: Node, i: int, lit := true) -> void:
	var l := ColorRect.new()
	l.custom_minimum_size = Vector2(14, 14)
	l.color = Color(ML.LIGHTS[i % 8]) if lit else Color(0.4, 0.35, 0.45)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(l)

func _act(d: Dictionary) -> void:
	for k in ["id", "c", "j", "v"]:
		if not d.has(k):
			d[k] = 0 if k in ["id", "j"] else ""
	Game.ui_act(d)

# ---------- fases ----------

func _b_info(t: String, msg: String) -> void:
	_title(t)
	_text(msg)

func _b_color() -> void:
	_title("Elige color")
	var S = Game.S
	if S.wait != null:
		_text(ML.label(S.wait))
	var r := _row()
	for c in ML.COL:
		_swatch(r, c, func(): _act({"a": "color", "c": c}))

func _b_pick(t: String, msg: String, a: String) -> void:
	_title(t)
	_text(msg)
	var S = Game.S
	var r := _row()
	for j in S.players.size():
		var q = S.players[j]
		if j == S.turn or q.out:
			continue
		_btn(r, "%s · %d cartas" % [q.name, q.hand.size()], func(): _act({"a": a, "j": j}))

func _b_copy() -> void:
	_title("Copia")
	_text("Elige el color y luego la carta en la que se convierte.")
	var r := _row()
	for c in ML.COL:
		_swatch(r, c, func():
			Game.COPYC = c
			refresh(), Game.COPYC == c)
	var g := _row()
	for v in Game.copy_opts():
		var card := {"id": 0, "c": "" if v in ML.WILDV else Game.COPYC, "v": v}
		var cv := CardView.new(card)
		cv.make_interactive()
		cv.custom_minimum_size = Vector2(56, 84)
		cv.tooltip_text = ML.label(card)
		cv.pressed.connect(func(): _act({"a": "copy", "v": v, "c": Game.COPYC}))
		g.add_child(cv)

func _b_cover() -> void:
	var S = Game.S
	var p = S.players[S.turn]
	var r := _row()
	_lamp(r, S.turn)
	_title(p.name, 40)
	_text("Pasa el dispositivo. Los demás, no miren.")
	if S.pending:
		_text("[b][color=#ff4d6d]Te llega un castigo de +%d.[/color][/b]" % S.pending)
	var b := _row()
	_btn(b, "Ver mis cartas", func(): _act({"a": "reveal"}), "HotButton")
	var c := _row()
	var l := Label.new()
	l.text = "¿Cada quien en su teléfono?"
	l.theme_type_variation = "Small"
	c.add_child(l)
	_btn(c, "Jugar en línea", m.open_online)

func _b_roulette() -> void:
	var S = Game.S
	var r = S.rr
	if r.mode == "gun":
		_title("Ruleta rusa")
		_text("Una bala en seis recámaras. Quien la reciba roba %d." % Game.R.rrN)
		var d := DrumView.new()
		d.ch = int(r.ch)
		d.done = bool(r.done)
		d.custom_minimum_size = Vector2(180, 180)
		d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		content.add_child(d)
		if r.get("spin", false) or (r.ch > 0 and not r.done):
			d.spin()
		var sh = S.players[r.shooter]
		if r.done:
			var bang := _title("¡BANG!", 56)
			bang.add_theme_color_override("font_color", UITheme.WARN)
			_text(r.msg)
		else:
			_text(("%s " % r.msg if r.msg != "" else "") + "Le toca a [b]%s[/b]." % ML.esc(sh.name))
			if sh.bot:
				_text("El bot aprieta…")
			elif _not_me(r.shooter):
				_text("Esperando a que %s apriete…" % ML.esc(sh.name))
			else:
				_btn(_row(), "Apretar el gatillo", func(): _act({"a": "pull"}), "WarnButton")
	else:
		_title("Ruleta de color")
		_text("[b]%s[/b] voltea hasta encontrar %s: %d cartas." % [ML.esc(S.players[r.victim].name), ML.CN[S.color], r.cards.size()])
		var g := _row()
		for c in r.cards:
			var cv := CardView.new(c)
			cv.custom_minimum_size = Vector2(44, 66)
			g.add_child(cv)
		_btn(_row(), "Seguir", func(): _act({"a": "rrok"}), "HotButton")

func _b_over() -> void:
	var S = Game.S
	var w = S.players[S.winner]
	var pts: bool = Game.R.points > 0
	var fin: bool = not pts or S.matchOver
	var t := ("¡%s gana la partida!" % w.name if fin else "%s gana la ronda" % w.name) if pts else "¡%s gana!" % w.name
	_title(t, 44)
	if pts:
		_text("+%d puntos por las cartas de los demás" % int(S.gain))
	var order := range(S.players.size())
	order.sort_custom(func(a, b):
		var qa = S.players[a]
		var qb = S.players[b]
		return int(qa.get("pts", 0)) > int(qb.get("pts", 0)) if pts else int(qa.wins) > int(qb.wins))
	for i in order:
		var q = S.players[i]
		var pc := PanelContainer.new()
		pc.theme_type_variation = "Row"
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		pc.add_child(hb)
		_lamp(hb, i)
		var nm := Label.new()
		nm.text = q.name
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(nm)
		var info := Label.new()
		info.theme_type_variation = "Small"
		var a := ("%d / %d pts" % [int(q.get("pts", 0)), Game.R.points]) if pts else ("%d victoria%s" % [int(q.wins), "" if int(q.wins) == 1 else "s"])
		info.text = a + (" · eliminado" if q.out else " · %d cartas" % q.hand.size())
		hb.add_child(info)
		content.add_child(pc)
	if Net.role == "guest":
		_text("Esperando a que el anfitrión siga…")
	else:
		var r := _row()
		_btn(r, "Siguiente ronda" if pts and not fin else "Revancha", m.again, "HotButton")
		_btn(r, "Cambiar mesa y reglas", m.open_setup)

func _b_all() -> void:
	var S = Game.S
	var vi := Game.viewer()
	var mine: bool = vi == S.turn and S.phase == "play" and not S.players[vi].bot
	var hand: Array = S.players[vi].hand.duplicate()
	hand.sort_custom(m._sorter())
	_title("Tus cartas (%d)" % hand.size())
	_text("Toca una carta para tirarla." if mine else "Todavía no es tu turno; aquí puedes revisar tu mano.", null, true, true)
	var V: Vector2 = m.vsize()
	var cw := clampf((minf(V.x - 16, 560.0) - 60) / 6.0 - 8, 48, 78)
	var g := _row()
	for c in hand:
		var cv := CardView.new(c)
		cv.make_interactive()
		cv.custom_minimum_size = Vector2(cw, cw * 1.5)
		var jump: bool = not mine and Game.can_jump(vi, c)
		var ok: bool = Game.can_play(c) if mine else jump
		cv.set_state(("ok" if ok else "no") if mine or jump else "", jump)
		cv.tooltip_text = ML.label(c) + ": " + ML.desc(c, Game.R)
		var id := int(c.id)
		cv.pressed.connect(func():
			if not ok:
				return
			m.all_open = false
			_act({"a": "play", "id": id}))
		g.add_child(cv)
	_btn(_row(), "Cerrar", func():
		m.all_open = false
		refresh(), "HotButton")

func _b_hist() -> void:
	_title("Historial")
	var S = Game.S
	var lines: Array = S.log if S else []
	_text("\n".join(lines) if lines.size() else "Sin jugadas todavía.", null, false)
	_btn(_row(), "Cerrar", func():
		m.hist_open = false
		refresh(), "HotButton")

func _b_help() -> void:
	_title("Las cartas")
	_text("Las cartas multicolor se tiran sobre cualquier carta. Las de color, solo sobre su color o sobre una carta igual. Las que tienen un rombo brillante son raras. Pasa el mouse sobre una carta, o déjala presionada en el teléfono, para ver qué hace.", null, false)
	_text("Puedes arrastrar una carta hasta la pila para tirarla. Con teclado: [b]1[/b] a [b]9[/b] tiran la carta jugable de ese lugar, [b]R[/b] roba, [b]P[/b] pasa, [b]U[/b] grita ¡Última! y [b]O[/b] ordena tu mano y [b]V[/b] muestra todas tus cartas. Con muchas cartas, desliza la mano de lado (o usa la rueda del mouse). Con mando: A tira, X roba o pasa, Y grita ¡Última!, B cierra y Start abre las reglas.", null, false)
	var R := Game.R
	var show := [[{"c": "r", "v": "7"}, "Número", "Tíralo sobre su mismo color o sobre el mismo número. Con la regla del 7 cambias tu mano y con la del 0 todos la pasan."],
		[{"c": "g", "v": "skip"}, "Salto", "El siguiente pierde el turno."], [{"c": "b", "v": "rev"}, "Reversa", "Cambia el sentido del juego."]]
	for k in ML.CARD_KEYS:
		if not R.cards.get(k[0], false):
			continue
		var col := ""
		if not k[0] in ["w", "plus99", "copy"] and (R.colorSp or k[0] in ["plus2", "all", "dis"]):
			col = "y"
		show.append([{"c": col, "v": ML.KEY_VALUE.get(k[0], k[0])}, k[1], k[2]])
	for s in show:
		var pc := PanelContainer.new()
		pc.theme_type_variation = "Row"
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		pc.add_child(hb)
		var cv := CardView.new(s[0])
		cv.custom_minimum_size = Vector2(48, 72)
		hb.add_child(cv)
		var t := _text("[b]%s[/b]\n%s" % [s[1], s[2]], hb, false)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		content.add_child(pc)
	_btn(_row(), "Entendido", func():
		m.help_open = false
		refresh(), "HotButton")

# ---------- en línea ----------

func _b_online() -> void:
	var o: Dictionary = Net.onl
	if Net.role == "":
		var t := _title("Mano Loca", 58)
		t.add_theme_constant_override("outline_size", 10)
		_text("Juega con tus amigos, cada quien desde su teléfono o computadora.")
		if str(o.err) != "":
			_text("[color=#ff8fa3][b]%s[/b][/color]" % ML.esc(o.err))
		var l := Label.new()
		l.text = "Tu nombre"
		content.add_child(l)
		var name_in := LineEdit.new()
		name_in.max_length = 16
		name_in.placeholder_text = "Escribe tu nombre"
		name_in.text = Net.my_name
		name_in.text_changed.connect(func(v): Net.my_name = v.strip_edges().left(16))
		content.add_child(name_in)
		var save_name := func() -> String:
			var v := name_in.text.strip_edges().left(16)
			if v != "":
				Store.set_v("ml-name", v)
				Net.my_name = v
			return v
		_btn(_row(), "Crear sala en línea", func():
			var n: String = save_name.call()
			if n == "":
				o.err = "Escribe tu nombre."
				sig = ""
				refresh()
				return
			Store.set_v("ml-host", null)
			Net.host(n), "HotButton")
		_text("¿Te pasaron un código? Entra a su partida:")
		var jr := HBoxContainer.new()
		jr.add_theme_constant_override("separation", 8)
		content.add_child(jr)
		var code_in := LineEdit.new()
		code_in.max_length = 5
		code_in.placeholder_text = "Código"
		code_in.text = str(o.code)
		code_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		code_in.text_changed.connect(func(v): o.code = v)
		jr.add_child(code_in)
		var join_cb := func():
			var n: String = save_name.call()
			o.code = code_in.text
			if n == "":
				o.err = "Escribe tu nombre."
				sig = ""
				refresh()
				return
			Net.join(n, code_in.text)
		_btn(jr, "Entrar", join_cb, "HotButton")
		code_in.text_submitted.connect(func(_v): join_cb.call())
		_text("O juega en este dispositivo, pasándolo de mano en mano o contra bots:")
		_btn(_row(), "Seguir jugando aquí" if o.started and Game.S != null else "Jugar en este dispositivo", func():
			save_name.call()
			o.open = false
			o.started = true
			o.err = ""
			if Game.S == null:
				Game.new_game(false)
			else:
				Game.render()
			refresh())
		var st = Store.get_v("ml-stats", {})
		if st is Dictionary and int(st.get("played", 0)) > 0:
			var pl := int(st.played)
			var wn := int(st.get("won", 0))
			_text("En este dispositivo: %d partida%s jugada%s, %d ganada%s." % [pl, "" if pl == 1 else "s", "" if pl == 1 else "s", wn, "" if wn == 1 else "s"], null, true, true)
		return
	if o.view == "wait":
		_title("Conectando…")
		_text(ML.esc(o.msg if str(o.msg) != "" else "Un momento."))
		_btn(_row(), "Cancelar", func(): Net.leave_room())
		return
	var host := Net.role == "host"
	_title("Sala")
	_text("Comparte este código con tus amigos:" if host else "Estás en la sala")
	var code := _title(Net.code, 54)
	code.add_theme_color_override("font_color", Color.WHITE)
	var lk := Net.link() if host else ""
	if lk != "":
		_text("o esta liga: [b]%s[/b]" % ML.esc(lk), null, true, true)
		_btn(_row(), "¡Copiada!" if o.copied else "Copiar liga", func():
			DisplayServer.clipboard_set(lk)
			o.copied = true
			sig = ""
			refresh())
	for i in Net.seats.size():
		var s = Net.seats[i]
		var pc := PanelContainer.new()
		pc.theme_type_variation = "Row"
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		pc.add_child(hb)
		_lamp(hb, i)
		var nm := Label.new()
		nm.text = s.name
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(nm)
		var st := Label.new()
		st.theme_type_variation = "Small"
		var is_host: bool = s.get("host", false) or s.get("peer") == "host"
		st.text = "anfitrión" if is_host else ("desconectado, juega un bot" if s.get("lost", false) else ("bot" if s.bot else "en línea"))
		if s.get("rtt") != null and host:
			var c = Net._conns.get(s.get("peer", ""))
			if c and c.rtt != null:
				st.text += " · %d ms" % c.rtt
		elif s.get("rtt") != null:
			st.text += " · %d ms" % s.rtt
		hb.add_child(st)
		if host and s.get("peer") != "host" and (s.bot or not Net.playing):
			_btn(hb, "Quitar", func(): Net.remove_seat(i))
		content.add_child(pc)
	var rr := HBoxContainer.new()
	rr.add_theme_constant_override("separation", 8)
	content.add_child(rr)
	var rn := LineEdit.new()
	rn.max_length = 16
	rn.placeholder_text = "Cambiar mi nombre"
	rn.text = Net.my_name
	rn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rr.add_child(rn)
	_btn(rr, "Cambiar nombre", func(): Net.rename_me(rn.text))
	if host:
		var r := _row()
		_btn(r, "Añadir bot", Net.add_bot, "", Net.seats.size() >= 8)
		_btn(r, "Reglas", m.open_setup)
		_btn(r, "Nueva partida" if Net.playing else "Empezar", Net.start_match, "HotButton", Net.seats.size() < 2)
		if Net.playing:
			_text("Quien entre a mitad de partida juega desde la siguiente.", null, true, true)
	else:
		_text("Hay una partida en curso; entras en la siguiente." if Net.playing and Net.me < 0 else ("Esperando a que el anfitrión empiece…" if not Net.playing else "Ya estás en la partida."))
	var f := _row()
	if Net.playing:
		_btn(f, "Volver a la mesa", func():
			o.open = false
			refresh())
	_btn(f, "Salir de la sala", func(): Net.leave_room(), "WarnButton")

# ---------- mesa y reglas ----------

func _seg(parent: Node, key: String, opts: Array) -> void:
	var d = m.draft
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 4)
	parent.add_child(r)
	for o in opts:
		var v = o[0]
		var sel: bool = str(d.R.get(key)) == str(v)
		_btn(r, o[1], func():
			d.R[key] = v
			d.R = ML.normalize(d.R)
			refresh(), "OnButton" if sel else "")

func _opt_row(name: String, desc: String) -> Array:
	var pc := PanelContainer.new()
	pc.theme_type_variation = "Row"
	var hb := HFlowContainer.new()
	hb.add_theme_constant_override("h_separation", 10)
	pc.add_child(hb)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	vb.custom_minimum_size.x = 220
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	var l := Label.new()
	l.text = name
	vb.add_child(l)
	if desc != "":
		var s := Label.new()
		s.text = desc
		s.theme_type_variation = "Small"
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(s)
	content.add_child(pc)
	return [pc, hb]

func _toggle(key: String, name: String, desc: String) -> void:
	var d = m.draft
	var parts := _opt_row(name, desc)
	var cb := CheckButton.new()
	cb.button_pressed = bool(d.R.get(key, false))
	cb.focus_mode = Control.FOCUS_ALL
	cb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cb.toggled.connect(func(on):
		d.R[key] = on
		d.R = ML.normalize(d.R)
		refresh())
	parts[1].add_child(cb)

func _num(key: String, name: String, desc: String, lim: Array) -> void:
	var d = m.draft
	var parts := _opt_row(name, desc)
	var sp := SpinBox.new()
	sp.min_value = lim[0]
	sp.max_value = lim[1]
	sp.value = int(d.R.get(key, 0))
	sp.custom_minimum_size.x = 110
	sp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sp.value_changed.connect(func(v): d.R[key] = int(v))
	parts[1].add_child(sp)

func _b_setup() -> void:
	var d = m.draft
	_title("Mesa y reglas")
	if Net.role != "":
		_text("Los jugadores se manejan en la sala en línea.")
	else:
		_h3("Jugadores (%d)" % d.seats.size())
		for i in d.seats.size():
			var s = d.seats[i]
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 8)
			_lamp(hb, i)
			var le := LineEdit.new()
			le.text = s.name
			le.max_length = 16
			le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			le.text_changed.connect(func(v): s.name = v.strip_edges() if v.strip_edges() != "" else "Jugador %d" % (i + 1))
			hb.add_child(le)
			var ob := OptionButton.new()
			ob.add_item("Persona")
			ob.add_item("Bot")
			ob.selected = 1 if s.bot else 0
			ob.item_selected.connect(func(k):
				s.bot = k == 1
				refresh())
			hb.add_child(ob)
			_btn(hb, "Quitar", func():
				d.seats.remove_at(i)
				refresh(), "", d.seats.size() <= 2)
			content.add_child(hb)
		_btn(_row(null, FlowContainer.ALIGNMENT_BEGIN), "Añadir jugador", func():
			d.seats.append({"name": "Jugador %d" % (d.seats.size() + 1), "bot": false})
			refresh(), "", d.seats.size() >= 8)
	_h3("Modo de juego")
	var mode := ML.preset_of(d.R)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	content.add_child(g)
	for k in ML.PRESET_ORDER:
		var b := Button.new()
		b.text = "%s\n%s" % [k, ML.PRESET_TXT[k]]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.theme_type_variation = "OnButton" if mode == k else ""
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(150, 74)
		b.add_theme_font_size_override("font_size", 14)
		b.focus_mode = Control.FOCUS_ALL
		b.pressed.connect(func():
			d.R = ML.preset(k)
			refresh())
		g.add_child(b)
	if mode == "":
		_text("[i]Modo personalizado[/i]", null, true, true)
	_h3("Cartas en el mazo")
	_text("Toca una carta para quitarla o ponerla.", null, false, true)
	var chips := _row()
	for k in ML.CARD_KEYS:
		var key: String = k[0]
		var on := bool(d.R.cards.get(key, false))
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = on
		b.theme_type_variation = "OnButton" if on else ""
		b.custom_minimum_size = Vector2(92, 104)
		b.focus_mode = Control.FOCUS_ALL
		b.tooltip_text = k[2]
		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(vb)
		var sample := {"id": 0, "c": "" if key in ["w", "plus99", "copy"] else "r", "v": ML.KEY_VALUE.get(key, key)}
		var cv := CardView.new(sample)
		cv.custom_minimum_size = Vector2(38, 57)
		cv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.modulate.a = 1.0 if on else 0.35
		vb.add_child(cv)
		var l := Label.new()
		l.text = k[1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 12)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 86
		vb.add_child(l)
		b.toggled.connect(func(v):
			d.R.cards[key] = v
			d.R = ML.normalize(d.R)
			refresh())
		chips.add_child(b)
	var pr := _opt_row("Cartas especiales", "Cuántas hay en el mazo")
	_seg(pr[1], "rarity", [["rara", "Pocas"], ["normal", "Normales"], ["mucha", "Muchas"]])
	_toggle("colorSp", "Especiales también de color", "Además de las multicolor, salen +4, Trueque, Escudo y demás de un solo color")
	for grp in ML.TOGGLES:
		_h3(grp[0])
		for it in grp[1]:
			var t: String = it[3] if it.size() > 3 else ""
			if t == "seg":
				var r := _opt_row(it[1], it[2])
				_seg(r[1], it[0], it[4])
			elif t == "num":
				_num(it[0], it[1], it[2], it[4])
			else:
				_toggle(it[0], it[1], it[2])
	var f := _row()
	_btn(f, "Cancelar", func():
		m.draft = null
		refresh())
	_btn(f, "Repartir", _deal, "HotButton")

func _deal() -> void:
	var d = m.draft
	m.draft = null
	Game.save_setup(d.R, null if Net.role != "" else d.seats)
	if Net.role == "host":
		Net.onl.open = false
		Net.start_match()
	else:
		Net.onl.open = false
		Game.new_game(false)
	refresh()
