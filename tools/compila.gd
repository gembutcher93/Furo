## tutti gli script compilano? (anche quelli che usano G, che controlla.sh non vede): Godot --headless --path . --script res://tools/compila.gd
extends SceneTree
func _init() -> void:
	await process_frame
	var male := 0
	for d in ["res://scripts/", "res://scripts/g/"]:
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".gd"): continue
			var s: Resource = load(d + f)
			if s == null or not (s as GDScript).can_instantiate(): male += 1; print("ROTTO ", d + f)
	print("COMPILA ", "ok" if male == 0 else "%d rotti" % male); OS.kill(OS.get_process_id())
