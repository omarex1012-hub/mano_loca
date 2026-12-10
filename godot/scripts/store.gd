extends Node
## Guardado local (en la web queda en el almacenamiento del navegador).

const PATH := "user://mano_loca.json"
var data := {}

func _ready() -> void:
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var v = JSON.parse_string(f.get_as_text())
			if v is Dictionary:
				data = v

func get_v(k: String, def = null):
	return data.get(k, def)

func set_v(k: String, v) -> void:
	data[k] = v
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
