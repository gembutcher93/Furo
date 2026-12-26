extends SceneTree
## 0.13.4: quanto manca alle mani per toccare il bordo mentre si scavalca o ci si arrampica (m), dopo l'IK.
## Godot --headless --path . --fixed-fps 60 --script res://tools/prova_mani.gd [-- piega1 piega2]
var _d := -1.0
func _initialize() -> void: _vai.call_deferred()
func _vai() -> void:
	var P3 = load("res://scripts/Personaggio3D.gd"); P3.prepara_tutto()
	var p = P3.new(); root.add_child(p); p.scala = 1.8; p.scale = Vector3.ONE * 1.8; p.imposta(P3.casuale(7))
	var sk: Skeleton3D = p.radice.find_child("Skeleton3D", true, false)
	for pg in [P3.PIEGA] if OS.get_cmdline_user_args().is_empty() else [.3, .8, 1.0, 1.2, 1.4]:
		if pg is float: P3.PIEGA = [0.0, pg, pg]
		for h: float in [.5, .8, 1.0, 1.2, 1.6, 2.0]:
			p.position = Vector3.ZERO
			for i in 20: p.salta(null); p.muovi(0, 1 / 60.0); await process_frame
			var k := 1 if h <= 1.2 else 2; var dur: float = [0, .6, 1.3][k]; var L := 2.5; var b := 1.4; var r := ""
			var S := {k = k, dur = dur, u = 0.0, h = h}
			for i in int(dur * 60):
				var u := i / 60.0 / dur; S.u = u; var fb := (b - .4) / L
				var f := u if k == 1 else lerpf(0, fb, smoothstep(0.0, .18, u)) + (1 - fb) * smoothstep(.45, .95, u)
				var z := h * smoothstep(.22, .5, u) * (1 - smoothstep(.66, 1.0, u)) + .12 * sin(PI * u) if k == 1 else h * smoothstep(.18, .62, u) * (1 - smoothstep(.76, 1.0, u))
				p.position = Vector3(0, z, f * L); p.salta(S, Vector3(0, h + .06, b + .15), Vector3(-1, 0, 0))
				if p._ik and not p._ik.modification_processed.is_connected(_misura): p._ik.modification_processed.connect(_misura.bind(p, sk))
				await process_frame
				if p._ik.influence > .97 and i % (3 if k == 1 else 6) == 0: r += " %.2f" % _d
			print("piega %s, alto %.1f:%s" % [pg, h, r])
	quit()
func _misura(p, sk: Skeleton3D) -> void:
	_d = 0.0
	for i in 2: _d = maxf(_d, (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(["hand_l", "hand_r"][i])).origin).distance_to(p._mani[i].global_position))
