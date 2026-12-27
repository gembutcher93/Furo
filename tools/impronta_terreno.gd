extends SceneTree
## impronta di quote, tagli e muri con un file di correzioni (0.13.6): Godot --headless --path . --script res://tools/impronta_terreno.gd -- file.json
func _init() -> void:
	var g = load("res://scripts/g/gz_fine.gd").new(); g.CORR = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])).correzioni; g.carica_quote()
	print("IMPRONTA ", g.impronta_terreno(), " (%d modifiche al terreno)" % g.RITO.size()); g.free(); quit()
