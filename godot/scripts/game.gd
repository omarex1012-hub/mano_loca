extends Node
## Motor del juego. En línea solo el anfitrión lo corre; los invitados reciben el estado ya armado.

signal changed
signal emote(p: int, i: int)

var R: Dictionary
var SEATS: Array
var S = null
var uid := 0
var COPYC := "r"

var _gen := 0
var _jgen := 0
var _cgen := 0
var _wd_sig := ""
var _wd_t := 0

func _ready() -> void:
	R = ML.normalize(Store.get_v("ml-rules3", ML.preset("Frenético")))
	SEATS = []
	for s in Store.get_v("ml-seats", [{"name": "Jugador 1", "bot": false}, {"name": "Bot Coco", "bot": true}, {"name": "Bot Pepe", "bot": true}]):
		SEATS.append({"name": str(s.name), "bot": bool(s.bot)})
	var t := Timer.new()
	t.wait_time = 0.25
	t.autostart = true
	t.timeout.connect(_tick)
	add_child(t)
	var w := Timer.new()
	w.wait_time = 1.0
	w.autostart = true
	w.timeout.connect(_watchdog)
	add_child(w)

static func now() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)

func is_guest() -> bool:
	return Net.role == "guest"

func render() -> void:
	changed.emit()

func sched(f: Callable, ms: int) -> void:
	_gen += 1
	if is_guest():
		return
	var g := _gen
	get_tree().create_timer(ms / 1000.0).timeout.connect(func():
		if g == _gen and S != null:
			f.call())

func unsched() -> void:
	_gen += 1

func next_uid() -> int:
	uid += 1
	return uid

func log_msg(m: String) -> void:
	S.log.push_front(m)
	if S.log.size() > 40:
		S.log.resize(40)

func b(name) -> String:
	return "[b]" + ML.esc(name) + "[/b]"

# ---------- mazo ----------

func _add(d: Array, c: String, v: String) -> void:
	d.append({"id": next_uid(), "c": c, "v": v})

func _on(k: String) -> bool:
	return bool(R.cards.get(k, false))

func build_deck() -> Array:
	var d := []
	var m: float = {"rara": 0.5, "normal": 1.0, "mucha": 2.0}.get(R.rarity, 1.0)
	for c in ML.COL:
		_add(d, c, "0")
		for n in range(1, 10):
			_add(d, c, str(n))
			_add(d, c, str(n))
		for k in 2:
			_add(d, c, "skip")
			_add(d, c, "rev")
			if _on("plus2"):
				_add(d, c, "+2")
	if _on("w"):
		for k in 4:
			_add(d, "", "w")
	var multi := [["plus4", "+4", 4], ["plus6", "+6", 2], ["plus10", "+10", 1], ["plus99", "+99", 1], ["trade", "trade", 2], ["gift", "gift", 2], ["shield", "shield", 2], ["rr", "rr", 2], ["spy", "spy", 1], ["copy", "copy", 1]]
	for e in multi:
		if _on(e[0]):
			var cnt: int = maxi(1, roundi(e[2] * m))
			if e[0] == "plus99":
				# la bomba es rarísima: muchos mazos no traen ninguna
				cnt = 1 if randf() < {"rara": 0.15, "normal": 0.25, "mucha": 0.4}.get(R.rarity, 0.25) else 0
			for j in cnt:
				_add(d, "", e[1])
	var colr := [["all", "all", 4, true], ["dis", "dis", 4, true], ["plus4", "+4", 4, false], ["plus6", "+6", 4, false], ["plus10", "+10", 2, false], ["trade", "trade", 4, false], ["gift", "gift", 4, false], ["shield", "shield", 4, false], ["rr", "rr", 4, false], ["spy", "spy", 4, false]]
	for e in colr:
		if not _on(e[0]) or (not e[3] and not R.colorSp):
			continue
		var tot := roundi(e[2] * m)
		var o := randi() % 4
		for j in tot:
			_add(d, ML.COL[(o + j) % 4], e[1])
	if R.mode == "rr":
		for c in ML.COL:
			for k in 3:
				_add(d, c, "rr")
		for k in 4:
			_add(d, "", "rr")
	return d

## Reparto justo: cada quien recibe casi la misma cantidad de cartas fuertes y nadie empieza con +10 o +99.
func fair_deal(players: Array, deck: Array) -> Array:
	var need: int = players.size() * R.start
	var pool := []
	var rest := []
	for c in deck:
		if pool.size() < need and c.v != "+99" and c.v != "+10":
			pool.append(c)
		else:
			rest.append(c)
	var pw := pool.filter(func(c): return ML.power(c))
	var nm := pool.filter(func(c): return not ML.power(c))
	pw.shuffle()
	nm.shuffle()
	var order := players.duplicate()
	order.shuffle()
	for p in players:
		p.hand = []
	var cap := ceili(R.start * 0.45)
	var k := 0
	for c in pw:
		var p = order[k % order.size()]
		if p.hand.size() < cap:
			p.hand.append(c)
			k += 1
		else:
			rest.append(c)
	for p in players:
		while p.hand.size() < R.start and nm.size() > 0:
			p.hand.append(nm.pop_back())
		while p.hand.size() < R.start and rest.size() > 0:
			p.hand.append(rest.pop_front())
	rest.append_array(nm)
	rest.shuffle()
	return rest

# ---------- partida ----------

func end_round() -> void:
	var w = S.players[S.winner]
	w.wins += 1
	var g := 0
	for q in S.players:
		if q == w:
			continue
		if q.out:
			g += 50
		else:
			for c in q.hand:
				g += ML.card_pts(c)
	S.gain = g
	w.pts = int(w.get("pts", 0)) + g
	S.matchOver = R.points == 0 or w.pts >= R.points
	S.phase = "over"
	S.chal = null
	log_msg(("%s suma %d puntos." % [b(w.name), g]) if R.points else ("%s se quedó sin cartas." % b(w.name)))

func new_game(keep_wins: bool) -> void:
	unsched()
	var old = S
	var seats: Array = Net.seats if Net.role == "host" else SEATS
	var players := []
	for s in seats:
		var prev = null
		if keep_wins and old != null:
			for q in old.players:
				if q.name == s.name:
					prev = q
		players.append({"name": s.name, "bot": bool(s.bot), "peer": s.get("peer", null), "cid": s.get("cid", ""), "hand": [], "out": false, "said": false,
			"wins": int(prev.wins) if prev != null else 0,
			"pts": int(prev.get("pts", 0)) if prev != null and not old.matchOver else 0})
	var deck := build_deck()
	while deck.size() < players.size() * R.start + 30:
		deck.append_array(build_deck())
	deck.shuffle()
	deck = fair_deal(players, deck)
	var i := -1
	for k in deck.size():
		if ML.is_num(deck[k].v):
			i = k
			break
	var first = deck.pop_at(i)
	S = {"gid": randi() % 1000000000, "catchable": null, "peek": null, "chal": null, "gain": 0, "matchOver": false,
		"tpl": build_deck() if R.infinite else null, "bag": null, "deadline": 0, "players": players, "deck": deck, "pile": [first],
		"color": first.c, "dir": 1, "turn": randi() % players.size(), "pending": 0, "pendMin": 0, "drew": false, "phase": "play",
		"winner": null, "wait": null, "rr": null, "log": [], "lastBy": -1}
	var nueva := "ronda" if R.points and keep_wins and old != null and not old.matchOver else "partida"
	log_msg("Nueva %s. Empieza %s." % [nueva, b(cur().name)])
	begin()

func cur():
	return S.players[S.turn]

func alive() -> Array:
	return S.players.filter(func(p): return not p.out)

func humans() -> int:
	return alive().filter(func(p): return not p.bot).size()

func top_card():
	return S.pile.back() if S.pile.size() > 0 else null

func next_alive(t: int) -> int:
	var n: int = S.players.size()
	var k := 0
	while true:
		t = (t + S.dir + n) % n
		k += 1
		if not S.players[t].out or k >= n:
			break
	return t

func can_play(c) -> bool:
	if S.pending > 0:
		return c.v == "copy" or (R.stack and ML.dv(c) >= S.pendMin) or c.v == "shield" or (R.dodge and (c.v == "skip" or c.v == "rev") and c.c == S.color)
	var t = top_card()
	return ML.is_wild(c) or c.c == S.color or (not ML.is_wild(t) and c.v == t.v)

func take_card():
	if R.infinite and S.tpl != null:
		if S.bag == null or S.bag.is_empty():
			S.bag = []
			for t in S.tpl:
				S.bag.append({"c": t.c, "v": t.v})
			S.bag.shuffle()
		var t = S.bag.pop_back()
		if t.v == "+99" and randf() < 0.75 and S.bag.size() > 0:
			S.bag.push_front(t)
			t = S.bag.pop_back()
		return {"id": next_uid(), "c": t.c, "v": t.v}
	if S.deck.is_empty():
		var t = S.pile.pop_back()
		S.deck = S.pile
		S.deck.shuffle()
		S.pile = [t]
		if S.deck.is_empty():
			return null
	return S.deck.pop_back()

func draw_for(i: int, n: int) -> int:
	var p = S.players[i]
	var got := 0
	for k in n:
		var c = take_card()
		if c == null:
			break
		p.hand.append(c)
		got += 1
	p.said = false
	if R.mercyMax > 0 and not p.out and p.hand.size() >= R.mercyMax:
		p.out = true
		if not R.infinite:
			S.deck.append_array(p.hand)
			S.deck.shuffle()
		p.hand = []
		log_msg("%s llegó a %d cartas y queda eliminado." % [b(p.name), R.mercyMax])
		var a := alive()
		if a.size() == 1:
			S.winner = S.players.find(a[0])
	return got

func begin() -> void:
	S.drew = false
	S.rr = null
	S.deadline = 0
	if S.winner != null:
		end_round()
		render()
		return
	var p = cur()
	if p.bot:
		S.phase = "play"
		render()
		sched(bot_move, 900)
	elif Net.role == "" and humans() > 1 and R.cover:
		S.phase = "cover"
		render()
	else:
		S.phase = "play"
		arm()
		render()

func arm() -> void:
	S.deadline = now() + R.timerS * 1000 if R.timerS > 0 else 0

func time_up() -> void:
	log_msg("%s se quedó sin tiempo." % b(cur().name))
	if S.pending:
		do_draw()
		return
	draw_for(S.turn, 1)
	advance(1)

func _tick() -> void:
	if S == null:
		return
	if S.catchable != null and not is_guest() and (now() > S.catchable.until or S.players[S.catchable.who].hand.size() != 1):
		S.catchable = null
		render()
	if not S.deadline:
		return
	if not is_guest() and now() >= S.deadline and S.phase == "play" and not cur().bot:
		S.deadline = 0
		time_up()

func advance(n: int) -> void:
	var t: int = S.turn
	for k in n:
		t = next_alive(t)
	S.turn = t
	begin()
	sched_jump()

# ---------- cortar y atrapar ----------

func can_jump(i: int, c) -> bool:
	if S == null or not R.jumpIn or S.phase != "play" or S.pending != 0 or i < 0 or i == S.turn or i >= S.players.size():
		return false
	var t = top_card()
	if S.players[i].out or t == null or c == null or ML.is_wild(c) or ML.is_wild(t) or t.get("copy", false):
		return false
	return c.c == t.c and c.v == t.v

func jump_in(i: int, id: int) -> bool:
	var c = _find(S.players[i].hand, id)
	if c == null or not can_jump(i, c):
		return false
	unsched()
	S.turn = i
	S.drew = false
	S.phase = "play"
	S.deadline = 0
	log_msg("¡%s corta con %s!" % [b(S.players[i].name), ML.label(c)])
	play(id)
	return true

func sched_jump() -> void:
	_jgen += 1
	if not R.jumpIn or is_guest() or S == null or S.phase != "play" or S.pending:
		return
	var t = top_card()
	var odds: float = {"facil": 0.1, "normal": 0.3, "dificil": 0.65}.get(R.bots, 0.3)
	var cands := []
	for i in S.players.size():
		var p = S.players[i]
		if p.bot and i != S.turn and not p.out and p.hand.any(func(c): return can_jump(i, c)):
			cands.append(i)
	if cands.is_empty() or randf() > odds:
		return
	var i: int = cands.pick_random()
	var gid = S.gid
	var tid = t.id
	var g := _jgen
	get_tree().create_timer(0.7 + randf() * 0.9).timeout.connect(func():
		if g != _jgen or S == null or S.gid != gid or top_card() == null or top_card().id != tid:
			return
		var p = S.players[i]
		for c in p.hand:
			if can_jump(i, c):
				if p.hand.size() == 2:
					p.said = randf() > 0.1
				jump_in(i, c.id)
				return)

func catch_last(by: int) -> void:
	var k = S.catchable
	if k == null or now() > k.until or by == k.who or by < 0 or by >= S.players.size() or S.players[by].out:
		return
	var v = S.players[k.who]
	S.catchable = null
	draw_for(k.who, 2)
	log_msg("¡%s atrapó a %s! No gritó ¡Última! y roba 2." % [b(S.players[by].name), b(v.name)])
	render()

func sched_catch() -> void:
	_cgen += 1
	if is_guest():
		return
	var k = S.catchable
	if k == null:
		return
	var odds: float = {"facil": 0.35, "normal": 0.7, "dificil": 0.95}.get(R.bots, 0.7)
	var bots := []
	for i in S.players.size():
		if i != k.who and S.players[i].bot and not S.players[i].out:
			bots.append(i)
	if bots.is_empty() or randf() > odds:
		return
	var by: int = bots.pick_random()
	var g := _cgen
	var who = k.who
	get_tree().create_timer(1.2 + randf() * (0.9 if R.bots == "dificil" else 2.0)).timeout.connect(func():
		if g == _cgen and S != null and S.catchable != null and S.catchable.who == who:
			catch_last(by))

# ---------- jugar ----------

func _find(hand: Array, id: int):
	for c in hand:
		if int(c.id) == id:
			return c
	return null

func play(id: int) -> void:
	var i: int = S.turn
	var p = cur()
	var c = _find(p.hand, id)
	if c == null or not can_play(c):
		return
	p.hand.erase(c)
	S.lastBy = i
	S.chal = {"by": i, "could": p.hand.any(func(x): return x.c == S.color)} if R.challenge and ML.is_wild(c) and c.v == "+4" and S.pending == 0 else null
	var extra := []
	if R.multi and ML.is_num(c.v):
		extra = p.hand.filter(func(x): return x.v == c.v)
	if c.v == "dis":
		extra = p.hand.filter(func(x): return x.c == c.c)
	for x in extra:
		p.hand.erase(x)
	S.pile.append_array(extra)
	S.pile.append(c)
	if R.infinite and S.pile.size() > 40:
		S.pile = S.pile.slice(S.pile.size() - 40)
	var mas := ""
	if extra.size():
		mas = " y %d carta%s más" % [extra.size(), "s" if extra.size() > 1 else ""]
	log_msg("%s tira %s%s." % [b(p.name), ML.label(c), mas])
	if p.hand.size() == 1 and R.last:
		if p.said:
			log_msg("%s grita ¡Última!" % b(p.name))
		elif R.catchLast:
			S.catchable = {"who": i, "until": now() + 4000}
			sched_catch()
		else:
			draw_for(i, 2)
			log_msg("%s no gritó ¡Última! y roba 2." % b(p.name))
	p.said = false
	if p.out:
		advance(1)
		return
	if p.hand.is_empty() and R.numEnd and not ML.is_num(c.v):
		draw_for(i, 2)
		log_msg("%s no puede terminar con una especial y roba 2." % b(p.name))
		if p.out:
			advance(1)
			return
	if p.hand.is_empty():
		S.winner = i
		end_round()
		render()
		return
	if c.v == "copy":
		S.wait = c
		if p.bot:
			var bc := bot_copy(p)
			apply_copy(bc.v, bc.c)
		else:
			S.phase = "copy"
			COPYC = S.color
			render()
		return
	if ML.is_wild(c):
		if p.bot:
			S.color = bot_color(p)
			log_msg("Color elegido: %s." % ML.CN[S.color])
			after(c)
		else:
			S.phase = "color"
			S.wait = c
			render()
	else:
		S.color = c.c
		after(c)

func _weakest_rival():
	var o := alive().filter(func(q): return q != cur())
	o.sort_custom(func(a, c): return a.hand.size() < c.hand.size())
	return o[0]

func after(c) -> void:
	var v: String = c.v
	if ML.dv(c):
		S.pending += ML.dv(c)
		S.pendMin = ML.dv(c)
		log_msg("¡Castigo acumulado: +%d!" % S.pending)
		advance(1)
	elif v == "shield":
		if S.pending:
			log_msg("Escudo: se anula el castigo de +%d." % S.pending)
		S.pending = 0
		S.pendMin = 0
		advance(1)
	elif v == "all":
		log_msg("%s salta a todos y vuelve a jugar." % b(cur().name))
		advance(0)
	elif v == "gift":
		var me: int = S.turn
		for j in S.players.size():
			if j != me and not S.players[j].out:
				draw_for(j, 2)
		log_msg("Lluvia: todos los demás roban 2.")
		advance(1)
	elif v == "skip":
		log_msg("Pierde el turno %s." % b(S.players[next_alive(S.turn)].name))
		advance(2)
	elif v == "rev":
		S.dir *= -1
		advance(2 if alive().size() == 2 else 1)
	elif ((v == "7" and R.r7) or v == "trade") and alive().size() > 1:
		if cur().bot:
			swap(S.players.find(_weakest_rival()))
		else:
			S.phase = "swap"
			render()
	elif v == "0" and R.r0:
		rotate()
		advance(1)
	elif v == "spy" and alive().size() > 1:
		if cur().bot:
			var o = _weakest_rival()
			S.peek = {"by": S.turn, "target": S.players.find(o)}
			S.phase = "peek"
			log_msg("%s muestra a todos las cartas de %s." % [b(cur().name), b(o.name)])
			render()
			sched(_end_peek, 4500)
		else:
			S.phase = "spy"
			render()
	elif v == "rr":
		roulette()
	else:
		advance(1)

func _end_peek() -> void:
	if S.phase == "peek":
		S.peek = null
		S.phase = "play"
		advance(1)

func copy_opts() -> Array:
	return ML.COPY_OPTS.filter(func(v): return (v == "shield" or (R.stack and ML.dv({"v": v}) >= S.pendMin)) if S.pending > 0 else true)

func apply_copy(v: String, col: String) -> void:
	var c = S.wait
	if c == null or not v in copy_opts() or not col in ML.COL:
		return
	var i: int = S.turn
	var p = cur()
	c.v = v
	c.c = "" if v in ML.WILDV else col
	c.copy = true
	S.wait = null
	S.phase = "play"
	S.color = col
	log_msg("La Copia de %s se vuelve %s%s." % [b(p.name), ML.label(c), "" if c.c != "" else " (" + ML.CN[col] + ")"])
	var extra := []
	if v == "dis":
		extra = p.hand.filter(func(x): return x.c == col)
	elif R.multi and ML.is_num(v):
		extra = p.hand.filter(func(x): return x.v == v)
	if extra.size():
		for x in extra:
			p.hand.erase(x)
		var top = S.pile.pop_back()
		S.pile.append_array(extra)
		S.pile.append(top)
		log_msg("%s tira %d carta%s más." % [b(p.name), extra.size(), "s" if extra.size() > 1 else ""])
	if p.hand.is_empty():
		S.winner = i
		end_round()
		render()
		return
	after(c)

func bot_copy(p) -> Dictionary:
	var col := bot_color(p)
	var opts := copy_opts()
	var nx = S.players[next_alive(S.turn)]
	var hard: bool = R.bots == "dificil"
	var v: String
	if S.pending > 0:
		var o := opts.filter(func(x): return x != "shield")
		o.sort_custom(func(a, c): return ML.dv({"v": a}) < ML.dv({"v": c}))
		v = o[0] if o.size() else "shield"
	elif nx.hand.size() <= (4 if hard else 2):
		v = "+4" if "+4" in opts else "skip"
	else:
		v = "trade" if hard and "trade" in opts and alive().any(func(q): return q != p and q.hand.size() < p.hand.size() - 3) else "w"
	return {"v": v, "c": col}

func swap(j: int) -> void:
	var p = cur()
	var o = S.players[j]
	var h = p.hand
	p.hand = o.hand
	o.hand = h
	p.said = false
	o.said = false
	log_msg("%s cambia su mano con %s." % [b(p.name), b(o.name)])
	advance(1)

func rotate() -> void:
	var idx := []
	for i in S.players.size():
		if not S.players[i].out:
			idx.append(i)
	var m := idx.size()
	var hands := idx.map(func(i): return S.players[i].hand)
	for k in m:
		S.players[idx[(k + S.dir + m) % m]].hand = hands[k]
		S.players[idx[k]].said = false
	log_msg("Regla del 0: todos pasan su mano.")

func roulette() -> void:
	if R.rrMode == "gun":
		S.rr = {"mode": "gun", "shooter": next_alive(S.turn), "bullet": randi() % 6, "ch": 0, "msg": "", "done": false}
		S.phase = "roulette"
		render()
		if S.players[S.rr.shooter].bot:
			sched(pull, 1100)
	else:
		var v := next_alive(S.turn)
		var got := []
		var guard := 0
		while guard < 300:
			guard += 1
			var c = take_card()
			if c == null:
				break
			got.append(c)
			if c.c == S.color:
				break
		S.players[v].hand.append_array(got)
		draw_for(v, 0)
		log_msg("Ruleta de color: %s voltea %d cartas y pierde el turno." % [b(S.players[v].name), got.size()])
		S.rr = {"mode": "color", "victim": v, "cards": got}
		S.phase = "roulette"
		render()
		sched(end_rr, 2600)

func pull() -> void:
	var r = S.rr
	if r == null or r.mode != "gun" or r.done:
		return
	var p = S.players[r.shooter]
	if r.ch == r.bullet:
		r.done = true
		r.msg = "¡BANG! %s roba %d." % [ML.esc(p.name), R.rrN]
		draw_for(r.shooter, R.rrN)
		log_msg("Ruleta rusa: %s recibe la bala y roba %d." % [b(p.name), R.rrN])
		render()
		sched(end_rr, 1900)
	else:
		r.ch += 1
		r.msg = "Clic. %s se salva." % ML.esc(p.name)
		r.shooter = next_alive(r.shooter)
		r.spin = true
		render()
		r.spin = false
		if S.players[r.shooter].bot:
			sched(pull, 1100)

func end_rr() -> void:
	var r = S.rr
	if r == null:
		return
	unsched()
	S.rr = null
	S.phase = "play"
	if S.winner != null:
		begin()
		return
	if r.mode == "color" and not S.players[r.victim].out:
		advance(2)
	else:
		advance(1)

func do_draw() -> void:
	var i: int = S.turn
	var p = cur()
	S.chal = null
	if S.pending > 0:
		var n: int = S.pending
		S.pending = 0
		S.pendMin = 0
		draw_for(i, n)
		log_msg("%s se come %d cartas." % [b(p.name), n])
		advance(1)
		return
	if S.drew:
		return
	var g := 0
	if R.drawUntil:
		while true:
			if not draw_for(i, 1):
				break
			g += 1
			if p.out or can_play(p.hand.back()) or g >= 10:
				break
	else:
		g = draw_for(i, 1)
	S.drew = true
	log_msg("%s roba %d carta%s." % [b(p.name), g, "" if g == 1 else "s"])
	if p.out:
		advance(1)
		return
	if R.forcePlay:
		var l = p.hand.back() if p.hand.size() else null
		if l != null and can_play(l):
			log_msg("%s tira lo que robó." % b(p.name))
			if p.bot and p.hand.size() == 2:
				p.said = randf() > 0.15
			play(l.id)
			return
	if not p.hand.any(func(c): return can_play(c)):
		S.phase = "wait"
		log_msg("%s no puede jugar y pasa." % b(p.name))
		render()
		sched(func(): advance(1), 1000)
		return
	render()
	if p.bot:
		sched(bot_move, 800)

func challenge() -> void:
	var ch = S.chal
	if ch == null or S.pending != 4:
		return
	var me: int = S.turn
	var by := int(ch.by)
	S.chal = null
	S.pending = 0
	S.pendMin = 0
	if ch.could:
		draw_for(by, 4)
		log_msg("¡Desafío ganado! %s tenía el color y roba 4." % b(S.players[by].name))
		if S.winner != null:
			begin()
			return
		render()
		if cur().bot:
			sched(bot_move, 800)
	else:
		draw_for(me, 6)
		log_msg("Desafío perdido: %s roba 6." % b(cur().name))
		advance(1)

func bot_color(p) -> String:
	var n := {"r": 0, "y": 0, "g": 0, "b": 0}
	for c in p.hand:
		if c.c != "":
			n[c.c] += 1
	var cols := ML.COL.duplicate()
	cols.shuffle()
	cols.sort_custom(func(a, c): return n[a] > n[c])
	return cols[0]

func _bot_score(c, p, nx, lead: int) -> float:
	var lvl: String = R.bots
	if lvl == "facil":
		return randf()
	var s := 0.0
	if ML.is_wild(c):
		s -= 9 if lvl == "dificil" else 5
	if c.c == S.color:
		s += 2
	if (ML.dv(c) or c.v == "skip") and nx.hand.size() <= 3:
		s += 8
	if ML.dv(c) == 99:
		s -= 3
	if c.v == "7" and R.r7:
		s += 1
	if lvl == "dificil":
		if (ML.dv(c) or c.v == "skip") and lead <= 2:
			s += 6
		if c.c != "" and p.hand.filter(func(x): return x.c == c.c).size() > 2:
			s += 2
		if ML.is_num(c.v):
			s += int(c.v) / 9.0
	s += randf() * (0.5 if lvl == "dificil" else 1.0)
	return s

func bot_move() -> void:
	if S == null or S.phase != "play" or not cur().bot:
		return
	var p = cur()
	if R.challenge and S.chal != null and S.pending == 4 and int(S.chal.by) != S.turn and randf() < 0.3:
		challenge()
		return
	var ok: Array = p.hand.filter(func(c): return can_play(c))
	if ok.is_empty():
		if S.drew:
			advance(1)
		else:
			do_draw()
		return
	var nx = S.players[next_alive(S.turn)]
	var lead := 999
	for q in alive():
		if q != p:
			lead = mini(lead, q.hand.size())
	var best = null
	var bs := -INF
	for c in ok:
		var sc := _bot_score(c, p, nx, lead)
		if sc > bs:
			bs = sc
			best = c
	if p.hand.size() == 2:
		p.said = randf() > (0.4 if R.bots == "facil" else 0.02 if R.bots == "dificil" else 0.15)
	play(best.id)

# ---------- reanudar y vigilante ----------

func resume() -> void:
	if S == null:
		new_game(false)
		return
	render()
	if S.phase == "play" and cur().bot:
		sched(bot_move, 900)
	elif S.phase == "wait":
		sched(func(): advance(1), 800)
	elif S.phase == "roulette" and S.rr != null:
		if S.rr.mode == "color" or S.rr.done:
			sched(end_rr, 1500)
		elif S.players[S.rr.shooter].bot:
			sched(pull, 1100)
	elif S.phase == "peek" and S.peek != null:
		sched(_end_peek, 1500)

## Si un bot debía moverse y nada cambió en 6 s (un temporizador perdido), se retoma la partida.
func _watchdog() -> void:
	if S == null or S.phase == "over" or is_guest():
		return
	var r = S.rr
	var hs := []
	for p in S.players:
		hs.append(p.hand.size())
	var sig := str([S.gid, S.phase, S.turn, S.pile.size(), hs, [r.get("ch"), r.get("done"), r.get("shooter")] if r != null else "", S.peek != null])
	if sig != _wd_sig:
		_wd_sig = sig
		_wd_t = Time.get_ticks_msec()
		return
	if Time.get_ticks_msec() - _wd_t < 6000:
		return
	var auto: bool = (S.phase == "play" and cur().bot) or S.phase == "wait" or (S.phase == "roulette" and r != null and (r.mode == "color" or r.done or S.players[r.shooter].bot)) or (S.phase == "peek" and S.peek != null)
	if not auto:
		return
	_wd_t = Time.get_ticks_msec()
	push_warning("[ml] vigilante: retomando " + sig)
	resume()

# ---------- quién mira la pantalla ----------

func viewer() -> int:
	if S == null:
		return -1
	if Net.role == "host":
		for i in S.players.size():
			if S.players[i].peer == "host":
				return i
		return -1
	if Net.role == "guest":
		return Net.me
	var hs := []
	for i in S.players.size():
		if not S.players[i].bot:
			hs.append(i)
	if hs.size() == 1:
		return hs[0]
	if not cur().bot and S.phase != "cover":
		return S.turn
	return -1

# ---------- acciones (clic local o mensaje de un invitado) ----------

const GAME_ACTS := ["play", "draw", "pass", "last", "color", "swap", "pull", "rrok", "chal", "copy", "spyp", "peekok", "catch"]

## Punto de entrada de la interfaz: decide si la acción va al anfitrión o se aplica aquí.
func ui_act(d: Dictionary) -> void:
	if S == null:
		return
	var a: String = d.a
	if is_guest():
		Net.send_act(d)
		return
	var vi := viewer()
	if Net.role == "host":
		act(d, vi)
		return
	var who = null
	if (a == "play" and vi >= 0 and vi != S.turn) or a == "catch":
		who = vi
	act(d, who)

func act(d: Dictionary, who) -> void:
	if S == null:
		return
	var a: String = d.get("a", "")
	var human: bool = not cur().bot
	var turn_ok: bool = who == null or who == S.turn
	var id := int(d.get("id", 0))
	var j := int(d.get("j", 0))
	if a == "catch":
		if who != null and who >= 0:
			catch_last(who)
		return
	if a == "last" and S.catchable != null and (who == null or who == S.catchable.who) and (who != null or S.catchable.who == S.turn or S.catchable.who == viewer()):
		var k = S.catchable
		S.catchable = null
		S.players[k.who].said = false
		log_msg("%s gritó ¡Última! a tiempo." % b(S.players[k.who].name))
		Sfx.play("last")
		render()
		return
	if a == "play" and who != null and who != S.turn:
		jump_in(who, id)
		return
	if a in GAME_ACTS and a != "pull" and a != "rrok" and not turn_ok:
		return
	match a:
		"play":
			if S.phase == "play" and human:
				play(id)
		"reveal":
			if S.phase == "cover":
				S.phase = "play"
				arm()
				render()
		"draw":
			if S.phase == "play" and human:
				do_draw()
		"pass":
			if S.phase == "play" and human and S.drew:
				advance(1)
		"last":
			if human:
				cur().said = not cur().said
				if cur().said:
					Sfx.play("last")
				render()
		"chal":
			if S.phase == "play" and human:
				challenge()
		"color":
			var c: String = str(d.get("c", ""))
			if S.phase == "color" and c in ML.COL:
				S.color = c
				S.phase = "play"
				var w = S.wait
				S.wait = null
				log_msg("Color elegido: %s." % ML.CN[c])
				after(w)
		"swap":
			if S.phase == "swap" and j >= 0 and j < S.players.size() and j != S.turn and not S.players[j].out:
				S.phase = "play"
				swap(j)
		"pull":
			if S.phase == "roulette" and S.rr != null and (who == null or who == S.rr.shooter):
				pull()
		"rrok":
			if S.phase == "roulette":
				end_rr()
		"copy":
			if S.phase == "copy" and human:
				apply_copy(str(d.get("v", "")), str(d.get("c", "")))
		"spyp":
			if S.phase == "spy" and human and j >= 0 and j < S.players.size() and j != S.turn and not S.players[j].out:
				S.peek = {"by": S.turn, "target": j}
				S.phase = "peek"
				sched(_end_peek, 6000)
				log_msg("%s muestra a todos las cartas de %s." % [b(cur().name), b(S.players[j].name)])
				render()
		"peekok":
			if S.phase == "peek":
				S.peek = null
				S.phase = "play"
				advance(1)

## Cuando un jugador en línea se cae a mitad de una decisión, el bot la toma por él.
func bot_takeover() -> void:
	var p = cur()
	if not p.bot:
		return
	match S.phase:
		"color":
			S.color = bot_color(p)
			S.phase = "play"
			var c = S.wait
			S.wait = null
			log_msg("Color elegido: %s." % ML.CN[S.color])
			after(c)
		"swap":
			S.phase = "play"
			swap(S.players.find(_weakest_rival()))
		"spy", "peek":
			S.peek = null
			S.phase = "play"
			advance(1)
		"copy":
			var bc := bot_copy(p)
			apply_copy(bc.v, bc.c)
		_:
			resume()

func send_emote(i: int) -> void:
	if S == null or i < 0 or i >= ML.PHRASES.size():
		return
	if is_guest():
		Net.send({"t": "emote", "i": i})
	else:
		var vi := viewer()
		show_emote(vi if vi >= 0 else S.turn, i, true)

func show_emote(p: int, i: int, relay: bool) -> void:
	if S == null or p < 0 or p >= S.players.size() or i < 0 or i >= ML.PHRASES.size():
		return
	log_msg("%s: %s" % [b(S.players[p].name), ML.esc(ML.PHRASES[i])])
	emote.emit(p, i)
	if relay and Net.role == "host":
		Net.broadcast({"t": "emote", "p": p, "i": i})
	render()

func save_setup(r: Dictionary, seats) -> void:
	R = ML.normalize(r)
	Store.set_v("ml-rules3", R)
	if seats != null:
		var names := {}
		for i in seats.size():
			var s = seats[i]
			while names.has(s.name):
				s.name += " " + str(i + 1)
			names[s.name] = true
		SEATS = seats
		Store.set_v("ml-seats", SEATS)
