extends SceneTree
## Vetrina dei personaggi 3D (G0.10): foto di prova senza il gioco.
##   C:\Godot\Godot.exe --path . --resolution 1600x900 --script res://scripts/Vetrina3D.gd -- --vetrina=fronte --foto=C:/.../x.png [--senza-contorno]
## --vetrina=fronte (GemButcher da vicino, davanti e di tre quarti) | pezzi (tutti i pezzi, uno per manichino) |
##   passanti (10 passanti a caso) | anim (fotogrammi di cammina, corre e pugno in --foto=cartella)
const P3D := preload("res://scripts/Personaggio3D.gd")
var args := {}
var cam: Camera3D
var mondo: Node3D
var gente: Array = []
var fot := 0

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1); args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	mondo = Node3D.new(); root.add_child(mondo)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("#d8d2c4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("#fff4e4"); env.ambient_light_energy = .55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = env; mondo.add_child(we)
	var sole := DirectionalLight3D.new(); sole.rotation_degrees = Vector3(-50, -35, 0); sole.shadow_enabled = true; sole.light_energy = 1.2; mondo.add_child(sole)
	var pav := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(40, 40); pav.mesh = pm
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color("#bdb5a4"); pav.material_override = sm; mondo.add_child(pav)
	cam = Camera3D.new(); mondo.add_child(cam); cam.current = true
	P3D.UNISCI = not args.has("senza-unire")
	var v: String = args.get("vetrina", "fronte"); var cont := not args.has("senza-contorno")
	match v:
		"fronte":
			for i in 2:
				var p := _pers(P3D.gembutcher(), Vector3(-.55 + i * 1.1, 0, 0), 0.0 if i == 0 else .7, cont)
			cam.look_at_from_position(Vector3(0, 1.25, 3.4), Vector3(0, 1.0, 0)); cam.fov = 40
		"pezzi":
			var D: Dictionary = P3D.dati()
			var pezzi := ["capelli_rasati", "capelli_riga", "capelli_indietro", "capelli_stempiati", "capelli_cresta", "capelli_codino", "capelli_treccine",
				"capelli_lunghi", "capelli_caschetto", "capelli_chignon", "capelli_coda", "capelli_corti", "barba_corta", "baffi", "basettoni", "pizzetto",
				"coppola", "cappello_visiera", "cappello_lana", "occhiali_vista", "occhiali_sole", "occhiali_goccia", "dilatatori",
				"maglietta", "maglia_calcio", "felpa", "camicia", "camicia_corta", "giacca", "canotta", "camice", "divisa", "grembiule",
				"pantaloni", "jeans", "cargo", "tuta", "gonna", "calzini_alti", "scarpe_ginnastica", "scarponcini", "scarpe_eleganti"]
			var col := {pelle = "#d9b08c", capelli = "#3b2414", maglia1 = "#2c5aa0", maglia2 = "#e0a526", pantaloni = "#4a3f33", scarpe = "#1b1b1b", suola = "#f0eee8", accessori = "#111", calzini = "#f2f2ee", cappello = "#b8312f"}
			for i in pezzi.size():
				var pz: Array = [pezzi[i]]
				if not pezzi[i].begins_with("capelli") and not pezzi[i].begins_with("cappello") and pezzi[i] != "coppola": pz.append("capelli_rasati")
				var donna: bool = pezzi[i] in ["gonna", "capelli_lunghi", "capelli_coda", "capelli_caschetto", "capelli_chignon", "capelli_corti"]
				_pers({corpo = "donna" if donna else "uomo", pezzi = pz, colori = col}, Vector3((i % 11 - 5) * .8, 0, int(i / 11) * 2.4), 0.0, cont)
				_etichetta(pezzi[i], Vector3((i % 11 - 5) * .8, 2.05, int(i / 11) * 2.4))
			cam.look_at_from_position(Vector3(0, 7.5, 12.5), Vector3(0, .6, 3.6)); cam.fov = 45
		"capelli":  # G0.13: tutti i tagli su uomo e donna (riga 1–2) e la canotta (riga 3), di tre quarti dall'alto
			var tagli := ["capelli_rasati", "capelli_riga", "capelli_indietro", "capelli_stempiati", "capelli_cresta", "capelli_codino", "capelli_treccine",
				"capelli_lunghi", "capelli_caschetto", "capelli_chignon", "capelli_coda", "capelli_corti"]
			var col := {pelle = "#d9b08c", capelli = args.get("colore", "#3b2414"), maglia1 = "#b8312f", maglia2 = "#b8312f", pantaloni = "#24262b", scarpe = "#1b1b1b", suola = "#f0eee8", calzini = "#f2f2ee"}
			for r in 2:
				for i in tagli.size():
					var pos := Vector3((i - 5.5) * .62, 0, r * 1.3)
					_pers({corpo = "uomo" if r == 0 else "donna", pezzi = [tagli[i], "maglietta", "jeans", "scarpe_ginnastica"], colori = col}, pos, 0.5, cont)
					if r == 0: _etichetta(tagli[i].trim_prefix("capelli_"), pos + Vector3(0, 2.05, 0))
			for i in 4:
				var pos := Vector3((i - 1.5) * .9, 0, 2.6)
				_pers({corpo = "uomo" if i < 2 else "donna", pezzi = ["capelli_riga" if i < 2 else "capelli_coda", "canotta", "jeans", "scarpe_ginnastica"], colori = col}, pos, 0.0 if i % 2 == 0 else PI, cont)
			cam.look_at_from_position(Vector3(0, 4.2, 6.8), Vector3(0, .9, 1.2)); cam.fov = 48
			if args.has("teste"): cam.look_at_from_position(Vector3(float(args.teste), 2.6, 1.6), Vector3(float(args.teste), 1.6, 0.5)); cam.fov = 40
		"canotta":  # 0.13.1: uomo e donna da quattro lati, fermi (righe 1-2) e in corsa (righe 3-4)
			var col := {pelle = "#d9b08c", capelli = "#e0c070", maglia1 = "#f2f2ee", maglia2 = "#f2f2ee", pantaloni = "#24262b", scarpe = "#1b1b1b", suola = "#f0eee8", calzini = "#f2f2ee"}
			for r in 4:
				for i in 4:
					var pos := Vector3((i - 1.5) * .9, 0, r * 1.25)
					var p := _pers({corpo = "uomo" if r % 2 == 0 else "donna", pezzi = ["capelli_riga" if r % 2 == 0 else "capelli_coda", "canotta", "jeans", "scarpe_ginnastica"], colori = col}, pos, i * PI / 2 + 0.35, cont)
					if r >= 2: p.set_meta("posa_prova", 3)
			cam.look_at_from_position(Vector3(0, 3.6, 7.6), Vector3(0, .9, 1.9)); cam.fov = 40
		"fissi":
			var nomi := ["gembutcher", "rai", "manunta", "alessia", "luca", "vicky", "aldo", "luciennn", "bachisia", "gavinu"]
			var etich := {gembutcher = "GemButcher", rai = "Rai", manunta = "Dott. Antonio Manunta", alessia = "Alessia", luca = "Luca", vicky = "Vicky", aldo = "Aldo",
				luciennn = "Luciennn", bachisia = "Bachisia", gavinu = "Tziu Gavinu"}
			for i in nomi.size():
				var R := P3D.ricetta(nomi[i])
				if not args.has("pose"): R.erase("posa")
				var pos := Vector3((i % 5 - 2) * 1.1, 0, int(i / 5) * 2.0)
				_pers(R, pos, 0.0, cont); _etichetta(etich[nomi[i]], pos + Vector3(0, 2.0, 0))
			cam.look_at_from_position(Vector3(0, 2.6, 7.6), Vector3(0, 1.0, 1.0)); cam.fov = 42
		"altezze":  # G0.11: i personaggi fissi affiancati con nome e altezza (docs/prova11/personaggi-altezze.png)
			var nomi := ["alessia", "bachisia", "vicky", "manunta", "luca", "carlo", "luciennn", "gavinu", "rai", "gembutcher", "aldo"]
			var etich := {gembutcher = "Gem", rai = "Rai", manunta = "Dott. Manunta", alessia = "Alessia", luca = "Luca", vicky = "Vicky", aldo = "Aldo",
				luciennn = "Luciennn", bachisia = "Bachisia", gavinu = "Tziu Gavinu", carlo = "Carlo"}
			var n := nomi.size()
			for i in n:
				var R := P3D.ricetta(nomi[i]); R.erase("posa")
				var pos := Vector3((i - (n - 1) / 2.0) * .78, 0, 0)
				_pers(R, pos, 0.0, cont)
				_etichetta(etich[nomi[i]], pos + Vector3(0, 2.12, 0)); _etichetta(("%.2f m" % float(R.get("altezza", 0))).replace(".", ","), pos + Vector3(0, 2.0, 0))
			for h in [1.5, 1.6, 1.7, 1.8, 1.9]:  # righe dell'altezza
				var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(n * .78 + .6, .01, .01); m.mesh = b; m.position = Vector3(0, h, -.4)
				var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0, 0, 0, .35); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.material_override = mt; mondo.add_child(m)
				_etichetta(("%.1f" % h).replace(".", ","), Vector3(-(n * .78) / 2 - .15, h + .03, -.4))
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.75; cam.look_at_from_position(Vector3(0.15, 1.15, 12), Vector3(0.15, 1.15, 0))
		"fantasy":  # prova (parte 4): abiti Quaternius Fantasy sullo scheletro dei Regular
			var abiti := [["uomo", "Male_Peasant", ["capelli_corti", "barba_corta"]], ["donna", "Female_Ranger", ["capelli_coda"]]]
			for i in 2:
				var a: Array = abiti[i]; var pos := Vector3(i * 1.0 - .5, 0, 0)
				var p := _pers({corpo = a[0], pezzi = a[2], colori = {capelli = "#3a2616"}}, pos, 0.0, cont)
				for n in p._mesh: if str(n).begins_with("pelle_") and n != "pelle_testa" and n != "pelle_mani" and n != "pelle_avambracci": p._mesh[n].visible = false
				var sk: Skeleton3D = p.find_child("Skeleton3D", true, false)
				var ab: Node = load("res://scripts/_tmp/fantasy/%s.gltf" % a[1]).instantiate()
				for m in ab.find_children("*", "MeshInstance3D", true, false):
					m.get_parent().remove_child(m); sk.add_child(m); m.skeleton = NodePath(".."); m.transform = Transform3D()
				ab.free()
				_etichetta(a[1], pos + Vector3(0, 2.0, 0))
			cam.look_at_from_position(Vector3(0, 1.3, 3.6), Vector3(0, 1.0, 0)); cam.fov = 40
		"nudo":
			_pers({corpo = "uomo", pezzi = [], colori = {}}, Vector3(-.5, 0, 0), 0.0, cont)
			_pers({corpo = "donna", pezzi = [], colori = {}}, Vector3(.5, 0, 0), 0.0, cont)
			cam.look_at_from_position(Vector3(0, 1.25, 3.4), Vector3(0, 1.0, 0)); cam.fov = 40
		"passanti":
			for i in 10:
				_pers(P3D.casuale(1000 + i * 7919), Vector3((i % 5 - 2) * .95, 0, int(i / 5) * 1.6), (i % 3 - 1) * .3, cont)
			cam.look_at_from_position(Vector3(0, 2.8, 5.8), Vector3(0, .9, .8)); cam.fov = 42
		"vestiti":  # G0.11: una riga (--riga=N) della tavola dei vestiti: il vestito in 4 pose (fermo, braccia alzate, pugno, corsa), uomo e donna
			var righe := [["maglietta"], ["maglia_calcio"], ["felpa"], ["camicia"], ["camicia_corta"], ["giacca", "maglietta"], ["canotta"], ["camice", "maglietta"], ["divisa"], ["grembiule", "camicia_corta"], ["gonna", "maglietta"]]
			var col := {pelle = "#d9b08c", capelli = "#3b2414", maglia1 = "#2c5aa0", maglia2 = "#e0a526", pantaloni = "#4a3f33", scarpe = "#1b1b1b", suola = "#f0eee8", calzini = "#f2f2ee"}
			var r := int(args.get("riga", "0"))
			if args.has("anziana"): col.pelle = "#e8c4a4"; col.maglia1 = "#3a3a42"; col.pantaloni = "#2a2a2e"
			for c in 8:
				var donna := c >= 4; var pz: Array = righe[r].duplicate(); pz.append_array(["capelli_corti" if donna else "capelli_rasati", "scarpe_ginnastica"])
				if not "gonna" in pz: pz.append("pantaloni")
				var x := (c - 3.5) * 1.0 + (.35 if donna else -.35)
				var p := _pers({corpo = "donna" if donna else "uomo", pezzi = pz, colori = col}, Vector3(x, 0, 0), 0.0, cont)
				p.set_meta("posa_prova", c % 4)
				_etichetta(["fermo", "braccia su", "pugno", "corsa"][c % 4], Vector3(x, -.12, .5))
			_etichetta(" + ".join(righe[r]), Vector3(-4.6, 2.3, 0))
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 3.25
			cam.look_at_from_position(Vector3(0, 2.2, 12), Vector3(0, 1.05, 0))
		"anim":
			var p := _pers(P3D.gembutcher(), Vector3.ZERO, -.6, cont)
			cam.look_at_from_position(Vector3(0, 1.6, 4), Vector3(0, .95, 0)); cam.fov = 38

## --cam=x,y,z,tx,ty,tz sposta la camera (primi piani)
func _cam() -> void:
	if not args.has("cam"): return
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	var v: PackedFloat64Array = PackedFloat64Array(Array(args.cam.split(",")).map(func(x): return float(x)))
	cam.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
	if args.has("fov"): cam.fov = float(args.fov)

func _pers(R: Dictionary, pos: Vector3, ang: float, cont: bool) -> Node3D:
	var p: Node3D = P3D.new(); p.dettaglio = 1.0; mondo.add_child(p); p.imposta(R); p.contorno(cont); p.position = pos; p.rotation.y = ang; gente.append(p)
	if args.has("senza-pelle"):  # prova: solo i vestiti (con --senza-unire); --senza-pelle=a,b lascia quei pezzi di pelle
		var tieni: Array = Array(str(args["senza-pelle"]).split(","))
		for n in p._mesh:
			if str(n).begins_with("pelle_") and not tieni.any(func(t): return str(n).begins_with(t) and t.length() > 1): p._mesh[n].visible = false
	return p
## braccia alzate sopra la testa (non c'è un'animazione così nei pacchetti): dopo l'animazione si girano le ossa delle braccia
func _braccia_su(p: Node3D) -> void:
	var sk: Skeleton3D = p.find_child("Skeleton3D", true, false)
	p.at.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; p.at.advance(1.0 / 60)
	for l in ["l", "r"]:
		var i := sk.find_bone("upperarm_" + l); var par := sk.get_bone_parent(i)
		var gp := sk.get_bone_global_pose(par); var g := sk.get_bone_global_pose(i)
		var voluto := (sk.global_transform.basis.inverse() * Vector3(.35 if l == "l" else -.35, 1, 0)).normalized()
		var ora := g.basis.y.normalized(); var q := Quaternion(ora, voluto)
		var nuova := Basis(q) * g.basis
		sk.set_bone_pose_rotation(i, (gp.basis.inverse() * nuova).get_rotation_quaternion())
func _etichetta(t: String, pos: Vector3) -> void:
	var l := Label3D.new(); l.text = t; l.position = pos; l.pixel_size = float(args.get("etichetta", ".004")); l.modulate = Color("#222"); l.outline_size = 0; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; mondo.add_child(l)

func _process(dt: float) -> bool:
	fot += 1
	var shot: String = args.get("foto", "")
	if args.get("vetrina") == "anim":
		# 0–2 s cammina, 2–4 corre, 4–6 pugni; un fotogramma ogni 3 (20 al secondo)
		var t := fot / 60.0; var p: Node3D = gente[0]
		p.muovi(1.2 if t < 2 else (4.5 if t < 4 else 0.0))
		if t >= 4 and fot % 36 == 0: p.pugno()
		if fot % 3 == 0 and shot != "": root.get_texture().get_image().save_png(shot.path_join("f%03d.png" % (fot / 3)))
		if t > 6: P3D.aspetta_lavori(); quit()
		return false
	for p in gente:
		var pp: int = p.get_meta("posa_prova", -1)
		p.muovi(4.5 if pp == 3 else 0.0)
		if pp == 2 and fot == 24: p.pugno()
		if pp == 1 and fot > 5: _braccia_su(p)
	if fot == 1: _cam()
	if fot == 30 and args.has("livello"):  # G0.12: 1 = dettaglio medio (soglia alta), 2 = mesh dei lontani
		if args.livello == "1": root.mesh_lod_threshold = 40.0
		if args.livello == "2":
			for p in gente: p.lontano(true)
	if fot == 40:
		if shot != "": root.get_texture().get_image().save_png(shot)
		P3D.aspetta_lavori(); quit()
	return false
