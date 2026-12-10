extends Node
## Juego en línea: WebRTC entre navegadores, con el servidor público de PeerJS solo para presentarse.
## El anfitrión corre el motor y manda a cada invitado su vista de la mesa (sin las cartas ajenas).

signal ui_changed

const PREFIX := "manoloca-godot-"
const SIGNAL_URL := "wss://0.peerjs.com:443/peerjs?key=peerjs&version=1.5.4"
const TURN_SECRET := "openrelayprojectsecret"
const TURN_HOST := "staticauth.openrelay.metered.ca"
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

var role := ""  # "", "host" o "guest"
var code := ""
var seats: Array = []
var me = -1
var playing := false
var my_name := ""
var cid := ""

## Estado de la ventana en línea.
var onl := {"open": true, "view": "menu", "err": "", "msg": "", "code": "", "copied": false, "started": false}

var _ws: WebSocketPeer = null
var _ws_open := false
var _my_id := ""
var _conns := {}  # id del otro -> {pc, ch, open, seen, rtt, cid, queue, remote_set, cid_conn}
var _host_conn := ""  # en el invitado: id del anfitrión
var _beat := 0
var _hb_t := 0.0
var _ws_hb := 0.0
var _joined := false
var _retrying := false
var _tries := 0
var _join_deadline := 0
var _save_t := -1.0
var _restore = null

func _ready() -> void:
	cid = str(Store.get_v("ml-cid", ""))
	if cid == "":
		cid = _rand_id(10)
		Store.set_v("ml-cid", cid)
	my_name = str(Store.get_v("ml-name", ""))
	Game.changed.connect(_on_game_changed)
	onl.code = _url_code()
	# volver a la sala tras recargar la página (menos de 30 minutos)
	var h = Store.get_v("ml-host", null)
	var g = Store.get_v("ml-room", null)
	if h is Dictionary and h.get("code", "") != "" and Game.now() - float(h.get("at", 0)) < 30 * 60000:
		_restore = h
		call_deferred("host", str(h.get("name", my_name)), h)
	elif g is Dictionary and g.get("code", "") != "" and Game.now() - float(g.get("at", 0)) < 30 * 60000:
		onl.view = "wait"
		onl.msg = "Volviendo a la sala %s…" % g.code
		call_deferred("join", str(g.name), str(g.code))

static func _rand_id(n: int) -> String:
	var a := "abcdefghijklmnopqrstuvwxyz0123456789"
	var s := ""
	for k in n:
		s += a[randi() % a.length()]
	return s

func available() -> bool:
	return ClassDB.class_exists("WebRTCPeerConnection") and ClassDB.can_instantiate("WebRTCPeerConnection")

func _url_code() -> String:
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("location.search", true)
		var m := RegEx.create_from_string("[?&]sala=([A-Za-z0-9]{5})").search(str(q))
		if m:
			return m.get_string(1).to_upper()
	return ""

func link() -> String:
	if not OS.has_feature("web") or code == "":
		return ""
	var base = JavaScriptBridge.eval("location.origin + location.pathname", true)
	return str(base) + "?sala=" + code

func _ice() -> Dictionary:
	var user := "%d:manoloca" % int(Time.get_unix_time_from_system() + 86400)
	var ctx := HMACContext.new()
	ctx.start(HashingContext.HASH_SHA1, TURN_SECRET.to_utf8_buffer())
	ctx.update(user.to_utf8_buffer())
	var cred := Marshalls.raw_to_base64(ctx.finish())
	return {"iceServers": [
		{"urls": ["stun:stun.l.google.com:19302"]},
		{"urls": ["stun:stun.cloudflare.com:3478"]},
		{"urls": ["turn:%s:80" % TURN_HOST, "turn:%s:80?transport=tcp" % TURN_HOST, "turn:%s:443" % TURN_HOST, "turns:%s:443?transport=tcp" % TURN_HOST], "username": user, "credential": cred},
	]}

# ---------- señalización (servidor de PeerJS) ----------

func _signal_open(id: String) -> bool:
	_signal_close()
	_my_id = id
	_ws = WebSocketPeer.new()
	_ws_open = false
	var err := _ws.connect_to_url(_signal_url() + "&id=" + id + "&token=" + _rand_id(12))
	return err == OK

## Para pruebas se puede usar otro servidor con ?senal=ws://... en la liga.
func _signal_url() -> String:
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('senal') || ''", true)
		if str(q).begins_with("ws"):
			return str(q) + ("&" if "?" in str(q) else "?") + "key=peerjs"
	return SIGNAL_URL

func _signal_close() -> void:
	if _ws:
		_ws.close()
	_ws = null
	_ws_open = false

func _ws_send(m: Dictionary) -> void:
	if _ws and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify(m))

func _poll_signal(delta: float) -> void:
	if _ws == null:
		return
	_ws.poll()
	var st := _ws.get_ready_state()
	if st == WebSocketPeer.STATE_CLOSED:
		var was := _ws_open
		_ws = null
		_ws_open = false
		if role == "host" and was:
			# el anfitrión necesita el servidor para recibir a gente nueva: se vuelve a presentar
			get_tree().create_timer(2.0).timeout.connect(func():
				if role == "host" and _ws == null:
					_signal_open(PREFIX + code))
		elif role == "guest" and not _joined:
			_fail_or_retry("No se pudo conectar con el servidor de salas. Revisa tu internet.")
		return
	if st != WebSocketPeer.STATE_OPEN:
		return
	_ws_hb += delta
	if _ws_hb > 5.0:
		_ws_hb = 0.0
		_ws_send({"type": "HEARTBEAT"})
	while _ws and _ws.get_available_packet_count() > 0:
		var m = JSON.parse_string(_ws.get_packet().get_string_from_utf8())
		if m is Dictionary:
			_on_signal(m)

func _on_signal(m: Dictionary) -> void:
	var t := str(m.get("type", ""))
	var src := str(m.get("src", ""))
	var pl = m.get("payload", {})
	match t:
		"OPEN":
			_ws_open = true
			if role == "host":
				onl.view = "lobby"
				onl.msg = ""
				if _restore != null and playing and Game.S != null:
					onl.open = false
					Game.resume()
				_restore = null
				lobby()
				_save()
				ui_changed.emit()
			elif role == "guest":
				_offer_to(PREFIX + code)
		"ID-TAKEN":
			if role == "host" and _restore != null and _tries < 6:
				_tries += 1
				get_tree().create_timer(2.5).timeout.connect(func(): if role == "host": _signal_open(PREFIX + code))
			else:
				fail("Ese código de sala ya está en uso. Intenta de nuevo.")
		"INVALID-KEY", "ERROR":
			if role == "guest" and _joined:
				_fail_or_retry("Se perdió la conexión con el servidor de salas.")
			elif role != "":
				fail("Se perdió la conexión con el servidor de salas. Intenta de nuevo.")
		"EXPIRE":
			if role == "guest" and not _joined:
				_fail_or_retry("No existe una sala con ese código, o el anfitrión ya cerró.")
		"OFFER":
			if role == "host" and pl is Dictionary:
				_accept_offer(src, pl)
		"ANSWER":
			if _conns.has(src) and pl is Dictionary and pl.get("sdp") is Dictionary:
				var c = _conns[src]
				c.pc.set_remote_description("answer", str(pl.sdp.get("sdp", "")))
				c.remote_set = true
				for q in c.queue:
					c.pc.add_ice_candidate(q[0], q[1], q[2])
				c.queue.clear()
		"CANDIDATE":
			if _conns.has(src) and pl is Dictionary and pl.get("candidate") is Dictionary:
				var cd: Dictionary = pl.candidate
				var args := [str(cd.get("sdpMid", "0")), int(cd.get("sdpMLineIndex", 0)), str(cd.get("candidate", ""))]
				var c = _conns[src]
				if c.remote_set:
					c.pc.add_ice_candidate(args[0], args[1], args[2])
				else:
					c.queue.append(args)
		"LEAVE":
			if role == "host" and _conns.has(src) and not _conns[src].open:
				_drop(src)

func _make_conn(other: String, conn_id: String) -> Dictionary:
	var pc := WebRTCPeerConnection.new()
	pc.initialize(_ice())
	var ch := pc.create_data_channel("ml", {"negotiated": true, "id": 1})
	if ch:
		ch.write_mode = WebRTCDataChannel.WRITE_MODE_TEXT
	var c := {"pc": pc, "ch": ch, "open": false, "seen": Game.now(), "rtt": null, "cid": "", "queue": [], "remote_set": false, "conn_id": conn_id, "hello": false}
	pc.session_description_created.connect(func(type: String, sdp: String):
		pc.set_local_description(type, sdp)
		_ws_send({"type": type.to_upper(), "dst": other, "payload": {"sdp": {"type": type, "sdp": sdp}, "type": "data", "connectionId": conn_id,
			"label": conn_id, "reliable": true, "serialization": "json", "metadata": {}}}))
	pc.ice_candidate_created.connect(func(media: String, index: int, name: String):
		_ws_send({"type": "CANDIDATE", "dst": other, "payload": {"candidate": {"candidate": name, "sdpMid": media, "sdpMLineIndex": index}, "type": "data", "connectionId": conn_id}}))
	_conns[other] = c
	return c

func _offer_to(host_id: String) -> void:
	_host_conn = host_id
	var c := _make_conn(host_id, "dc_" + _rand_id(10))
	if c.ch == null:
		fail("Este navegador no permite jugar en línea. Abre el juego desde su página web.")
		return
	c.pc.create_offer()

func _accept_offer(src: String, pl: Dictionary) -> void:
	if _conns.has(src):
		_drop(src)
	if not pl.get("sdp") is Dictionary:
		return
	var c := _make_conn(src, str(pl.get("connectionId", "dc_" + _rand_id(8))))
	c.pc.set_remote_description("offer", str(pl.sdp.get("sdp", "")))
	c.remote_set = true

func _drop(id: String) -> void:
	if not _conns.has(id):
		return
	var c = _conns[id]
	_conns.erase(id)
	if c.ch:
		c.ch.close()
	c.pc.close()

# ---------- ciclo ----------

func _process(delta: float) -> void:
	_poll_signal(delta)
	for id in _conns.keys():
		if not _conns.has(id):
			continue
		var c = _conns[id]
		c.pc.poll()
		if c.ch == null:
			continue
		var st: int = c.ch.get_ready_state()
		if st == WebRTCDataChannel.STATE_OPEN and not c.open:
			c.open = true
			c.seen = Game.now()
			if role == "guest":
				_send_to(id, {"t": "hello", "name": my_name, "cid": cid})
		while c.ch.get_available_packet_count() > 0:
			var m = JSON.parse_string(c.ch.get_packet().get_string_from_utf8())
			c.seen = Game.now()
			if m is Dictionary:
				if role == "host":
					_host_data(id, m)
				else:
					_guest_data(m)
			if not _conns.has(id):
				break
		if _conns.has(id) and c.open and (st == WebRTCDataChannel.STATE_CLOSED or c.pc.get_connection_state() in [WebRTCPeerConnection.STATE_CLOSED, WebRTCPeerConnection.STATE_FAILED]):
			_conn_lost(id)
	if role != "":
		_hb_t += delta
		if _hb_t >= 2.0:
			_hb_t = 0.0
			_heartbeat()
	if _save_t >= 0:
		_save_t -= delta
		if _save_t < 0:
			_do_save()
	if role == "guest" and not _joined and _join_deadline > 0 and Game.now() > _join_deadline:
		_join_deadline = 0
		_fail_or_retry("No se pudo conectar con la sala. Revisa el código o pide al anfitrión que la vuelva a abrir.")

func _heartbeat() -> void:
	if role == "host":
		for id in _conns.keys():
			var c = _conns[id]
			if Game.now() - c.seen > 9000 and (c.open or Game.now() - c.seen > 20000):
				_conn_lost(id)
			elif c.open:
				_send_to(id, {"t": "ping", "ts": Game.now()})
		_beat += 1
		if _beat % 3 == 0:
			lobby()
	elif role == "guest":
		if _joined:
			var c = _conns.get(_host_conn)
			if c == null or Game.now() - c.seen > 10000:
				_retry("Se perdió la conexión con el anfitrión.")
				return
			send({"t": "ping"})

func _conn_lost(id: String) -> void:
	_drop(id)
	if role == "host":
		_leave(id)
	elif role == "guest" and id == _host_conn:
		_retry("Se cerró la sala o se cayó la conexión con el anfitrión.")

func _send_to(id: String, m: Dictionary) -> void:
	var c = _conns.get(id)
	if c and c.open and c.ch and c.ch.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
		c.ch.put_packet(JSON.stringify(m).to_utf8_buffer())

func send(m: Dictionary) -> void:
	if role == "guest":
		_send_to(_host_conn, m)

func send_act(d: Dictionary) -> void:
	send({"t": "act", "d": d})

func broadcast(m: Dictionary) -> void:
	for id in _conns:
		_send_to(id, m)

# ---------- anfitrión ----------

func host(name: String, restore = null) -> void:
	if not available():
		fail("Esta versión del juego no tiene conexión en línea. Ábrelo desde su página web.")
		return
	leave_room(false)
	role = "host"
	_restore = restore
	_tries = 0
	code = str(restore.code) if restore != null else _new_code()
	my_name = name
	playing = false
	seats = [{"name": name, "bot": false, "peer": "host", "cid": cid}]
	onl.open = true
	onl.view = "wait"
	onl.msg = ("Recuperando tu sala %s…" % code) if restore != null else ""
	if restore != null:
		seats = []
		for s in restore.get("seats", []):
			var x: Dictionary = s.duplicate()
			if x.get("peer") != "host" and not x.bot:
				x.bot = true
				x.lost = true
			seats.append(x)
		playing = bool(restore.get("playing", false))
		if restore.get("S") is Dictionary:
			var st: Dictionary = restore.S
			clean_state(st, true)
			for p in st.players:
				if p.peer != null and p.peer != "host":
					p.bot = true
					p.lost = true
			Game.S = st
			Game.R = ML.normalize(restore.get("R", {}))
			var mx := 0
			for c in _all_cards(st):
				mx = maxi(mx, int(c.id))
			Game.uid = maxi(Game.uid, mx)
	Game.unsched()
	ui_changed.emit()
	if not _signal_open(PREFIX + code):
		fail("No se pudo conectar con el servidor de salas.")

func _all_cards(st: Dictionary) -> Array:
	var a: Array = st.deck.filter(func(c): return c is Dictionary) + st.pile
	for p in st.players:
		a += p.hand
	return a

func _new_code() -> String:
	var s := ""
	for k in 5:
		s += CODE_CHARS[randi() % CODE_CHARS.length()]
	return s

func unique_name(name: String, id := "") -> String:
	var n := name.strip_edges().left(16)
	if n == "":
		n = "Amigo"
	var base := n
	var k := 2
	while _taken(n, id):
		n = base.left(13) + " " + str(k)
		k += 1
	return n

func _taken(x: String, id: String) -> bool:
	for s in seats:
		if s.name == x and s.get("peer") != id:
			return true
	if Game.S != null and playing:
		for p in Game.S.players:
			if p.name == x and p.peer != id and not p.get("lost", false):
				return true
	return false

func _host_data(id: String, m: Dictionary) -> void:
	var c = _conns.get(id)
	match str(m.get("t", "")):
		"hello":
			if not c.hello:
				c.hello = true
				_join(id, str(m.get("name", "")).strip_edges().left(16), str(m.get("cid", "")).left(20))
		"ping":
			_send_to(id, {"t": "pong", "ts": 0})
		"pong":
			if float(m.get("ts", 0)) > 0:
				c.rtt = maxi(0, Game.now() - int(m.ts))
		"emote":
			if Game.S != null:
				var who := _player_of(id)
				if who >= 0:
					Game.show_emote(who, int(m.get("i", -1)), true)
		"name":
			_rename(id, str(m.get("name", "")).strip_edges().left(16))
		"act":
			if Game.S != null and m.get("d") is Dictionary:
				var d: Dictionary = m.d
				if not str(d.get("a", "")) in Game.GAME_ACTS:
					return
				var who := -1
				for i in Game.S.players.size():
					var p = Game.S.players[i]
					if p.peer == id and not p.bot:
						who = i
				if who < 0:
					return
				Game.act({"a": str(d.a), "id": int(d.get("id", 0)), "c": str(d.get("c", "")), "j": int(d.get("j", 0)), "v": str(d.get("v", "")).left(6)}, who)

func _player_of(id: String) -> int:
	if Game.S == null:
		return -1
	for i in Game.S.players.size():
		if Game.S.players[i].peer == id:
			return i
	return -1

func _join(id: String, want: String, ccid: String) -> void:
	var c = _conns[id]
	c.cid = ccid
	# ¿vuelve alguien que se había caído? (mismo dispositivo o mismo nombre)
	var seat = null
	for x in seats:
		if x.get("peer") != "host" and ((ccid != "" and x.get("cid", "") == ccid) or (x.name == want and x.get("peer") != null and not _conns.has(x.peer))):
			seat = x
			break
	var old = seat.get("peer") if seat != null else null
	var back = null
	if playing and Game.S != null:
		for p in Game.S.players:
			if p.peer != "host" and ((old != null and p.peer == old) or (ccid != "" and p.get("cid", "") == ccid) or (p.get("lost", false) and p.name == want)):
				back = p
				break
	if seat != null or back != null:
		if old != null and old != id and _conns.has(old):
			_drop(old)
		if seat != null:
			seat.peer = id
			seat.bot = false
			seat.lost = false
			if ccid != "":
				seat.cid = ccid
		if back != null:
			var was: bool = back.bot
			back.peer = id
			back.bot = false
			back.lost = false
			if ccid != "":
				back.cid = ccid
			if was:
				Game.log_msg("%s volvió a la partida." % Game.b(back.name))
				Game.unsched()
				Game.resume()
	elif seats.size() < 8:
		seats.append({"name": unique_name(want, id), "bot": false, "peer": id, "cid": ccid})
	else:
		_send_to(id, {"t": "full"})
		get_tree().create_timer(0.3).timeout.connect(func(): _drop(id))
		return
	lobby()
	if playing and Game.S != null:
		Game.render()
	_save()

func _leave(id: String) -> void:
	var i := -1
	for k in seats.size():
		if seats[k].get("peer") == id:
			i = k
	if playing and Game.S != null:
		var pi := _player_of(id)
		if pi >= 0:
			var p = Game.S.players[pi]
			if not p.out and not p.bot:
				p.bot = true
				p.lost = true
				Game.log_msg("%s se desconectó. Lo juega un bot hasta que vuelva." % Game.b(p.name))
				Game.bot_takeover()
		if i >= 0:
			seats[i].bot = true
			seats[i].lost = true
	elif i >= 0:
		seats.remove_at(i)
	lobby()
	if Game.S != null:
		Game.render()

func _rename(id: String, v: String) -> void:
	if v == "":
		return
	var seat = null
	for x in seats:
		if x.get("peer") == id:
			seat = x
	if seat == null:
		return
	var n := unique_name(v, id)
	if Game.S != null and playing:
		var pi := _player_of(id)
		if pi >= 0:
			Game.log_msg("%s ahora se llama %s." % [Game.b(Game.S.players[pi].name), Game.b(n)])
			Game.S.players[pi].name = n
	seat.name = n
	lobby()
	if Game.S != null and playing:
		Game.render()

func rename_me(v: String) -> void:
	v = v.strip_edges().left(16)
	if v == "":
		return
	my_name = v
	Store.set_v("ml-name", v)
	if role == "guest":
		send({"t": "name", "name": v})
	elif role == "host":
		_rename("host", v)

func lobby() -> void:
	if role != "host":
		return
	var list := []
	for s in seats:
		var c = _conns.get(s.get("peer", ""))
		list.append({"name": s.name, "bot": bool(s.bot), "host": s.get("peer") == "host", "lost": bool(s.get("lost", false)), "rtt": c.rtt if c else null})
	broadcast({"t": "lobby", "seats": list, "code": code, "playing": playing})
	ui_changed.emit()

func add_bot() -> void:
	if role != "host" or seats.size() >= 8:
		return
	seats.append({"name": unique_name("Bot " + ML.BOT_NAMES[seats.size() % ML.BOT_NAMES.size()]), "bot": true, "peer": null})
	lobby()
	_save()

func remove_seat(i: int) -> void:
	if role != "host" or i < 0 or i >= seats.size():
		return
	var s = seats[i]
	if s.get("peer") == "host":
		return
	seats.remove_at(i)
	if s.get("peer") != null and _conns.has(s.peer):
		_drop(s.peer)
	lobby()

func start_match() -> void:
	if role != "host" or seats.size() < 2:
		return
	seats = seats.filter(func(s): return (s.bot and not s.get("lost", false)) or s.get("peer") == "host" or _conns.has(s.get("peer", "")))
	playing = true
	onl.open = false
	Game.new_game(false)
	lobby()

## Lo que ve cada invitado: su mano y solo el número de cartas de los demás.
func view_for(id: String) -> Dictionary:
	var S: Dictionary = Game.S
	var me_i := _player_of(id)
	var s := S.duplicate()
	s.tpl = null
	s.bag = null
	var deck := []
	deck.resize(S.deck.size())
	deck.fill(0)
	s.deck = deck
	var ps := []
	for i in S.players.size():
		var p: Dictionary = S.players[i].duplicate()
		p.peer = null
		p.cid = ""
		if i != me_i:
			var h := []
			h.resize(p.hand.size())
			h.fill(0)
			p.hand = h
		ps.append(p)
	s.players = ps
	s.peek = {"by": S.peek.by, "target": S.peek.target, "cards": S.players[S.peek.target].hand} if S.peek != null else null
	if S.rr != null:
		s.rr = S.rr.duplicate()
		if s.rr.mode == "gun" and not s.rr.done:
			s.rr.bullet = -1
	s.chal = {"by": S.chal.by, "could": false} if S.chal != null else null
	return {"t": "state", "S": s, "R": Game.R, "me": me_i, "at": Game.now()}

func _on_game_changed() -> void:
	if role != "host" or not playing or Game.S == null:
		return
	_save()
	for id in _conns:
		if _conns[id].open and _conns[id].hello:
			_send_to(id, view_for(id))

func _save() -> void:
	if role == "host":
		_save_t = 0.4

func _do_save() -> void:
	if role != "host":
		return
	var sv := []
	for x in seats:
		sv.append(x.duplicate())
	Store.set_v("ml-host", {"code": code, "name": my_name, "seats": sv, "playing": playing, "S": Game.S if playing else null, "R": Game.R, "at": Game.now()})

# ---------- invitado ----------

func join(name: String, c: String, tries := 0) -> void:
	c = c.to_upper()
	var clean := ""
	for ch in c:
		if ch in CODE_CHARS or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			clean += ch
	c = clean.left(5)
	if c.length() != 5:
		onl.err = "El código tiene 5 letras o números."
		ui_changed.emit()
		return
	if not available():
		fail("Esta versión del juego no tiene conexión en línea. Ábrelo desde su página web.")
		return
	var keep := Game.S != null and _retrying
	leave_room(false)
	role = "guest"
	code = c
	my_name = name
	me = -1
	playing = false
	_joined = false
	_retrying = false
	_tries = tries
	if not keep:
		_got_state = false
	if tries == 0:
		onl.open = true
		onl.view = "wait"
		onl.msg = ""
	Store.set_v("ml-room", {"code": c, "name": name, "at": Game.now()})
	_join_deadline = Game.now() + 15000
	ui_changed.emit()
	if not _signal_open(_rand_id(16)):
		fail("No se pudo conectar con el servidor de salas.")

var _got_state := false

func _fail_or_retry(why: String) -> void:
	if _tries > 0 or _joined:
		_retry(why)
	else:
		fail(why)

func _retry(why: String) -> void:
	var name := my_name
	var c := code
	var t := _tries
	if t >= 8:
		fail(why)
		return
	_signal_close()
	for id in _conns.keys():
		_drop(id)
	_joined = false
	_retrying = true
	_join_deadline = 0
	onl.open = Game.S == null or not _got_state
	onl.view = "wait"
	onl.msg = "Se cortó la conexión. Reconectando… (intento %d de 8)" % (t + 1)
	ui_changed.emit()
	get_tree().create_timer(minf(6.0, 1.2 + t * 0.7)).timeout.connect(func():
		if _retrying and code == c:
			join(name, c, t + 1))

func _guest_data(m: Dictionary) -> void:
	match str(m.get("t", "")):
		"full":
			fail("La sala está llena (8 jugadores).")
		"ping":
			send({"t": "pong", "ts": m.get("ts", 0)})
		"emote":
			Game.show_emote(int(m.get("p", -1)), int(m.get("i", -1)), false)
		"lobby":
			if not _joined:
				_joined = true
				_tries = 0
				_join_deadline = 0
				onl.view = "lobby"
				onl.msg = ""
				if Game.S != null and _got_state:
					onl.open = false
			seats = []
			if m.get("seats") is Array:
				for x in m.seats:
					if x is Dictionary:
						seats.append({"name": str(x.get("name", "")), "bot": bool(x.get("bot", false)), "host": bool(x.get("host", false)), "lost": bool(x.get("lost", false)), "rtt": null if x.get("rtt") == null else int(x.rtt)})
			playing = bool(m.get("playing", false))
			ui_changed.emit()
		"state":
			if not (m.get("S") is Dictionary) or not (m.S.get("players") is Array):
				return
			var first := not _got_state
			var st: Dictionary = m.S
			clean_state(st, false)
			Game.S = st
			Game.R = ML.normalize(m.get("R", {}))
			me = int(m.get("me", -1))
			if me >= st.players.size():
				me = -1
			playing = true
			_got_state = true
			if not _joined:
				_joined = true
				_join_deadline = 0
			var off := Game.now() - int(m.get("at", Game.now()))
			if st.deadline:
				st.deadline += off
			if st.catchable != null:
				st.catchable.until += off
			if first:
				onl.open = false
				ui_changed.emit()
			Game.render()

const CARD_V := ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "skip", "rev", "+2", "+4", "+6", "+10", "+99", "w", "rr", "all", "dis", "trade", "gift", "shield", "spy", "copy"]
const PHASES := ["play", "cover", "color", "swap", "roulette", "wait", "over", "spy", "peek", "copy"]

static func _card(c):
	if not c is Dictionary:
		return 0
	return {"id": int(c.get("id", 0)), "c": str(c.c) if c.get("c") in ML.COL else "", "v": str(c.v) if str(c.get("v", "")) in CARD_V else "w", "copy": bool(c.get("copy", false))}

static func _cards(a) -> Array:
	var out := []
	if a is Array:
		for c in a:
			out.append(_card(c))
	return out

## Pone los números en su tipo (JSON los trae como decimales) y descarta lo que no cuadre.
static func clean_state(s: Dictionary, full: bool) -> void:
	for p in s.players:
		p.name = str(p.get("name", ""))
		p.hand = _cards(p.get("hand", []))
		p.wins = int(p.get("wins", 0))
		p.pts = int(p.get("pts", 0))
		p.bot = bool(p.get("bot", false))
		p.out = bool(p.get("out", false))
		p.said = bool(p.get("said", false))
		p.lost = bool(p.get("lost", false))
		if not p.has("peer"):
			p.peer = null
	s.pile = _cards(s.get("pile", []))
	s.deck = _cards(s.get("deck", [])) if full else (s.deck if s.get("deck") is Array else [])
	if full and s.get("tpl") is Array:
		s.tpl = _cards(s.tpl)
	else:
		s.tpl = null
	s.bag = s.get("bag") if full and s.get("bag") is Array else null
	s.color = str(s.color) if s.get("color") in ML.COL else "r"
	s.log = (s.get("log", []) as Array).map(func(x): return str(x)) if s.get("log") is Array else []
	s.pending = int(s.get("pending", 0))
	s.pendMin = int(s.get("pendMin", 0))
	s.turn = clampi(int(s.get("turn", 0)), 0, s.players.size() - 1)
	s.dir = -1 if float(s.get("dir", 1)) < 0 else 1
	s.wait = _card(s.wait) if s.get("wait") is Dictionary else null
	s.gid = int(s.get("gid", 0))
	s.gain = int(s.get("gain", 0))
	s.matchOver = bool(s.get("matchOver", false))
	s.drew = bool(s.get("drew", false))
	s.deadline = int(s.get("deadline", 0))
	s.lastBy = int(s.get("lastBy", -1))
	s.winner = int(s.winner) if s.get("winner") != null else null
	s.chal = {"by": int(s.chal.get("by", 0)), "could": bool(s.chal.get("could", false))} if s.get("chal") is Dictionary else null
	s.catchable = {"who": int(s.catchable.get("who", 0)), "until": int(s.catchable.get("until", 0))} if s.get("catchable") is Dictionary else null
	if s.get("peek") is Dictionary:
		s.peek = {"by": int(s.peek.get("by", 0)), "target": int(s.peek.get("target", 0)), "cards": _cards(s.peek.cards) if s.peek.get("cards") is Array else null}
	else:
		s.peek = null
	if not str(s.get("phase", "")) in PHASES:
		s.phase = "wait"
	if s.get("rr") is Dictionary:
		var r: Dictionary = s.rr
		var o := {"mode": "gun" if r.get("mode") == "gun" else "color", "msg": str(r.get("msg", "")), "ch": int(r.get("ch", 0)), "bullet": int(r.get("bullet", 0)),
			"done": bool(r.get("done", false)), "spin": bool(r.get("spin", false)), "shooter": int(r.get("shooter", 0)), "victim": int(r.get("victim", 0)), "cards": _cards(r.get("cards", []))}
		s.rr = o
	else:
		s.rr = null

# ---------- salir ----------

func fail(msg: String) -> void:
	if role == "guest":
		Store.set_v("ml-room", null)
	_close_all()
	role = ""
	onl.open = true
	onl.view = "menu"
	onl.err = msg
	ui_changed.emit()
	if Game.S != null:
		Game.render()

func _close_all() -> void:
	_signal_close()
	for id in _conns.keys():
		_drop(id)
	_joined = false
	_retrying = false
	_join_deadline = 0

## Salir de la sala. Con start_local se sigue jugando aquí con bots en vez de los que se fueron.
func leave_room(start_local := true) -> void:
	var was := role
	_close_all()
	role = ""
	code = ""
	seats = []
	me = -1
	playing = false
	if not start_local:
		return
	Store.set_v("ml-room", null)
	Store.set_v("ml-host", null)
	onl.open = true
	onl.view = "menu"
	onl.started = true
	onl.err = ""
	if was == "guest" or Game.S == null:
		Game.S = null
		Game.new_game(false)
	else:
		for p in Game.S.players:
			if p.peer != null and p.peer != "host":
				p.bot = true
		Game.resume()
	ui_changed.emit()
