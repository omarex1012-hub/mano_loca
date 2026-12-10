extends Node
## Prueba: partidas solo de bots con cada modo, a toda velocidad.
var games := 0
var modes := ["Clásico", "Frenético", "Caos total", "Ruleta rusa"]
var started := 0

func _ready() -> void:
	Engine.time_scale = 40.0
	Game.SEATS = [{"name": "A", "bot": true}, {"name": "B", "bot": true}, {"name": "C", "bot": true}, {"name": "D", "bot": true}]
	Game.changed.connect(_on_changed)
	_next()

func _next() -> void:
	Game.R = ML.preset(modes[games % modes.size()])
	if games % 2 == 1:
		Game.R.rrMode = "color"
	Game.S = null
	started = Time.get_ticks_msec()
	Game.new_game(false)

func _on_changed() -> void:
	var S = Game.S
	if S.phase == "over":
		var total := 0
		for p in S.players:
			total += p.hand.size()
		print("partida %d (%s): gana %s, cartas en manos %d, jugadas en log %d" % [games, modes[games % modes.size()], S.players[S.winner].name, total, S.log.size()])
		games += 1
		if games >= 12:
			print("OK")
			get_tree().quit()
		else:
			_next.call_deferred()

func _process(_d: float) -> void:
	if Time.get_ticks_msec() - started > 60000:
		print("ATASCADA en fase ", Game.S.phase, " turno ", Game.S.turn)
		get_tree().quit(1)
