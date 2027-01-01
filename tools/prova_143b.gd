extends SceneTree
## 0.14.3, senza finestra: bozze messe da parte e piani che lasciano aperte le strade.
## Godot --headless --path . --script res://tools/prova_143b.gd -- bozze|piani:0..3|avvisi (tutte: sh tools/prova_143b.sh)
var g: Node; var ed: Node; var male := 0
func dillo(n: String, ok: bool, t = "") -> void: print("P143 %s: %s %s" % [n, "OK" if ok else "ERRORE", t]); male += int(not ok)
func _initialize() -> void: avvia.call_deferred()
func avvia() -> void:
	g = root.get_node("G"); g.BOZZE = "user://prova-143.json"; g.BOZZE_PRIMA = "user://prova-143-prima.json"
	if FileAccess.file_exists(g.BOZZE): DirAccess.remove_absolute(ProjectSettings.globalize_path(g.BOZZE))
	g.carica()
	g._modo(true); g.cambia_modo()
	ed = load("res://scripts/Editor.gd").new(); ed.te.ed = ed; ed.gioco = g.correzioni_tutte([])
	var a := str(OS.get_cmdline_user_args()[0]).split(":"); call(a[0], a[1] if a.size() > 1 else ""); DirAccess.remove_absolute(ProjectSettings.globalize_path(g.BOZZE)); quit(1 if male else 0)
func rifai() -> void:
	for c in ed.bozze: if c.get("tipo") == "t_piano" and not c.get("da_parte"): ed.te.apri_strade(c)
	var l: Array = ed.elementi(); g.metti_strati(l); g.ritocca(g.ritocchi_di(l))
func quadro(x: float, y: float, r: float) -> Array: return [[x - r, y - r], [x + r, y - r], [x + r, y + r], [x - r, y + r]]
func bozze(_f: String) -> void:
	var base: String = g.impronta_terreno(); var q0: float = g.quota(304000, 250250)
	var terreno: Dictionary = ed.gioco.filter(func(c) -> bool: return c.id == "ed-terreno")[0].duplicate(true); terreno.celle3d["15200,12512"] = 3.0; terreno.celle3d["15100,12512"] = 1.5; terreno.quando = "2026-12-30"
	var B := [{id = "ed-t_piano-9", tipo = "t_piano", ord = 1798800000.0, poligono = quadro(30400, 25022, 9), quota = 358.0, bordo = "muro", raccordo = 4.0}, {id = "ed-t_piano-8", tipo = "t_piano", ord = 1798800001.0, poligono = quadro(30150, 25022, 5), quota = 358.0, bordo = "muro", raccordo = 4.0},
		{id = "ed-ogg-7", tipo = "oggetto", cosa = "panchina", pos = [30400, 25022]}, terreno]
	g.salva_bozze(B); ed.bozze = g.correzioni_bozze(); rifai()
	dillo("il piano vecchio sulla piazza è da parte", absf(g.quota(304000, 250250) - q0) < .02, g.quota(304000, 250250))
	dillo("le altre bozze restano", ed.bozze.size() == 4 and ed.da_parte().size() == 2 and absf(g.quota(301500, 250220) - 358) < .1, [ed.bozze.size(), ed.da_parte().size(), g.quota(301500, 250220)])
	dillo("pennello: da parte solo le celle della zona", ed.bozze[3].celle3d.has("15100,12512") and not ed.bozze[3].celle3d.has("15200,12512") and ed.bozze[3].celle_da_parte.has("15200,12512"))
	ed.chiedi_da_parte(); dillo("domanda", ed.dialogo.titolo == "San Sebastiano è stata rifatta" and ed.dialogo.bot.size() == 2, ed.dialogo.righe)
	ed.ok_da_parte(); var dopo: Array = g.correzioni_bozze(); dillo("Ok: restano nel file e non si richiede", dopo.filter(func(c) -> bool: return (c.get("da_parte") or c.get("celle_da_parte")) and c.get("visto")).size() == 2)
	var cod: Dictionary = ed.leggi_codice(ed.codice()); dillo("codice: le porta con sé", cod.get("l", []).any(func(c) -> bool: return c.get("da_parte") == "san-sebastiano"))
	ed.rimetti_da_parte(); ed.bozze = g.correzioni_bozze(); rifai()
	dillo("Rimettile: valgono di nuovo, anche dopo aver riaperto", ed.da_parte().is_empty() and g.quota(304000, 250250) > 357.9, g.quota(304000, 250250))
	ed.bozze = []; rifai(); dillo("senza bozze torna tutto uguale", g.impronta_terreno() == base)
func piani(f: String) -> void:
	var base: String = g.impronta_terreno()
	var z: Array = [["piazza Garibaldi", 30307, 25262, 1.5], ["piazza San Francesco", 30340, 25262, 2.0], ["piazza Carlo Alberto", 30436, 25410, -2.0], ["piazza San Sebastiano", 30400, 25025, 1.5]][int(f)]
	if true:
		var m := Vector2(z[1], z[2]); var P := quadro(m.x, m.y, 14)
		for pend in [false, true]:
			var c := {id = "ed-t_piano-p", tipo = "t_piano", ord = 9e9, poligono = P, quota = snappedf(g._qm(m) + z[3], .1), bordo = "muro", raccordo = 4.0}
			if pend: c.quota2 = c.quota + 1.0; c.da = P[0]; c.a = P[P.size() / 2]
			ed.bozze = [c]; rifai(); var chiuse := 0; var male_chiuse := 0
			for a in c.get("aperti", []):
				var q := Vector2(a[0], a[1]) * 10; var w = ed.te.muro_a(q / 10, 1.1); if w and w.alto > .3: chiuse += 1; male_chiuse += int(w.alto < g.RAMPA_MAX - .3)
			var muri: float = g.TMU.reduce(func(s: float, M) -> float: return s + (M.u[-1] if M.op == c.id else 0.0), 0.0)
			dillo("%s%s" % [z[0], ", pendenza" if pend else ""], c.get("aperti", []).size() > chiuse and male_chiuse == 0 and muri > 3, "%d strade, %d chiuse perché più alte di una rampa, %.0f m di muro" % [c.get("aperti", []).size(), chiuse, muri])
			ed.bozze = []; rifai()
		dillo("  tolto il piano tutto uguale", g.impronta_terreno() == base)
func avvisi(_f: String) -> void:
	var base: String = g.impronta_terreno()
	# troppo alto per una rampa: resta il muro, e si avvisa
	var c2 := {id = "ed-t_piano-p", tipo = "t_piano", ord = 9e9, poligono = quadro(30400, 25025, 14), quota = 362.0, bordo = "muro", raccordo = 4.0}; ed.bozze = [c2]; rifai()
	ed.te._pa = Node.new(); for f in g.ROADS: if f.pr >= 2 and f.bb[0] < 304140 and f.bb[2] > 303860 and f.bb[1] < 250390 and f.bb[3] > 250110: ed.te._c_strada(f, Rect2(303800, 250050, 400, 400))
	for a in c2.get("aperti", []): ed.te._c_aperto(c2.id, ed.te._v2(a))
	dillo("piano di 10 m: avviso", ed.te.avvisi.any(func(a) -> bool: return a.t.begins_with("Qui la strada resta bloccata")), ed.te.avvisi.map(func(a) -> String: return a.t))
	# muro nuovo di traverso: dialogo con Apri varco
	ed.te.avvisi.clear(); ed.te._chiesti.clear(); ed.dialogo = {}; var f5 = null
	for f in g.ROADS: if f.rdi == 191: f5 = f
	var a5 := Vector2(f5.p[6], f5.p[7]) / 10; var b5 := Vector2(f5.p[8], f5.p[9]) / 10; var mm := (a5 + b5) / 2; var n5 := (b5 - a5).normalized().orthogonal() * 7; var h5: float = g._qm(mm)
	ed.bozze = [{id = "ed-t_muro-p", tipo = "t_muro", ord = 1.79e9, punti = [[mm.x - n5.x, mm.y - n5.y, h5, h5 + 2], [mm.x + n5.x, mm.y + n5.y, h5, h5 + 2]], aspetto = 0, cima = "ringhiera", raccordo = 8.0, sfuma = 1.0}]; rifai()
	ed.te._c_strada(f5, Rect2(mm * 10 - Vector2(200, 200), Vector2(400, 400))); dillo("muro di traverso: domanda col varco", ed.dialogo.get("titolo", "") == "Il muro chiude la strada", ed.dialogo.get("righe", ""))
	if ed.dialogo: ed.dialogo.bot[1][1].call(); rifai(); dillo("Apri varco: si passa", ed.te.muro_a(mm, 1.5).is_empty(), ed.sel.get("larghezza"))
	ed.bozze = []; rifai(); dillo("alla fine tutto uguale", g.impronta_terreno() == base)
