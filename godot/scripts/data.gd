class_name ML
## Datos fijos del juego: colores, cartas, modos y reglas.

const COL := ["r", "y", "g", "b"]
const CN := {"r": "Rojo", "y": "Amarillo", "g": "Verde", "b": "Azul"}
## Colores clásicos de las cartas.
const CARD_COLORS := {
	"r": Color("#e3262f"), "y": Color("#f6c400"), "g": Color("#2aa344"), "b": Color("#1466c4"),
	"": Color("#16131c"), "x": Color("#3a0d10"),
}
const LIGHTS := ["#ff4d6d", "#3fd0ff", "#b6ff3b", "#ffb23f", "#c77dff", "#3dffb5", "#ff7ae6", "#fff04d"]

const CARD_KEYS := [
	["w", "Comodín", "Multicolor: solo cambia el color"],
	["plus2", "+2", "Dos por color"],
	["plus4", "+4", "El siguiente roba 4"],
	["plus6", "+6", "El siguiente roba 6"],
	["plus10", "+10", "El siguiente roba 10"],
	["plus99", "+99", "La bomba: roba 99 (rarísima)"],
	["all", "Saltar a todos", "Vuelves a jugar tú"],
	["dis", "Descarte de color", "Tiras todas tus cartas de ese color"],
	["trade", "Trueque", "Cambias tu mano con quien elijas"],
	["gift", "Lluvia", "Todos los demás roban 2"],
	["shield", "Escudo", "Anula cualquier castigo"],
	["rr", "Ruleta rusa", "Revólver o ruleta de color"],
	["spy", "Espía", "Todos ven las cartas de un rival"],
	["copy", "Copia", "Se vuelve la carta que quieras, menos el +99"],
]
const KEY_VALUE := {"plus2": "+2", "plus4": "+4", "plus6": "+6", "plus10": "+10", "plus99": "+99"}

const PRESET_ORDER := ["Clásico", "Frenético", "Caos total", "Ruleta rusa"]
const PRESET_TXT := {
	"Clásico": "Lo de siempre: +2, +4 y comodines. A 500 puntos.",
	"Frenético": "Todas las cartas locas, raras de conseguir. Apilar, regla del 0 y del 7.",
	"Caos total": "Muchas especiales, mazo infinito, 10 s por turno.",
	"Ruleta rusa": "Ruletas por todos lados. Gana quien se vacíe; con 20 cartas quedas fuera.",
}

## [clave, nombre, descripción, tipo ("" = interruptor, "num", "seg"), opciones]
const TOGGLES := [
	["Castigos", [
		["stack", "Apilar castigos", "Responde un castigo con otro igual o mayor y pásalo"],
		["dodge", "Esquivar castigos", "Un Salto o Reversa del color pasa el castigo"],
		["challenge", "Desafiar el +4 multicolor", "Si quien lo tiró tenía el color, roba él 4; si no, tú robas 6"],
		["mercyMax", "Máximo de cartas por jugador", "Quien llegue a este número queda eliminado. 0 = sin límite", "num", [0, 150]],
	]],
	["Turnos", [
		["r0", "Regla del 0", "Todos pasan su mano en el sentido del juego"],
		["r7", "Regla del 7", "Cambias tu mano con quien elijas"],
		["drawUntil", "Robar hasta poder jugar", "Si no, robas solo una"],
		["forcePlay", "Juega lo que robes", "Si la carta robada se puede tirar, se tira sola"],
		["timerS", "Tiempo por turno", "Si se acaba, robas 1 y pierdes el turno", "seg", [[0, "Sin límite"], [15, "15 s"], [10, "10 s"], [5, "5 s"]]],
	]],
	["Mano", [
		["multi", "Tirar iguales", "Al tirar un número, tiras todas tus cartas con ese número"],
		["last", "Gritar ¡Última!", "Si no lo pulsas antes de quedarte con 1 carta, robas 2"],
		["catchLast", "Atrapar al que no gritó", "Si alguien no grita ¡Última!, los demás tienen 4 s para atraparlo y que robe 2"],
		["jumpIn", "Cortar", "Si tienes una carta idéntica (mismo color y número) a la de la pila, tírala aunque no sea tu turno"],
		["numEnd", "Terminar con número", "Si tu última carta es especial, robas 2 y sigues"],
		["cover", "Tapar cartas entre turnos", "Con varias personas en un dispositivo"],
	]],
	["Partida", [
		["start", "Cartas iniciales", "Entre 3 y 20", "num", [3, 20]],
		["points", "Duración", "Gana quien llegue a los puntos sumando las cartas de los demás", "seg", [[0, "1 ronda"], [200, "200 pts"], [500, "500 pts"]]],
		["infinite", "Mazo infinito", "Nunca se acaba: cada carta robada sale al azar"],
		["rrMode", "Ruleta rusa", "", "seg", [["gun", "Revólver"], ["color", "Color"]]],
		["rrN", "Castigo de la bala", "Cartas que roba quien recibe la bala", "num", [1, 30]],
		["bots", "Bots", "Qué tan bien juegan", "seg", [["facil", "Fácil"], ["normal", "Normal"], ["dificil", "Difícil"]]],
	]],
]

const DESC := {
	"skip": "El siguiente jugador pierde su turno.",
	"rev": "Cambia el sentido del juego. Con 2 jugadores, vuelves a tirar.",
	"w": "Cambia el color al que tú quieras.",
	"+2": "El siguiente roba 2 cartas, a menos que responda con otro castigo.",
	"+4": "El siguiente roba 4. Si es multicolor, eliges el color.",
	"+6": "El siguiente roba 6.", "+10": "El siguiente roba 10.", "+99": "La bomba: el siguiente roba 99 cartas.",
	"all": "Saltas a todos y vuelves a tirar tú.",
	"dis": "Tiras también todas tus cartas de ese color.",
	"trade": "Cambias tu mano completa con quien elijas.",
	"gift": "Todos los demás roban 2 cartas.",
	"shield": "Anula cualquier castigo que te llegue.",
	"rr": "Ruleta rusa: se juega el revólver o la ruleta de color.",
	"spy": "Eliges a un rival y sus cartas se muestran a todos los jugadores.",
	"copy": "Se vuelve la carta que quieras, en el color que quieras. Todas menos el +99.",
}
const NAMES := {"skip": "Salto", "rev": "Reversa", "w": "Comodín", "rr": "Ruleta rusa", "all": "Saltar a todos",
	"dis": "Descarte de color", "trade": "Trueque", "gift": "Lluvia", "shield": "Escudo", "spy": "Espía", "copy": "Copia"}

const COPY_OPTS := ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "skip", "rev", "+2", "+4", "+6", "+10", "all", "dis", "trade", "gift", "shield", "rr", "spy", "w"]
const WILDV := ["w", "+4", "+6", "+10", "trade", "gift", "shield", "rr"]
const PHRASES := ["¡Toma!", "Jajaja", "¡Nooo!", "Ups", "¡Rápido!", "Buena jugada", "GG"]
const BOT_NAMES := ["Coco", "Pepe", "Lulú", "Toño", "Mimi", "Chato", "Nena"]

static func all_cards() -> Dictionary:
	var d := {}
	for k in CARD_KEYS:
		d[k[0]] = true
	return d

static func base_rules() -> Dictionary:
	return {"mode": "normal", "bots": "normal", "jumpIn": true, "catchLast": true, "start": 7, "infinite": false,
		"rarity": "rara", "colorSp": true, "cards": all_cards(), "stack": true, "dodge": true, "multi": true,
		"r0": true, "r7": true, "drawUntil": true, "cover": true, "last": true, "timerS": 0, "mercyMax": 25,
		"rrMode": "gun", "rrN": 5, "challenge": true, "numEnd": false, "forcePlay": false, "points": 0}

static func preset(name: String) -> Dictionary:
	var r := base_rules()
	match name:
		"Clásico":
			r.merge({"jumpIn": false, "rarity": "normal", "colorSp": false, "cards": {"w": true, "plus2": true, "plus4": true},
				"stack": false, "dodge": false, "multi": false, "r0": false, "r7": false, "drawUntil": false, "mercyMax": 0, "points": 500}, true)
		"Caos total":
			r.merge({"start": 10, "infinite": true, "rarity": "mucha", "timerS": 10, "mercyMax": 30, "rrN": 8, "forcePlay": true}, true)
		"Ruleta rusa":
			r.merge({"mode": "rr", "cards": {"w": true, "rr": true, "shield": true, "spy": true}, "rarity": "mucha", "colorSp": true,
				"rrMode": "gun", "rrN": 4, "mercyMax": 20, "stack": false, "dodge": false, "challenge": false, "r0": false,
				"r7": false, "drawUntil": false, "points": 0}, true)
	return normalize(r)

static func _cl(v, a: int, b: int, d: int) -> int:
	if v == null or not (v is int or v is float or (v is String and v.is_valid_int())):
		return d
	return clampi(int(v), a, b)

static func normalize(src) -> Dictionary:
	var r := base_rules()
	if src is Dictionary:
		for k in src:
			r[k] = src[k]
	var cards := {}
	if r.get("cards") is Dictionary:
		for k in r.cards:
			cards[k] = bool(r.cards[k])
	r.cards = cards
	for k in ["jumpIn", "catchLast", "infinite", "colorSp", "stack", "dodge", "multi", "r0", "r7", "drawUntil", "cover", "last", "challenge", "numEnd", "forcePlay"]:
		r[k] = bool(r[k])
	r.start = _cl(r.start, 3, 20, 7)
	r.rrN = _cl(r.rrN, 1, 30, 5)
	r.mercyMax = _cl(r.mercyMax, 0, 150, 25)
	if r.mercyMax > 0 and r.mercyMax < r.start + 3:
		r.mercyMax = r.start + 3
	r.timerS = _cl(r.timerS, 0, 60, 0)
	r.points = _cl(r.points, 0, 1000, 0)
	if not r.bots in ["facil", "normal", "dificil"]:
		r.bots = "normal"
	if not r.rarity in ["rara", "normal", "mucha"]:
		r.rarity = "rara"
	if not r.rrMode in ["gun", "color"]:
		r.rrMode = "gun"
	if not r.mode in ["normal", "rr"]:
		r.mode = "normal"
	return r

## Una huella de las reglas para saber si coinciden con un modo.
static func canon(r: Dictionary) -> String:
	var x := normalize(r)
	var parts := []
	var keys := x.keys()
	keys.sort()
	for k in keys:
		if k == "cards":
			var cs := []
			for c in CARD_KEYS:
				cs.append(bool(x.cards.get(c[0], false)))
			parts.append(cs)
		else:
			parts.append([k, x[k]])
	return JSON.stringify(parts)

static func preset_of(r: Dictionary) -> String:
	var c := canon(r)
	for k in PRESET_ORDER:
		if canon(preset(k)) == c:
			return k
	return ""

# ---------- cartas ----------

static func dv(c) -> int:
	if c == null:
		return 0
	return {"+2": 2, "+4": 4, "+6": 6, "+10": 10, "+99": 99}.get(c.v, 0)

static func is_wild(c) -> bool:
	return c != null and (c.c == null or c.c == "")

static func is_num(v: String) -> bool:
	return v.length() == 1 and v >= "0" and v <= "9"

static func label(c) -> String:
	var s: String = NAMES.get(c.v, c.v)
	if not is_wild(c):
		s += " " + CN.get(c.c, "")
	return s

static func desc(c, R: Dictionary) -> String:
	if is_num(c.v):
		var s := "Número %s. Tíralo sobre %s o sobre otro %s." % [c.v, CN.get(c.c, "su color"), c.v]
		if c.v == "7" and R.get("r7", false):
			s += " Regla del 7: cambias tu mano con quien elijas."
		if c.v == "0" and R.get("r0", false):
			s += " Regla del 0: todos pasan su mano."
		return s
	var t: String = DESC.get(c.v, "")
	if c.get("copy", false):
		t += " (Es una Copia.)"
	if is_wild(c):
		t += " Multicolor: se tira sobre cualquier carta."
	else:
		t += " Solo sobre %s o sobre otra igual." % CN.get(c.c, "")
	return t

static func rarity(c) -> String:
	if c.v == "+99":
		return "leg"
	if is_wild(c) and c.v != "w":
		return "epic"
	if c.v in ["+4", "+6", "+10", "trade", "gift", "shield", "rr", "spy"]:
		return "rare"
	return ""

static func card_pts(c) -> int:
	if is_num(c.v):
		return int(c.v)
	if c.v == "+99":
		return 99
	return 50 if is_wild(c) else 20

static func power(c) -> bool:
	return is_wild(c) or dv(c) >= 2 or c.v in ["trade", "gift", "shield", "rr", "spy", "copy", "all", "dis"]

## Texto seguro para BBCode.
static func esc(s) -> String:
	return str(s).replace("[", "\u0001").replace("]", "[rb]").replace("\u0001", "[lb]")
