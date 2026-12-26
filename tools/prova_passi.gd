extends SceneTree
## 0.13.4: quanto scivola il piede appoggiato (cm per passo) a varie velocità, e se fermo/salto muovono davvero le ossa.
## Godot --headless --path . --script res://tools/prova_passi.gd
func _initialize() -> void: _vai.call_deferred()
func _vai() -> void:
	var P3 = load("res://scripts/Personaggio3D.gd"); P3.prepara_tutto()
	var p = P3.new(); root.add_child(p); p.scala = 1.8; p.scale = Vector3.ONE * 1.8; p.imposta(P3.casuale(7))
	var sk: Skeleton3D = p.radice.find_child("Skeleton3D", true, false); var lib = P3.libreria()
	print("animazioni ", lib.get_animation_list().size(), " ", lib.get_animation_list())
	for v: float in [0.0, 1.0, 1.8, 2.34, 3.5, 5.0, 7.0, 9.0, 9.5]:
		p.position = Vector3.ZERO
		for i in 60: p.muovi(v, 1 / 60.0); p.position.z += v / 60; await process_frame
		var F: Array = [[], []]; var minimo := INF
		for i in 240:
			p.muovi(v, 1 / 60.0); p.position.z += v / 60; await process_frame
			for k in 2: var q: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(["ball_l", "ball_r"][k])).origin; F[k].append(q); minimo = minf(minimo, q.y)
		# appoggiato = entro 3 cm dal punto più basso; per ogni appoggio quanto si sposta il piede in tutto
		var netti: Array = []; var somma := 0.0; var strada := 0.0
		for k in 2:
			var da := -1
			for i in 240:
				if F[k][i].y < minimo + .03:
					if da < 0: da = i
				elif da >= 0: netti.append(absf(F[k][i - 1].z - F[k][da].z)); somma += F[k][i - 1].z - F[k][da].z; strada += (i - 1 - da) * v / 60; da = -1
		if v == 0: print("fermo: polso a %.2f m (in posa a T sarebbe 1,42)" % sk.get_bone_global_pose(sk.find_bone("hand_l")).origin.y); continue
		netti.sort(); print("v %.2f m/s: %d appoggi, il piede scivola di %.1f cm (mediana), %.1f al massimo; passo da allungare ×%.3f" % [v, netti.size(), netti[netti.size() / 2] * 100, netti[-1] * 100, 1.0 / (1 - somma / strada) if strada > 0 else 0.0])
	quit()
