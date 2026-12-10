extends Node
## Capturas para revisar la interfaz: godot res://tests/shot.tscn -- <escena> <archivo.png>

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var scene: String = args[0] if args.size() > 0 else "menu"
	var out: String = args[1] if args.size() > 1 else "/tmp/shot.png"
	Store.data = {}
	Game.SEATS = [{"name": "Omar", "bot": false}, {"name": "Bot Coco", "bot": true}, {"name": "Bot Pepe", "bot": true}, {"name": "Bot Lulú", "bot": true}]
	Game.R = ML.preset("Frenético")
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(0.5)
	if scene != "menu":
		Net.onl.open = false
		Game.new_game(false)
	match scene:
		"table":
			await _wait(4.0)
		"setup":
			main.open_setup()
			await _wait(0.8)
		"help":
			main.help_open = true
			main.ov.refresh()
			await _wait(0.8)
		"color":
			Game.unsched()
			var S = Game.S
			S.turn = 0
			S.players[0].hand.append({"id": 9001, "c": "", "v": "w"})
			S.phase = "play"
			Game.render()
			await _wait(0.3)
			Game.play(9001)
			await _wait(1.2)
		"spy":
			Game.unsched()
			var S = Game.S
			S.peek = {"by": 1, "target": 2}
			S.phase = "peek"
			Game.render()
			await _wait(1.0)
		"gun":
			Game.unsched()
			Game.S.turn = 3
			Game.R.rrMode = "gun"
			Game.roulette()
			await _wait(1.0)
		"over":
			Game.unsched()
			Game.S.winner = 0
			Game.begin()
			await _wait(1.5)
		"many", "all", "scroll":
			Game.unsched()
			Game.S.turn = 0
			Game.R.mercyMax = 0
			Game.draw_for(0, 34)
			Game.S.phase = "play"
			Game.render()
			await _wait(1.5)
	print("SIG=", main.ov.sig.left(60), " visible=", main.ov.visible, " box=", main.ov.box.size, " content=", main.ov.content.size, " min=", main.ov.content.get_combined_minimum_size(), " mod=", main.ov.modulate.a)
	if scene == "all":
		main.all_open = true
		main.ov.refresh()
		await _wait(0.8)
	if scene == "scroll":
		main._set_scroll(400)
		await _wait(0.5)
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
