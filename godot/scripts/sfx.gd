extends Node
## Efectos de sonido y música sintetizados al vuelo (no hay archivos de audio).

const RATE := 22050
var on := true
var music := true
var _cache := {}
var _players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _music_ready := false
var _music_building := false

func _ready() -> void:
	on = Store.get_v("ml-snd", true) != false
	music = Store.get_v("ml-mus", true) != false
	for k in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -4.0
		add_child(p)
		_players.append(p)
	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = -9.0
	add_child(_music_player)

static func mf(m: float) -> float:
	return 440.0 * pow(2.0, (m - 69.0) / 12.0)

# ---------- síntesis ----------

func _osc(kind: String, ph: float) -> float:
	match kind:
		"square":
			return 1.0 if fmod(ph, 1.0) < 0.5 else -1.0
		"sawtooth":
			return fmod(ph, 1.0) * 2.0 - 1.0
		"triangle":
			var x := fmod(ph, 1.0)
			return 4.0 * x - 1.0 if x < 0.5 else 3.0 - 4.0 * x
	return sin(ph * TAU)

## Suma un tono al búfer. o: type, v (volumen), a (ataque), w (retraso), to (frecuencia final), lp (filtro).
func tone(buf: PackedFloat32Array, f: float, d: float, o := {}) -> void:
	var start := int((o.get("w", 0.0) + o.get("at", 0.0)) * RATE)
	var n := int(d * RATE)
	var v: float = o.get("v", 0.2)
	var a: float = maxf(o.get("a", 0.005), 0.001)
	var to: float = o.get("to", 0.0)
	var kind: String = o.get("type", "sine")
	var lp: float = o.get("lp", 0.0)
	var alpha := 1.0 - exp(-TAU * lp / RATE) if lp > 0 else 1.0
	var ph := 0.0
	var y := 0.0
	var dec := log(0.0001 / v) / maxf(d - a, 0.001)
	for i in n:
		var idx := start + i
		if idx >= buf.size():
			break
		var t := float(i) / RATE
		var freq := f * pow(to / f, t / d) if to > 0 else f
		ph += freq / RATE
		var g := v * t / a if t < a else v * exp(dec * (t - a))
		var s := _osc(kind, ph)
		y += alpha * (s - y)
		buf[idx] += y * g

## Suma ruido filtrado. o: f (frecuencia), ft (lowpass/highpass/bandpass), v, k (caída), w.
func noise(buf: PackedFloat32Array, d: float, o := {}) -> void:
	var start := int((o.get("w", 0.0) + o.get("at", 0.0)) * RATE)
	var n := maxi(1, int(d * RATE))
	var v: float = o.get("v", 0.25)
	var k: float = o.get("k", 2.0)
	var f: float = minf(o.get("f", 2500.0), RATE * 0.45)
	var ft: String = o.get("ft", "bandpass")
	var al := 1.0 - exp(-TAU * f / RATE)
	var lo := 0.0
	var lo2 := 0.0
	for i in n:
		var idx := start + i
		if idx >= buf.size():
			break
		var x := (randf() * 2.0 - 1.0) * pow(1.0 - float(i) / n, k)
		lo += al * (x - lo)
		var s := lo
		if ft == "highpass":
			s = x - lo
		elif ft == "bandpass":
			lo2 += al * 0.5 * ((x - lo) - lo2)
			s = (x - lo) * 0.5 + lo2 * 1.5
		buf[idx] += s * v * 1.6

func _new(sec: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(sec * RATE))
	return b

func _wav(buf: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		var s := clampf(tanh(buf[i] * 1.4), -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = buf.size()
	return w

func _build(name: String, n: int) -> AudioStreamWAV:
	var b: PackedFloat32Array
	match name:
		"card":
			b = _new(0.2)
			noise(b, 0.11, {"f": 3200, "v": 0.3})
			tone(b, 320, 0.08, {"type": "triangle", "v": 0.12, "to": 140})
		"draw":
			var m := mini(n, 8)
			b = _new(0.1 + m * 0.06)
			for k in m:
				noise(b, 0.07, {"f": 1800 + k * 120, "v": 0.18, "w": k * 0.06})
		"eat":
			var m := mini(n, 8)
			b = _new(0.7 + m * 0.06)
			for k in m:
				noise(b, 0.07, {"f": 1800 + k * 120, "v": 0.18, "w": k * 0.06})
			tone(b, 200, 0.5, {"type": "triangle", "v": 0.12, "to": 90, "w": 0.1})
		"shuffle":
			b = _new(0.85)
			for k in 16:
				noise(b, 0.05, {"f": 2400 + randf() * 1500, "v": 0.14, "w": k * 0.045})
		"turn":
			b = _new(0.5)
			tone(b, 784, 0.22, {"v": 0.16})
			tone(b, 1175, 0.35, {"v": 0.14, "w": 0.11})
		"penalty":
			var big := n >= 10
			b = _new(1.6 if n >= 99 else 0.8)
			tone(b, 220.0 if big else 330.0, 0.7 if big else 0.35, {"type": "sawtooth", "v": 0.12, "to": 45.0 if big else 110.0, "lp": 1600})
			if big:
				tone(b, 70, 0.6, {"v": 0.4, "to": 30})
				noise(b, 0.5, {"ft": "lowpass", "f": 500, "v": 0.35})
			if n >= 99:
				tone(b, 110, 1.3, {"type": "square", "v": 0.08, "to": 30, "lp": 900, "w": 0.25})
				noise(b, 1.1, {"ft": "lowpass", "f": 300, "v": 0.5, "w": 0.2, "k": 1.2})
		"rev":
			b = _new(0.32)
			tone(b, 300, 0.14, {"type": "square", "v": 0.07, "to": 700, "lp": 2200})
			tone(b, 700, 0.14, {"type": "square", "v": 0.07, "to": 300, "lp": 2200, "w": 0.14})
		"skip":
			b = _new(0.25)
			tone(b, 240, 0.09, {"type": "square", "v": 0.1, "lp": 1500})
			tone(b, 180, 0.12, {"type": "square", "v": 0.1, "lp": 1500, "w": 0.1})
		"wild":
			b = _new(0.7)
			var st := [0, 4, 7, 11, 14]
			for k in st.size():
				tone(b, mf(76 + st[k]), 0.4, {"type": "triangle", "v": 0.08, "w": k * 0.05})
		"shield":
			b = _new(0.7)
			tone(b, 523, 0.5, {"v": 0.14})
			tone(b, 784, 0.6, {"v": 0.1, "w": 0.04})
			noise(b, 0.3, {"f": 6000, "v": 0.08})
		"click":
			b = _new(0.08)
			noise(b, 0.03, {"ft": "highpass", "f": 3000, "v": 0.4})
			tone(b, 1200, 0.03, {"type": "square", "v": 0.06})
		"bang":
			b = _new(1.0)
			noise(b, 0.9, {"ft": "lowpass", "f": 900, "v": 0.9, "k": 1.4})
			tone(b, 90, 0.6, {"v": 0.5, "to": 28})
		"win":
			b = _new(2.2)
			var ms := [60, 64, 67, 72, 76, 79, 84]
			for k in ms.size():
				tone(b, mf(ms[k]), 0.5, {"type": "triangle", "v": 0.12, "w": k * 0.09})
			for m in [72, 76, 79]:
				tone(b, mf(m), 1.4, {"v": 0.08, "w": 0.7})
		"lose":
			b = _new(1.1)
			var ms := [67, 63, 60, 55]
			for k in ms.size():
				tone(b, mf(ms[k]), 0.45, {"type": "triangle", "v": 0.1, "w": k * 0.18})
		"last":
			b = _new(0.5)
			tone(b, 660, 0.16, {"type": "square", "v": 0.08, "lp": 2500})
			tone(b, 880, 0.3, {"type": "square", "v": 0.08, "lp": 2500, "w": 0.16})
		"tick":
			b = _new(0.07)
			tone(b, 1400, 0.05, {"type": "square", "v": 0.05})
		"emote":
			b = _new(0.3)
			tone(b, mf(76 + n * 2), 0.12, {"type": "triangle", "v": 0.07})
			tone(b, mf(83 + n * 2), 0.18, {"type": "triangle", "v": 0.05, "w": 0.08})
		_:
			b = _new(0.05)
	return _wav(b)

func play(name: String, n := 0) -> void:
	if not on:
		return
	var key := name
	if name in ["draw", "eat"]:
		n = mini(n, 8)
		key += str(n)
	elif name == "penalty":
		n = 99 if n >= 99 else 10 if n >= 10 else 2
		key += str(n)
	elif name == "emote":
		key += str(n)
	if not _cache.has(key):
		_cache[key] = _build(name, n)
	for p in _players:
		if not p.playing:
			p.stream = _cache[key]
			p.play()
			return
	_players[0].stream = _cache[key]
	_players[0].play()

func toggle_sound() -> void:
	on = not on
	Store.set_v("ml-snd", on)
	if on:
		play("card")

func toggle_music() -> void:
	music = not music
	Store.set_v("ml-mus", music)
	sync_music()

# ---------- música de ambiente: lounge suave en La menor ----------

func sync_music() -> void:
	if not music:
		_music_player.stop()
		return
	if _music_ready:
		if not _music_player.playing:
			_music_player.play()
		return
	if not _music_building:
		_build_music()

func _build_music() -> void:
	_music_building = true
	var prog := [[45, 57, 60, 64, 67, 71], [38, 53, 57, 60, 64], [43, 53, 59, 64, 69], [36, 55, 59, 62, 64]]
	var B := 60.0 / 92.0
	var bars := 8
	var buf := _new(B * 4 * bars + 0.05)
	var pent := [69, 72, 74, 76, 79, 81]
	for bar in bars:
		var ch: Array = prog[bar % 4]
		var t := bar * B * 4
		for m in ch.slice(1):
			tone(buf, mf(m), B * 4.1, {"at": t, "type": "triangle", "v": 0.035, "a": 0.5, "lp": 1300})
			tone(buf, mf(m) * 1.004, B * 4.1, {"at": t, "v": 0.025, "a": 0.6})
			await get_tree().process_frame
		tone(buf, mf(ch[0]), B * 1.6, {"at": t, "v": 0.16, "a": 0.02})
		tone(buf, mf(ch[0] + 7), B * 1.2, {"at": t + B * 2, "v": 0.12, "a": 0.02})
		for k in 8:
			noise(buf, 0.05, {"at": t + k * B * 0.5, "ft": "highpass", "f": 7000, "v": 0.03 if k % 2 else 0.05})
		for k in 4:
			if randf() < 0.35:
				tone(buf, mf(pent[randi() % 6]), B * 0.9, {"at": t + k * B + (B * 0.5 if randf() < 0.5 else 0.0), "v": 0.045, "a": 0.01})
		await get_tree().process_frame
	# las colas de la última barra regresan al principio para que el ciclo no se corte
	var n := int(B * 4 * bars * RATE)
	for i in range(n, buf.size()):
		buf[i - n] += buf[i]
	buf.resize(n)
	_music_player.stream = _wav(buf, true)
	_music_ready = true
	_music_building = false
	if music:
		_music_player.play()
