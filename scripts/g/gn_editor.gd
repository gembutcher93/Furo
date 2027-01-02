extends "res://scripts/g/gm_sansebastiano.gd"
## G0.12: editor 3D in gioco (scripts/Editor.gd, docs/editor.md). Ogni modifica è una correzione nel formato del web
## (docs/correzioni.md della web app): le bozze stanno in user://editor-correzioni.json e valgono sopra data/correzioni.json
## (g0 carica_oggetti, stesso id = la bozza sostituisce). Nel mondo entrano quando la mappa si rifà ("Applica", "Prova qui":
## Main.ricarica); nell'editor si vedono subito, disegnate sopra.
## Tipi nuovi o allargati (il web non li conosce e li salta):
## - oggetto: cosa = pezzo (catalogo G0.10, campo pezzo = "kit/nome"), cespuglio, cassonetto, tavolino, ombrellone, strisce, stalli;
##   scala, blocca (ferma chi passa), nota;
## - muro con stile = siepe; area con blocca (aiuole); blocchi (celle da 2 m: tutti, auto, pedoni, libero);
## - terreno con celle3d (le stesse celle sulle quote vere della città 3D); edificio con tetto, intonaco, persiane;
## - strada con gradini (scale vere in 3D); portico (da, a, dentro, fuori, passo in metri, come PORTICO di core.js).

var BOZZE := "user://prova-editor-correzioni.json" if Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--shot=")) else "user://editor-correzioni.json"  # le prove (DebugShot) non toccano le bozze vere
var ed_on := false       # editor aperto: il tempo del gioco è fermo, la camera la muove l'editor
var ed_giro := 0.0       # rotazione della camera dell'editor (radianti)
var ed_terra := false    # 0.13.6: l'editor sta per cambiare il terreno: i thread dei blocchi non partono
var ed: Node             # scripts/Editor.gd (lo crea l'HUD)
var BLOCCHI := {}        # "i,j" (celle da 2 m) -> "tutti" | "auto" | "pedoni" | "libero"
var BLOCCHI_BB := Rect2()
var PEZZI := {}          # "kit/nome" -> {kit, nome, file, misure, tri, mini}

## 0.16.1: correzioni che Gem ha chiesto di togliere. Se una copia è rimasta nelle bozze del telefono (o in un codice) non torna nel gioco
const TOLTE := ["ed-edificio-210224-2"]  # la casetta davanti al commissariato
func _senza_tolte(l: Array) -> Array: return l.filter(func(c) -> bool: return not (c is Dictionary and c.get("id", "") in TOLTE))
func correzioni_bozze() -> Array:
	# con DebugShot le bozze di prova contano solo con --editor, --ed-… o --bozze (i confronti con il web restano puliti)
	if _prova and not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--ed") or a == "--bozze"): return []
	if not FileAccess.file_exists(BOZZE): return []
	var j = JSON.parse_string(FileAccess.get_file_as_string(BOZZE))
	return _da_parte(_senza_tolte(j.get("correzioni", []))) if j is Dictionary else []
## 0.14.3: zone rifatte da noi. Le bozze di terreno fatte prima (ord più vecchio) che ci cadono dentro non si applicano più: restano nel file
## col segno da_parte, e l'editor chiede se rimetterle. Chi rifà una zona aggiunge una riga, o alza l'ord di quella che c'è
const ZONE_RIFATTE := [{id = "san-sebastiano", nome = "San Sebastiano", ord = 1798830000.0, p = [[366, 20], [384, 4], [399, -10], [414, -18], [430, -12], [439, 2], [439, 18], [428, 33], [404, 48], [382, 52], [366, 46]], da = [30000, 25000]},
	{id = "piazza-satta", nome = "piazza Satta", ord = 1798840000.0, p = [[618, 430], [632, 433], [641, 434], [662, 448], [669, 458], [664, 462], [656, 455], [640, 446], [632, 447], [618, 445]], da = [30000, 25000]},
	{id = "duomo", nome = "il Duomo", ord = 1798840000.0, p = [[496.2, 246], [500.5, 265.2], [491, 268.5], [485.5, 247.5]], da = [30000, 25000]},
	{id = "cantareddu", nome = "piazza Cantareddu", ord = 1798840000.0, p = [[414.6, 400.2], [431.4, 410.4], [446.4, 411.3], [456.4, 399.8], [454.3, 386.8], [433, 366.5], [418.5, 370.5], [416.4, 382.4], [398, 383.5], [396, 386.5], [409, 394.5]], da = [30000, 25000]},
	{id = "cantaro", nome = "il Cantaro", ord = 1798840000.0, p = [[122.5, 329], [110.8, 340.6], [200.4, 328.4], [214.6, 263.6], [163.5, 244], [157.4, 268.3], [148.6, 296.8]], da = [30000, 25000]},
	{id = "campetti", nome = "i campetti di San Gavino", ord = 1798850000.0, p = [[506.5, 49.9], [495.9, 71.1], [502, 88], [540, 100], [551.6, 101.1], [564.7, 77.4], [555.3, 72.5], [540.1, 64.5]], da = [30000, 25000]},
	{id = "giardini", nome = "i giardini di San Gavino", ord = 1798850000.0, p = [[534.0, 113.0], [552.6, 109.2], [574.3, 90.0], [583.6, 106.6], [588.6, 114.3], [593.6, 127.6], [602.9, 124.4], [610.9, 150.2], [612.5, 150.5], [611.5, 178], [604, 183.3], [597, 185.9], [577.5, 185.9], [568.1, 180.7], [560.4, 166.4], [547.3, 137.2], [535.5, 118.7]], da = [30000, 25000]},
	{id = "stadio", nome = "lo Stadio Masala", ord = 1798850000.0, p = [[1198.6, 462.8], [1149.3, 562.9], [1214.9, 594.7], [1264.2, 494.6]], da = [30000, 25000]},
	{id = "sagrato", nome = "il sagrato di Gesù Bambino", ord = 1798850000.0, p = [[1041.5, 600], [1062.3, 600], [1062.3, 619], [1043, 619], [1041, 617]], da = [30000, 25000]},
	{id = "palazzetto", nome = "l'ingresso del palazzetto", ord = 1798850000.0, p = [[1121, 524], [1131, 524], [1131, 531.5], [1121, 531.5]], da = [30000, 25000]},
	{id = "distributore", nome = "il distributore di San Sebastiano", ord = 1798860000.0, p = [[447.2, 54.2], [439.5, 52.1], [436.7, 49.1], [452.0, 34.9], [459.4, 42.9]], da = [30000, 25000]}]
func _da_parte(l: Array) -> Array:
	var gia := {}
	for z: Dictionary in ZONE_RIFATTE:
		var P := PackedVector2Array(z.p.map(func(q) -> Vector2: return Vector2(q[0] + z.da[0], q[1] + z.da[1])))
		for c in l:
			if not c is Dictionary or c.get("da_parte") or c.get("elimina") or c.get("annullata"): continue
			if c.get("tipo") == "terreno":
				for s in [c] + c.get("strati3d", []):
					if not s.get("celle3d") is Dictionary or (not is_same(s, c) and float(s.get("ord", 0)) >= z.ord): continue
					for k: String in s.celle3d.keys():
						if not Geometry2D.is_point_in_polygon(Vector2(k.get_slice(",", 0).to_float() + .5, k.get_slice(",", 1).to_float() + .5) * TERR_CELL / PXM, P): continue
						if not c.has("celle_da_parte"): c.celle_da_parte = {}
						c.celle_da_parte[k] = float(c.celle_da_parte.get(k, 0.0)) + float(s.celle3d[k]); s.celle3d.erase(k); c.erase("visto")
				continue
			if not str(c.get("tipo", "")).begins_with("t_") or float(c.get("ord", 0)) >= z.ord: continue
			var Q: Array = (c.get("poligono", []) + c.get("punti", []) + ([c.pos] if c.get("pos") else [])).map(func(q) -> Vector2: return Vector2(q[0], q[1])); var tocca := false
			for i in Q.size():
				if Geometry2D.is_point_in_polygon(Q[i], P): tocca = true
				if i > 0: for j in P.size(): if Geometry2D.segment_intersects_segment(Q[i - 1], Q[i], P[j], P[(j + 1) % P.size()]) != null: tocca = true
			if c.get("poligono") and Geometry2D.intersect_polygons(PackedVector2Array(Q), P).size(): tocca = true
			if not tocca: continue
			if gia.is_empty(): for g in correzioni_tutte([]): gia[g.get("id", "")] = JSON.stringify(g)
			if gia.get(c.get("id", "")) != JSON.stringify(c): c.da_parte = z.id  # se è già nel gioco così com'è, la zona nuova ci sta sopra
	return l
func salva_bozze(l: Array) -> bool:
	var f := FileAccess.open(BOZZE + ".tmp", FileAccess.WRITE)  # 0.13.6: prima a parte, poi al posto del vecchio: se il telefono si spegne a metà resta quello di prima
	if not f or not f.store_string(JSON.stringify({versione = 1, correzioni = l}, "\t")): return false
	f.close(); return DirAccess.rename_absolute(ProjectSettings.globalize_path(BOZZE + ".tmp"), ProjectSettings.globalize_path(BOZZE)) == OK
## copia di riserva: le bozze com'erano quando si è aperto l'editor
var BOZZE_PRIMA := BOZZE.replace(".json", "-prima.json")
func copia_bozze() -> void:
	if FileAccess.file_exists(BOZZE): DirAccess.copy_absolute(ProjectSettings.globalize_path(BOZZE), ProjectSettings.globalize_path(BOZZE_PRIMA))
## tutte le correzioni (quelle del gioco con le bozze sopra): è il file da mandare (pacchetto) e da copiare nel web
func correzioni_tutte(bozze_: Array) -> Array:
	var c = JSON.parse_string(FileAccess.get_file_as_string("res://data/correzioni.json")) if FileAccess.file_exists("res://data/correzioni.json") else null
	var tutte: Array = (c.get("correzioni", []) if c is Dictionary else []).duplicate(true)
	var per_id := {}
	for i in tutte.size(): per_id[tutte[i].get("id", "")] = i
	for b in _senza_tolte(bozze_):
		if per_id.has(b.get("id", "")): tutte[per_id[b.id]] = b
		else: tutte.append(b)
	return tutte.filter(func(x) -> bool: return not x.get("elimina_bozza", false))

func carica() -> void:
	super()
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalogo_pezzi.json"))
	for p in (j.pezzi if j is Dictionary else []):
		if p.stona != "" or p.stile_vecchio or p.triangoli > 4000: continue  # come tools/pezzi_editor.py
		var k: String = p.kit + "/" + p.nome
		var f := "res://assets/pezzi/%s/%s.gltf" % [p.kit, p.nome]
		PEZZI[k] = {kit = p.kit, nome = p.nome, file = f, misure = p.misure, tri = p.triangoli, mini = "res://assets/pezzi/miniature/%s/%s.png" % [p.kit, p.nome]}

# ------------------------------------------------------------------ correzioni dopo il mondo: blocchi, aiuole, portici
func dopo_core() -> void:
	super()
	for c in CORR:
		match c.get("tipo"):
			"blocchi":
				for k in c.get("celle", {}): BLOCCHI[k] = c.celle[k]
			"area":
				if c.get("blocca") and c.get("poligono", []).size() > 2 and not c.get("elimina", false):
					var p := PackedFloat32Array()
					for q in c.poligono: p.append(_cM(q[0])); p.append(_cM(q[1]))
					add_solid(p)
			"portico":
				if c.get("da") and c.get("a") and not c.get("elimina", false):
					var pt := PORTICO(c.da[0], c.da[1], c.a[0], c.a[1], float(c.get("dentro", 3.5)), float(c.get("fuori", 0.0)), float(c.get("passo", 4.0))); pt.terr = c.get("sopra") == "terrazza"
	var per_id := {}
	for c in CORR: per_id[c.get("id", "")] = c
	for f in ROADS:  # marciapiedi scelti con l'editor
		var c = per_id.get(CORR_IDX.R.get(f.rdi, ""), {})
		if c.get("marciapiedi") != null: f.marc = float(c.marciapiedi) * PXM
	for k in BLOCCHI:
		var ij: PackedStringArray = k.split(","); var r := Rect2(float(ij[0]) * TERR_CELL, float(ij[1]) * TERR_CELL, TERR_CELL, TERR_CELL)
		BLOCCHI_BB = r if not BLOCCHI_BB.has_area() else BLOCCHI_BB.merge(r)
func blocco_at(x: float, y: float):
	if BLOCCHI.is_empty() or not BLOCCHI_BB.has_point(Vector2(x, y)): return null
	return BLOCCHI.get(str(floori(x / TERR_CELL)) + "," + str(floori(y / TERR_CELL)))
func _cel_bit(x: float, y: float) -> int:
	return 0 if not BLOCCHI.is_empty() and BLOCCHI_BB.grow(CEL_R).has_point(Vector2(x, y)) else super(x, y)
func solid_at(x: float, y: float, car := false) -> bool:
	var v = blocco_at(x, y)
	if v != null:
		if v == "tutti" or (v == "pedoni" and not car) or (v == "auto" and car): SOLID_HARD = true; SOLID_H = INF; return true
		if v == "libero": SOLID_HARD = false; return false
	return super(x, y, car)
func car_blocked(x: float, y: float) -> bool:
	if not INT:
		var v = blocco_at(x, y)
		if v == "tutti" or v == "auto": return true
		if v == "libero" or v == "pedoni": return false
	return super(x, y)

# ------------------------------------------------------------------ oggetti nuovi
## mezze misure in metri (lungo, largo) di un oggetto delle correzioni, con la scala
func misure_ogg(c: Dictionary) -> Vector2:
	var s := float(c.get("scala", 1.0))
	if c.get("cosa") == "pezzo" and PEZZI.has(c.get("pezzo", "")):
		var m: Array = PEZZI[c.pezzo].misure; return Vector2(m[0], m[1]) * s / 2
	return {panchina = Vector2(.85, .3), fontana = Vector2(1.1, 1.1), lampione = Vector2(.15, .15), albero = Vector2(.5, .5), cespuglio = Vector2(.6, .6),
		cassonetto = Vector2(.75, .45), tavolino = Vector2(.9, .9), ombrellone = Vector2(.2, .2)}.get(c.get("cosa"), Vector2(.5, .5)) * s
func _corr_oggetto(c: Dictionary):
	var e = super(c)
	if c.get("blocca") and c.get("pos") and not c.get("cosa") in ["strisce", "stalli", "sbarra", "paletti"]:
		var m := misure_ogg(c)
		add_solid(box_poly(_cM(c.pos[0]), _cM(c.pos[1]), float(c.get("angolo", 0)), _cM(m.x), _cM(m.y)), c.get("altezza", ALTEZZE.get(c.get("cosa"), PEZZI[c.pezzo].misure[2] * float(c.get("scala", 1.0)) if PEZZI.has(c.get("pezzo", "")) else INF)))
	return e
const KIT_COL := {natura = "#5f8a3e", borgo = "#9a7a56", citta = "#8a8f96"}
func corr_draw_obj(g: Ctx, c: Dictionary) -> void:
	var cosa = c.get("cosa")
	if not cosa in ["pezzo", "cespuglio", "cassonetto", "tavolino", "ombrellone", "strisce", "stalli"]: super(g, c); return
	var X := _cM(c.pos[0]); var Y := _cM(c.pos[1]); var a := float(c.get("angolo", 0)); var m := misure_ogg(c) * PXM
	match cosa:
		"pezzo":
			var col: String = KIT_COL.get(PEZZI.get(c.get("pezzo", ""), {}).get("kit", ""), "#8a7a66")
			g.save(); g.translate(X, Y); g.rotate(a); g.fill_style = "rgba(0,0,0,.28)"; g.fill_rect(-m.x + 3, -m.y + 4, 2 * m.x, 2 * m.y)
			g.fill_style = col; g.fill_rect(-m.x, -m.y, 2 * m.x, 2 * m.y); g.stroke_style = "rgba(0,0,0,.45)"; g.line_width = 1.5; g.stroke_rect(-m.x, -m.y, 2 * m.x, 2 * m.y); g.restore()
		"cespuglio":
			g.fill_style = "rgba(0,0,0,.28)"; g.circle(X + 3, Y + 4, m.x); g.fill_style = "#4f7d33"; g.circle(X, Y, m.x); g.fill_style = "rgba(255,255,255,.12)"; g.circle(X - m.x * .3, Y - m.x * .3, m.x * .5)
		"cassonetto":
			g.save(); g.translate(X, Y); g.rotate(a); g.fill_style = "rgba(0,0,0,.3)"; g.fill_rect(-m.x + 3, -m.y + 4, 2 * m.x, 2 * m.y); g.fill_style = "#55705a"; g.fill_rect(-m.x, -m.y, 2 * m.x, 2 * m.y)
			g.fill_style = "rgba(255,255,255,.15)"; g.fill_rect(-m.x, -m.y, 2 * m.x, 3); g.restore()
		"tavolino":
			g.fill_style = "rgba(0,0,0,.28)"; g.circle(X + 3, Y + 4, m.x * .55); g.fill_style = "#e9e4d8"; g.circle(X, Y, m.x * .55)
			g.fill_style = "#7a5434"
			for s: int in [-1, 1]: g.fill_rect(X + cos(a) * s * m.x * .8 - 3, Y + sin(a) * s * m.x * .8 - 3, 6, 6)
		"ombrellone":
			g.fill_style = "rgba(0,0,0,.25)"; g.circle(X + 6, Y + 8, 13 * float(c.get("scala", 1.0))); g.fill_style = str(c.get("colore", "#e8e2d2")); g.circle(X, Y, 13 * float(c.get("scala", 1.0)))
		"strisce", "stalli":
			if not c.get("fine"): return
			var B := Vector2(_cM(c.fine[0]), _cM(c.fine[1])); var A := Vector2(X, Y); var L := A.distance_to(B)
			if L < 1: return
			var u := (B - A) / L; var n := Vector2(-u.y, u.x)
			g.fill_style = "#f1efe8" if cosa == "strisce" else "rgba(240,238,230,.9)"
			if cosa == "strisce":  # zebra: strisce larghe 50 cm lungo l'attraversamento, lunghe quanto la larghezza
				var hw := _cM(float(c.get("larghezza", 3.0))) / 2; var s := 0.0
				while s + 5 <= L:
					var p := A + u * s
					g.begin_path(); g.move_to(p.x + n.x * hw, p.y + n.y * hw); g.line_to(p.x + u.x * 5 + n.x * hw, p.y + u.y * 5 + n.y * hw)
					g.line_to(p.x + u.x * 5 - n.x * hw, p.y + u.y * 5 - n.y * hw); g.line_to(p.x - n.x * hw, p.y - n.y * hw); g.close_path(); g.fill(); s += 10
			else:  # stalli: righe bianche ogni L/n, profonde 5 m da un lato
				var nn := maxi(1, int(c.get("n", maxi(1, roundi(L / 25.0))))); var dp := _cM(float(c.get("profondita", 5.0)))
				g.stroke_style = "rgba(240,238,230,.9)"; g.line_width = 1.6
				for k in nn + 1:
					var p := A + u * L * k / nn; g.begin_path(); g.move_to(p.x, p.y); g.line_to(p.x + n.x * dp, p.y + n.y * dp); g.stroke()
				g.begin_path(); g.move_to(A.x, A.y); g.line_to(B.x, B.y); g.stroke()
func corr_draw_wall(g: Ctx, c: Dictionary) -> void:
	if c.get("stile") != "siepe": super(g, c); return
	g.line_cap = 1; g.join("round"); _corr_poly(g, c.punti, 4, 5, false); g.stroke_style = "rgba(0,0,0,.3)"; g.line_width = _cM(1.0) + 2; g.stroke()
	_corr_poly(g, c.punti, 0, 0, false); g.stroke_style = "#3f6b2a"; g.line_width = _cM(1.0); g.stroke()
	g.stroke_style = "rgba(160,210,110,.35)"; g.line_width = _cM(.4); g.stroke(); g.join("miter"); g.line_cap = 0
func _corr_lo(x: Ctx) -> void:
	super(x)
	for c in CORR_OBJ:  # albero e lampione li disegna già il gioco; strisce e stalli sotto agli altri
		if c.get("cosa") in ["strisce", "stalli"]: corr_draw_obj(x, c)

# ------------------------------------------------------------------ editor aperto: tempo fermo, camera libera, tasti all'editor
func puo_aggiornare() -> bool: return false if ed_on else super()
func camera_rot() -> float: return ed_giro if ed_on else super()
func tasto(e: InputEvent) -> void:
	if ed_on and ed: ed.tasto(e); return
	super(e)

## dopo Main.ricarica(): la partita riprende (salvataggio di prima, punto scelto, città 3D) e l'editor si riapre se serviva
func riprendi(r: Dictionary) -> void:
	LS.merge(r.get("ls", {}), true); citta3d = int(r.get("citta3d", citta3d))
	boot_open = false; intro_attiva = false
	if load_save(): menu_continua()
	else: hide_menu(); end_intro(false); begin_game(6)
	var p := free_spot_near(float(r.x), float(r.y)); player.x = p.x; player.y = p.y; player.in_car = null
	cam_x = p.x; cam_y = p.y; cur_district = district_at(p.x, p.y)
	if r.get("editor"): ed_riapri = r
	ed_prova = r.get("prova", false); ed_cam = r.get("cam"); ed_storia = r.get("storia", [[], []])
var ed_storia := [[], []]  # Annulla e Rifai, attraverso "Applica" e "Prova qui"
var ed_cam = null        # camera dell'editor prima di "Prova qui"
var ed_prova := false  # dopo "Prova qui": in alto c'è il pulsante per tornare all'editor
var ed_riapri := {}  # l'HUD riapre l'editor con questa camera appena c'è
