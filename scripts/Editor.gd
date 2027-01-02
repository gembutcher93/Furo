extends Node
## G0.12: editor 3D in gioco (guida: docs/editor.md). Si apre da Pausa → Editor (o dalle Impostazioni): il tempo si ferma e la
## camera è libera. Ogni modifica è una correzione nel formato del web (G.BOZZE, vedi gn_editor.gd): le forme delle bozze si
## disegnano su uno strato del mondo 2D (si vedono in 2D e sul suolo della città 3D), maniglie e pulsanti sullo schermo (HUD).
## "Applica" e "Prova qui" rifanno la mappa con le bozze (Main.ricarica).

var hud  # Hud.gd: disegna i pannelli con le sue funzioni (rr, t, bottone, hit) e passa i tocchi
var bozze: Array = []
var gioco: Array = []      # le correzioni del gioco finito (data/correzioni.json), senza bozze: G.CORR ha già dentro le bozze
var storia: Array = []
var avanti: Array = []
var sporco := false
var t_salva := 0.0
const AUTOSALVA := 120.0
const PASSI := 60
var strumento := "oggetti"
var modo := ""
var sel: Dictionary = {}   # correzione scelta (sta in bozze)
var sel_v := -1            # vertice scelto
var tratto: Array = []     # punti in metri del disegno in corso
var collisioni := false
var griglia := false
var blocca_nuovi := false
var posa := ""             # cosa si posa con il tocco ("panchina", "pezzo:kit/nome")
var catalogo := false
var cat_kit := "arredi"
var cerca := ""
var pennello := {r = 4.0, forza = 1.0}
var blocco_val := "tutti"
var scelta_poi: Array = []  # porte: attività vicine da scegliere
var porta_xy := Vector2.ZERO
var messaggio := ""
var t_msg := 0.0
var _sotto_barra := 48.0  # altezza della barra in alto (in verticale va su due righe)
var campo: LineEdit
var campo_scopo := ""
var strato: Node2D
var cam0 := {}
var _id := 0
var _mini := {}
var _ed0 := {}             # celle del terreno dell'editor già nel mondo (per sapere la quota attuale)
var _coll := {}            # cella -> colore della mappa delle collisioni
var _coll_lista: Array = []
var _coll_cs := 1.0

const STRUMENTI := [["oggetti", "🪑", "Oggetti"], ["palazzi", "🏠", "Palazzi"], ["strade", "🛣", "Strade"], ["verde", "🌳", "Verde"],
	["terreno", "⛰", "Terreno"], ["terrazze", "🧱", "Terrazze"], ["scale", "📶", "Scale"], ["blocchi", "⛔", "Blocchi"], ["porte", "🚪", "Porte"]]
const MODI := {palazzi = [["", "Scegli"], ["disegna", "Disegna nuovo"], ["portico", "Portico"]],
	strade = [["", "Scegli"], ["strisce", "Strisce"], ["stalli", "Stalli"], ["nuova", "Strada nuova"]],
	verde = [["siepe", "Siepe"], ["aiuola", "Aiuola"], ["prato", "Prato"], ["albero", "Albero"], ["cespuglio", "Cespuglio"], ["", "Scegli"]],
	terreno = [["alza", "Alza"], ["abbassa", "Abbassa"], ["spiana", "Spiana"], ["liscia", "Liscia"], ["gomma", "Gomma"], ["rampa", "Rampa"]],
	blocchi = [["tutti", "Blocca"], ["auto", "Ferma auto"], ["pedoni", "Ferma pedoni"], ["libero", "Libera"], ["gomma", "Gomma"]],
	terrazze = preload("res://scripts/EditorTerrazze.gd").MODI, scale = [["", "Tocca due punti"]], porte = [["", "Tocca un muro"]], oggetti = [["", "Scegli"]]}
const ARREDI := ["panchina", "lampione", "fontana", "albero", "cespuglio", "cassonetto", "tavolino", "ombrellone", "sbarra", "paletti", "cabina"]
const ICONE := {panchina = "🪑", lampione = "💡", fontana = "⛲", albero = "🌳", cespuglio = "🌿", cassonetto = "🗑", tavolino = "☕", ombrellone = "⛱", sbarra = "🚧", paletti = "⚫", cabina = "🛖"}
const TETTI := ["", "coppi", "falde", "padiglione", "terrazza"]
const INTONACI := ["", "#e8d9b5", "#d9a77a", "#c97f5d", "#efe6d2", "#b9c4a8", "#d7c7a6", "#e2b8a0", "#cfd3d6"]
const PERSIANE := ["a caso", "verdi", "marroni", "rosse", "grigie", "azzurre"]
const COL := {tutti = Color(.9, .15, .12, .45), auto = Color(.95, .8, .15, .45), pedoni = Color(.2, .45, .95, .45), libero = Color(.2, .85, .3, .4)}

var te = preload("res://scripts/EditorTerrazze.gd").new()  # 0.13.6: strumento Terrazze
func _exit_tree() -> void: if te._pa: te._pa.free()
func _ready() -> void:
	te.ed = self
	campo = LineEdit.new(); campo.visible = false; campo.max_length = 60
	campo.add_theme_font_override("font", Furo.font_rubik(600)); campo.add_theme_font_size_override("font_size", 16)
	campo.virtual_keyboard_enabled = true
	campo.text_changed.connect(func(t: String) -> void:
		if campo_scopo == "cerca": cerca = t.to_lower()
		)
	campo.text_submitted.connect(func(_t: String) -> void: if te.num: te.num_ok() else: campo.release_focus())
	campo.focus_exited.connect(func() -> void: DisplayServer.virtual_keyboard_hide())
	hud.add_child(campo)

# ------------------------------------------------------------------ aprire e chiudere
func apri(cam = null) -> void:
	if G.caccia != null: G.banner("Editor", "Finisci prima la battuta", 2200); return
	if G.INT: G.banner("Editor", "Esci prima dall'edificio", 2200); return
	G.set_pause(false); hud.impost_open = false
	if cam == null: G.copia_bozze()  # 0.13.6: com'erano all'inizio della seduta
	bozze = G.correzioni_bozze().duplicate(true); sel = {}; storia = G.ed_storia[0]; avanti = G.ed_storia[1]; G.ed_storia = [[], []]; tratto.clear(); sporco = false
	gioco = G.correzioni_tutte([]); _ed0 = {}
	for c in G.CORR:
		if c.get("id") == "ed-terreno": _ed0 = {celle = c.get("celle", {}).duplicate()}
	cam0 = {z = G.cam_z, incl = G.c3d.incl if G.c3d else 14.0}
	G.ed_on = true; G.ed_giro = 0.0
	if G.c3d and G.c3d.attiva and not G.c3d._era_ed: G.c3d._editor_entra_esce()  # si ricorda la camera di gioco
	if cam is Dictionary:
		G.cam_x = cam.x; G.cam_y = cam.y; G.cam_z = cam.z; G.ed_giro = cam.giro
		if G.c3d: G.c3d.incl = cam.incl
	_va.clear(); _tieni = {}; dita.clear(); _azione = ""
	strato = Strato.new(); strato.ed = self; strato.z_index = 4000; strato.z_as_relative = false; G.mondo.add_child(strato)
	recenti = G.ls_get("furo_editor_recenti", []) if G.ls_get("furo_editor_recenti", []) is Array else []
	_cop.clear(); var st := str(G.ls_get("furo_editor_strumento", strumento)); lato = str(G.ls_get("furo_editor_lato", "d")); menu_ed = false; nudo = false
	if cam is Dictionary: arredi = cam.get("arredi", true); _pal = cam.get("pal", _pal)
	te.cambia(); scegli_strumento(st if MODI.has(st) else strumento)
	if cam is Dictionary and cam.has("modo"): scegli_modo(cam.modo)
	te.apri_strade_vecchie()
	if da_parte().any(func(c) -> bool: return not c.get("visto")): chiedi_da_parte()
# ------------------------------------------------------------------ 0.14.3: bozze di terreno messe da parte perché la zona è stata rifatta
func da_parte() -> Array: return bozze.filter(func(c) -> bool: return c.get("da_parte") or c.get("celle_da_parte"))
func chiedi_da_parte() -> void:
	var nomi := []  # solo le zone dove aveva lavorato
	for z: Dictionary in G.ZONE_RIFATTE:
		var P := PackedVector2Array(z.p.map(func(q) -> Vector2: return Vector2(q[0] + z.da[0], q[1] + z.da[1]) * G.PXM / G.TERR_CELL))
		if da_parte().any(func(c) -> bool: return c.get("da_parte") == z.id or c.get("celle_da_parte", {}).keys().any(func(k: String) -> bool: return Geometry2D.is_point_in_polygon(Vector2(k.get_slice(",", 0).to_float() + .5, k.get_slice(",", 1).to_float() + .5), P))): nomi.append(z.nome)
	dialogo = {titolo = ("Zone rifatte: %s" if nomi.size() != 1 else "%s: zona rifatta") % ", ".join(nomi), righe = ["Le tue modifiche al terreno fatte lì sono da parte (%d). Non si sono perse." % da_parte().size(), "Le ritrovi anche dopo, nel menu ⋯."], bot = [
		["Rimettile", rimetti_da_parte], ["Ok", ok_da_parte, true]]}
func ok_da_parte() -> void:
	dialogo = {}
	for c in da_parte(): c.visto = true
	salva()
func rimetti_da_parte() -> void:
	dialogo = {}; fai(); var t: float = te.ora()
	for c in da_parte():
		t += .01; c.erase("visto")
		if c.get("da_parte"): c.erase("da_parte"); c.ord = t
		if c.get("celle_da_parte"):
			if not c.has("strati3d"): c.strati3d = []
			c.strati3d.append({ord = t, celle3d = c.celle_da_parte}); c.erase("celle_da_parte")
	salva(); te.cambia(); _ridisegna(); avviso("Rimesse: le tue modifiche stanno sopra alla zona nuova")
func chiudi() -> void:
	if sporco: salva()
	G.ed_on = false; G.ed_giro = 0.0; G.cam_z = cam0.get("z", G.cam_z); G.cam_x = G.player.x; G.cam_y = G.player.y
	if G.c3d: G.c3d.incl = cam0.get("incl", 14.0)
	if strato: strato.queue_free(); strato = null
	te.via_linee()
	_campo(false)
	G.ed_terra = false; te.num = null; te.prendi = ""
	if not te.solo_terreno(): G.banner("Editor", "Le modifiche entrano nel mondo con Applica o al prossimo avvio", 3000)
func camera_stato() -> Dictionary: _arriva(); return {x = G.cam_x, y = G.cam_y, z = G.cam_z, giro = G.ed_giro, incl = G.c3d.incl if G.c3d else 14.0, pal = _pal, arredi = arredi, modo = modo}
## rifà la mappa con le bozze e riapre l'editor qui (Applica) o rimette il giocatore dove guarda la camera (Prova qui)
func applica(prova: bool) -> void:
	salva(); G.ed_cam = camera_stato(); G.ed_storia = [storia, avanti]  # Annulla e Rifai restano anche dopo
	var qui := Vector2(G.cam_x, G.cam_y)  # 0.13.7: con una cosa scelta in vista si prova lì, sennò sotto il mirino
	if sel and Rect2(0, 0, hud.W, hud.H).has_point(a_schermo(perno_di(sel))): qui = perno_di(sel) * G.PXM
	if prova and te.solo_terreno() and not te._serve:  # 0.13.6: il terreno è già com'è nel gioco, non serve rifare la mappa
		var p := G.free_spot_near(qui.x, qui.y); chiudi(); G.player.x = p.x; G.player.y = p.y; G.player.in_car = null; G.cam_x = p.x; G.cam_y = p.y; G.ed_prova = true
		if G.c3d: G.c3d.azzera_camera()
		return
	var r := {x = qui.x, y = qui.y, editor = not prova, prova = prova, cam = camera_stato(), storia = G.ed_storia}
	if not prova: r.x = G.player.x; r.y = G.player.y
	G.ed_on = false; G.ed_giro = 0.0
	hud.get_tree().root.get_node("Main").ricarica.call_deferred(r)
func salva() -> void:
	if G.salva_bozze(bozze): sporco = false; t_salva = 0.0; avviso("Salvato (%d correzioni)" % bozze.size())
	else: avviso("Salvataggio non riuscito")
func avviso(s: String) -> void: messaggio = s; t_msg = 2.5

# ------------------------------------------------------------------ dati: annulla, rifai, correzioni
func fai() -> void:  # da chiamare PRIMA di cambiare le bozze
	storia.append(JSON.stringify(bozze)); avanti.clear(); sporco = true
	if sel.get("_sosp"): sel.erase("_sosp"); sel.quando = oggi(); bozze.append(sel)
	if storia.size() > PASSI: storia.pop_front()
func annulla() -> void:
	if storia.is_empty(): return
	avanti.append(JSON.stringify(bozze)); bozze = JSON.parse_string(storia.pop_back()); _dopo_storia()
func rifai() -> void:
	if avanti.is_empty(): return
	storia.append(JSON.stringify(bozze)); bozze = JSON.parse_string(avanti.pop_back()); _dopo_storia()
func _dopo_storia() -> void:
	var id: String = sel.get("id", ""); sel = {}; sel_v = -1; sporco = true
	for c in bozze:
		if c.get("id") == id: sel = c
	_ridisegna()
func nuovo_id(tipo: String) -> String:
	_id += 1; return "ed-%s-%d-%d" % [tipo, int(Time.get_unix_time_from_system()) % 1000000, _id]
func oggi() -> String: return Time.get_date_string_from_system()
func nuova(c: Dictionary) -> Dictionary:
	fai(); c.id = nuovo_id(c.tipo); c.quando = oggi(); bozze.append(c); sel = c; sel_v = -1; _ridisegna(); return c
## la correzione da cambiare sta sempre nelle bozze: una del gioco si copia (stesso id: la bozza la sostituisce)
func prendi(c: Dictionary) -> Dictionary:
	for b in bozze:
		if b.get("id") == c.get("id"): return b
	var k: Dictionary = c.duplicate(true); k.quando = oggi(); bozze.append(k); return k
func del_gioco(id: String) -> bool:
	for c in gioco:
		if c.get("id") == id: return true
	return false
## 0.13.6: scelta ma non ancora cambiata: entra nelle bozze al primo cambiamento (fai())
func sospesa(c: Dictionary) -> Dictionary:
	for b in bozze: if b.get("id") == c.get("id"): return b
	var k: Dictionary = c.duplicate(true); k._sosp = true; return k
## tutte quelle da mostrare: bozze, più quelle del gioco che le bozze non cambiano
func elementi() -> Array:
	var ids := {}; var out: Array = []
	for b in bozze:
		ids[b.get("id", "")] = true
		if not b.get("da_parte"): out.append(b)
	for c in gioco:
		if not ids.has(c.get("id", "")): out.append(c)
	return out
func elimina(c: Dictionary) -> void:
	fai(); c = prendi(c) if del_gioco(c.get("id", "")) else c
	if c.get("rif") or c.get("poi"): var k := prendi(c); k.elimina = true  # un elemento dei dati: si toglie dalla mappa
	elif del_gioco(c.get("id", "")): var k := prendi(c); k.annullata = true  # una correzione del gioco: non vale più
	else: bozze.erase(c)
	sel = {}; sel_v = -1; _ridisegna()
func duplica(c: Dictionary) -> void:
	var k: Dictionary = c.duplicate(true); k.erase("rif"); k.erase("elimina"); k.erase("annullata")
	_trasla(k, Vector2(2, 2)); nuova(k)

# ------------------------------------------------------------------ camera e schermo
func a_schermo(m: Vector2, su := 0.0) -> Vector2:
	if G.vista3d.has_area() and G.c3d: return G.c3d.a_schermo(m.x * G.PXM, m.y * G.PXM, su, Vector2(hud.W, hud.H))
	return hud.get_viewport().get_canvas_transform() * (m * G.PXM)
func da_schermo(s: Vector2) -> Vector2:
	if G.vista3d.has_area() and G.c3d: return G.c3d.da_schermo(s, Vector2(hud.W, hud.H)) / G.PXM
	return (hud.get_viewport().get_canvas_transform().affine_inverse() * s) / G.PXM
func metri_px() -> float:  # quanti pixel dello schermo fa un metro al centro
	return a_schermo(Vector2(G.cam_x, G.cam_y) / G.PXM).distance_to(a_schermo(Vector2(G.cam_x, G.cam_y) / G.PXM + Vector2(1, 0)))
func pan(d: Vector2) -> void:  # trascinare lo schermo di d (px dello schermo)
	_va.erase("pos")
	if G.vista3d.has_area() and G.c3d:  # 0.13.7: sul piano del perno (non sul terreno): sopra un muraglione non salta
		d /= Vector2(1.0, maxf(cos(deg_to_rad(G.c3d.incl)), .35)) * minf(hud.W, hud.H) / (minf(G.W, G.H) / G.cam_z); d = d.rotated(G.ed_giro)
		G.cam_x -= d.x; G.cam_y -= d.y; return
	var c := Vector2(hud.W, hud.H) / 2
	var w := da_schermo(c - d) - da_schermo(c)
	G.cam_x += w.x * G.PXM; G.cam_y += w.y * G.PXM
func zoom(f: float) -> void: G.cam_z = clampf(G.cam_z * f, G.base_z * .15, G.base_z * 6)
func gira(a: float) -> void: _va.erase("giro"); G.ed_giro = wrapf(G.ed_giro + a, -PI, PI)
const INCL_MAX := 75.0
func inclina(d: float) -> void:
	_va.erase("incl")
	if G.c3d: G.c3d.incl = clampf(G.c3d.incl + d, 0.0, INCL_MAX)
## 0.13.7: movimenti morbidi dei pulsanti: dove devono arrivare giro (rad), incl (gradi), pos (px). Un gesto li interrompe
var _va := {}
func gira_di(passo: int) -> void: _va.giro = snappedf(_va.get("giro", G.ed_giro) + passo * PI / 4, PI / 4)
func inclina_di(d: float) -> void: if G.c3d: _va.incl = clampf(snappedf(_va.get("incl", G.c3d.incl) + d, 15.0), 0.0, INCL_MAX)
func dall_alto() -> void: _va.incl = 0.0
func nord() -> void: _va.giro = 0.0
func guarda(m: Vector2) -> void: _va.pos = m * G.PXM  # il perno (centro dello schermo) va su questo punto
func gira_attorno() -> void: if sel: guarda(perno_di(sel))
func al_giocatore() -> void: guarda(Vector2(G.player.x, G.player.y) / G.PXM)
func _morbida(dt: float) -> void:
	var k := 1.0 - exp(-10.0 * dt)
	if _va.has("giro"):
		var e := wrapf(_va.giro - G.ed_giro, -PI, PI); G.ed_giro = wrapf(G.ed_giro + e * k, -PI, PI)
		if absf(e) < .003: G.ed_giro = wrapf(_va.giro, -PI, PI); _va.erase("giro")
	if _va.has("incl") and G.c3d:
		G.c3d.incl += (_va.incl - G.c3d.incl) * k
		if absf(_va.incl - G.c3d.incl) < .1: G.c3d.incl = _va.incl; _va.erase("incl")
	if _va.has("pos"):
		var p := Vector2(G.cam_x, G.cam_y).lerp(_va.pos, k); G.cam_x = p.x; G.cam_y = p.y
		if p.distance_to(_va.pos) < .5: _va.erase("pos")
func _arriva() -> void:  # subito in fondo ai movimenti in corso
	if _va.has("giro"): G.ed_giro = wrapf(_va.giro, -PI, PI)
	if _va.has("incl") and G.c3d: G.c3d.incl = _va.incl
	if _va.has("pos"): G.cam_x = _va.pos.x; G.cam_y = _va.pos.y
	_va.clear()
## pulsante tenuto premuto: dopo 0,35 s il movimento diventa continuo finché si alza il dito
var _tieni := {}
func premi(passo: Callable, continuo: Callable) -> void: passo.call(); _tieni = {t = 0.0, fn = continuo}
## punto attorno a cui girare: il punto scelto, il centro di un'area, la metà di una linea (che sta sulla linea)
func perno_di(c: Dictionary) -> Vector2:
	var P := _punti(c)
	if c.get("tipo") == "t_strada" or P.is_empty(): return _centro(c)
	if sel_v >= 0 and sel_v < P.size(): return _v(P[sel_v])
	if _chiusa(c) or P.size() < 2: return _centro(c)
	var tot := 0.0
	for i in range(1, P.size()): tot += _v(P[i - 1]).distance_to(_v(P[i]))
	tot /= 2
	for i in range(1, P.size()):
		var l := _v(P[i - 1]).distance_to(_v(P[i]))
		if tot <= l: return _v(P[i - 1]).lerp(_v(P[i]), tot / maxf(l, .001))
		tot -= l
	return _v(P[-1])

# ------------------------------------------------------------------ ogni fotogramma: tasti, pennello, salvataggio automatico
func _process(dt: float) -> void:
	if not G.ed_on: te.finisci(); return
	t_msg = maxf(0.0, t_msg - dt)
	if _tieni:
		_tieni.t += dt
		if _tieni.t > .35: _tieni.fn.call(dt)
	_morbida(dt)
	if sporco:
		t_salva += dt
		if t_salva > AUTOSALVA: salva()
	if not campo.has_focus():
		var v := Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
			float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
		if v != Vector2.ZERO and not Input.is_key_pressed(KEY_CTRL): pan(-v * 500 * dt)
		if Input.is_key_pressed(KEY_Q): gira(-1.2 * dt)
		if Input.is_key_pressed(KEY_E): gira(1.2 * dt)
		if Input.is_key_pressed(KEY_R): inclina(30 * dt)
		if Input.is_key_pressed(KEY_F): inclina(-30 * dt)
	if _azione == "pennello" and dita.size() == 1: _pennello(da_schermo(dita.values()[0]), dt)
	if collisioni or strumento == "blocchi": _collisioni_avanza()
	te.passo(dt)
func tasto(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed) or campo.has_focus(): return
	var k: int = e.physical_keycode; var ctrl: bool = e.ctrl_pressed
	if ctrl and k == KEY_Z: annulla()
	elif ctrl and k == KEY_Y: rifai()
	elif ctrl and k == KEY_S: salva()
	elif ctrl and k == KEY_D and sel: duplica(sel)
	elif (k == KEY_DELETE or k == KEY_BACKSPACE) and sel:
		if sel_v >= 0: togli_vertice()
		elif sel.get("tipo") == "t_muro": te.togli_muro(sel)
		else: elimina(sel)
	elif k == KEY_ENTER or k == KEY_KP_ENTER: fine_tratto()
	elif k == KEY_ESCAPE:
		if tratto.size() or posa != "": tratto.clear(); posa = ""
		elif sel: sel = {}; _ridisegna()
		else: chiudi()
	elif k == KEY_EQUAL or k == KEY_KP_ADD: zoom(1.2)
	elif k == KEY_MINUS or k == KEY_KP_SUBTRACT: zoom(1 / 1.2)
	elif k == KEY_T: dall_alto()
	elif k == KEY_C: collisioni = not collisioni; _ridisegna()
	elif k == KEY_G: griglia = not griglia; _ridisegna()
	elif k == KEY_9: scegli_strumento("terrazze")
	elif k >= KEY_1 and k <= KEY_8: scegli_strumento(STRUMENTI.filter(func(s) -> bool: return s[0] != "terrazze")[k - KEY_1][0])

# ------------------------------------------------------------------ tocchi: un dito usa lo strumento o sposta la vista, due dita zoom e rotazione
var dita := {}
var _azione := ""
var _mosso := 0.0
var _fatto := false          # il trascinamento ha già messo da parte lo stato per Annulla
var _punti0: Array = []       # punti prima del trascinamento
var _gesto = null
var _presa := Vector2.ZERO   # punto del mondo (m) preso dal dito
var _maniglia := -1
func tocco(pos: Vector2, premuto: bool, rilascio: bool, trascina: bool, idx: int) -> void:
	if premuto:
		dita[idx] = pos
		if dita.size() == 2:
			if _azione == "pennello": annulla(); avanti.clear()  # il primo dito non voleva dipingere
			elif _azione in ["sposta", "maniglia"] and _fatto: _lasciata()
			var v: Array = dita.values(); _gesto = {v0 = v[0], v1 = v[1], d = 0.0, a = 0.0, tipo = "", y = 0.0}
			_azione = "gesto"; return
		if dita.size() > 2: return
		_mosso = 0.0; _fatto = false; _presa = da_schermo(pos); _scarto = Vector2.ZERO; _azione = _scegli_azione(pos)
	elif trascina and dita.has(idx):
		var old: Vector2 = dita[idx]; dita[idx] = pos; _mosso += old.distance_to(pos)
		if dita.size() >= 2 and _gesto: _due_dita(); return
		match _azione:
			"pan": pan(pos - old)
			"maniglia", "sposta" when _mosso < 10: pass  # un tocco un po' mosso non sposta niente
			"maniglia": _inizia(); _trascina_maniglia(da_schermo(pos + _scarto))  # il punto resta alla stessa distanza dal dito
			"sposta":
				_inizia()
				var w := _aggancia(da_schermo(pos)); var d := w - _presa
				if d.length() > 0.001: _trasla(sel, d); _presa = w; _ridisegna()
	elif rilascio and not dita.has(idx): _tieni = {}
	elif rilascio:
		dita.erase(idx)
		if _azione == "gesto":
			if dita.is_empty(): _azione = ""
			return
		if _mosso < 10 and _azione in ["pan", "sposta", "maniglia", ""]: tap(pos)
		elif _azione in ["sposta", "maniglia"]:
			_lasciata()
		_azione = ""
func _lasciata() -> void:
	if te.e_mia(sel) or te.e_scala(sel): te.mollata(sel, _punti0, _maniglia if _azione == "maniglia" else -1)
	_ridisegna()
var _scarto := Vector2.ZERO  # dalla posizione del dito alla maniglia presa (px dello schermo)
## 0.13.7: due dita. Il primo movimento decide e vale finché si alzano: insieme in verticale = inclina; se no zoom, e il giro solo oltre 8°
const GIRO_MIN := deg_to_rad(8.0)
func _due_dita() -> void:
	var v: Array = dita.values(); var a: Vector2 = v[0]; var b: Vector2 = v[1]; var g: Dictionary = _gesto
	var d0: float = maxf(1.0, (g.v0 as Vector2).distance_to(g.v1)); var d := maxf(1.0, a.distance_to(b))
	var da := wrapf((b - a).angle() - ((g.v1 as Vector2) - g.v0).angle(), -PI, PI)
	var ma: Vector2 = a - g.v0; var mb: Vector2 = b - g.v1
	if g.tipo == "":
		if maxf(ma.length(), mb.length()) < 12: return
		var insieme := ma.y * mb.y > 0 and minf(absf(ma.y), absf(mb.y)) > 5 and absf(ma.y + mb.y) > absf(ma.x + mb.x) * 1.2 and absf(d - d0) < absf(ma.y + mb.y) * .5
		if not insieme and absf(d - d0) < 10 and absf(da) < GIRO_MIN and maxf(ma.length(), mb.length()) < 24: return  # ancora non si capisce
		g.tipo = "inclina" if insieme else "zoom"; g.d = d; g.y = (a.y + b.y) / 2; g.gira = false
		return
	if g.tipo == "inclina": var y := (a.y + b.y) / 2; inclina((g.y - y) * .28); g.y = y; return
	zoom(d / g.d); g.d = d
	if not g.gira and absf(da) > GIRO_MIN: g.gira = true; g.a = da
	if g.gira: gira(-wrapf(da - g.a, -PI, PI)); g.a = da
func _inizia() -> void:
	if not _fatto: _fatto = true; fai(); _punti0 = _punti(sel).duplicate(true)
func rotella(pos: Vector2, d: float) -> void:
	var prima := da_schermo(pos); zoom(exp(-d * 0.15)); var dopo := da_schermo(pos)
	G.cam_x += (prima.x - dopo.x) * G.PXM; G.cam_y += (prima.y - dopo.y) * G.PXM
func trascina_destro(d: Vector2) -> void: pan(d)

func _scegli_azione(pos: Vector2) -> String:
	if sel:
		var h := _maniglia_a(pos)
		if h != -99:
			_maniglia = h
			for q in _maniglie(sel): if q[0] == h: _scarto = a_schermo(q[1]) - pos
			return "maniglia"
	if (strumento == "terreno" and modo != "rampa") or strumento == "blocchi": fai(); return "pennello"
	if sel and _dentro(sel, _presa) and posa == "" and tratto.is_empty() and not sel.get("tipo") in ["t_varco", "t_strada", "t_togli"] and not sel.get("togli"): return "sposta"
	return "pan"
func _aggancia(m: Vector2) -> Vector2: return m.snapped(Vector2(1, 1)) if griglia else m

# ------------------------------------------------------------------ geometria delle correzioni (metri)
func _punti(c: Dictionary) -> Array:  # punti che si possono spostare uno per uno
	if c.has("poligono"): return c.poligono
	if c.has("punti"): return c.punti
	return []
func _chiusa(c: Dictionary) -> bool: return c.has("poligono")
func _trasla(c: Dictionary, d: Vector2) -> void:
	for k in ["pos", "fine", "porta", "da", "a"]:
		if c.get(k) is Array: c[k] = [c[k][0] + d.x, c[k][1] + d.y]
	for k in ["poligono", "punti"]:
		if c.get(k) is Array: c[k] = c[k].map(func(q) -> Array: return [q[0] + d.x, q[1] + d.y] + q.slice(2))
	sporco = true
func _v(q) -> Vector2: return Vector2(q[0], q[1])
func _dentro(c: Dictionary, m: Vector2) -> bool:
	match c.get("tipo"):
		"oggetto":
			if c.get("fine"): return _dist_linea([c.pos, c.fine], m) < 1.5
			var mi: Vector2 = G.misure_ogg(c); var l := (m - _v(c.pos)).rotated(-float(c.get("angolo", 0)))
			return absf(l.x) < maxf(mi.x, .6) + .3 and absf(l.y) < maxf(mi.y, .6) + .3
		"porta": return m.distance_to(_v(c.porta)) < 1.5
		"portico": return _dist_linea([c.da, c.a], m) < 2.0
	var P := _punti(c)
	if P.size() > 2 and _chiusa(c): return Geometry2D.is_point_in_polygon(m, PackedVector2Array(P.map(_v)))
	if P.size() > 1: return _dist_linea(P, m) < maxf(1.2, float(c.get("larghezza", 1.0)) / 2)
	return false
func _dist_linea(P: Array, m: Vector2) -> float:
	var best := INF
	for i in range(1, P.size()): best = minf(best, m.distance_to(Geometry2D.get_closest_point_to_segment(m, _v(P[i - 1]), _v(P[i]))))
	return best
## maniglie della scelta: vertici (0..n-1), metà dei lati (1000+i, per aggiungere), rotazione (-2), fine (-3); -99 = nessuna
func _maniglie(c: Dictionary) -> Array:
	if te.e_mia(c): return te.maniglie(c)
	var out: Array = []
	var P := _punti(c)
	for i in P.size(): out.append([i, _v(P[i])])
	if c.get("tipo") in ["edificio", "area", "muro", "strada"]:
		var n := P.size() if _chiusa(c) else P.size() - 1
		for i in n: out.append([1000 + i, (_v(P[i]) + _v(P[(i + 1) % P.size()])) / 2])
	if c.get("tipo") == "oggetto" and c.get("pos"):
		if c.get("fine"): out.append([-3, _v(c.fine)])
		else: out.append([-2, _v(c.pos) + Vector2(maxf(G.misure_ogg(c).x, .6) + 1.2, 0).rotated(float(c.get("angolo", 0)))])
	if c.get("tipo") == "portico": out.append([-4, _v(c.da)]); out.append([-3, _v(c.a)])
	return out
func _maniglia_a(pos: Vector2) -> int:
	var best := -99; var bd := (30.0 if strumento == "terrazze" else 22.0) if hud.touch else 12.0
	for h in _maniglie(sel):
		var d := a_schermo(h[1]).distance_to(pos)
		if d < bd: bd = d; best = h[0]
	return best
func _trascina_maniglia(m: Vector2) -> void:
	m = _aggancia(m)
	var P := _punti(sel)
	if _maniglia >= 1000:  # nuovo vertice a metà del lato, poi si trascina come gli altri
		var i := _maniglia - 1000; P.insert(i + 1, [m.x, m.y] + range(2, P[i].size()).map(func(k: int) -> float: return (P[i][k] + P[(i + 1) % P.size()][k]) / 2)); _maniglia = i + 1; sel_v = _maniglia
	elif _maniglia >= 0: P[_maniglia] = [m.x, m.y] + P[_maniglia].slice(2); sel_v = _maniglia
	elif _maniglia == -2: sel.angolo = snappedf((m - _v(sel.pos)).angle(), PI / 24 if griglia else 0.001)
	elif _maniglia == -3: sel[("a" if sel.tipo in ["portico", "t_piano"] else "fine")] = [m.x, m.y]
	elif _maniglia == -4: sel.da = [m.x, m.y]
	elif _maniglia == -5: sel.pos = [m.x, m.y]
	sporco = true; _ridisegna()
func togli_vertice() -> void:
	var P := _punti(sel)
	if sel_v < 0: return
	if P.size() <= (3 if _chiusa(sel) else 2):  # 0.13.8: prima non faceva niente e non lo diceva
		if sel.get("tipo") != "t_muro": avviso("Servono almeno %s punti" % ("tre" if _chiusa(sel) else "due")); return
		dialogo = {titolo = "Il muro ha solo due punti", righe = ["Senza uno dei due non resta un muro. Vuoi togliere il muro intero?"], bot = [["Lascia così", func() -> void: dialogo = {}], ["Togli muro", func() -> void: dialogo = {}; te.togli_muro(sel), true]]}; return
	fai(); P.remove_at(sel_v); sel_v = -1; _ridisegna()

# ------------------------------------------------------------------ strumenti
func scegli_strumento(s: String) -> void:
	if s != strumento and str(sel.get("tipo", "")).begins_with("t_"): sel = {}; sel_v = -1  # il pannello del piano non copre il pennello
	te.forma_area = false
	strumento = s; tratto.clear(); posa = ""; scelta_poi.clear(); catalogo = s == "oggetti" and catalogo; scegli_st = false; _cop.clear()
	modo = MODI[s][0][0]; G.ls_set("furo_editor_strumento", s); _mostra()
	if s == "blocchi": blocco_val = modo
	_campo(false); _ridisegna()
func scegli_modo(m: String) -> void:
	modo = m; tratto.clear(); posa = ""; te.forma_area = false
	if strumento == "blocchi": blocco_val = m
	if strumento == "verde" and m in ["albero", "cespuglio"]: posa = m
	_ridisegna()
## tocco senza trascinare: posa, aggiunge un punto o sceglie
func tap(pos: Vector2) -> void:
	var m := _aggancia(da_schermo(pos))
	if _maniglia_tocco(pos): return
	if strumento == "terrazze": te.tocco_px = pos; te.tap(m); te.tocco_px = Vector2.INF; return
	if posa != "": _posa(m); return
	match [strumento, modo]:
		["palazzi", "disegna"], ["verde", "siepe"], ["verde", "aiuola"], ["verde", "prato"], ["strade", "nuova"]:
			tratto.append([m.x, m.y]); _ridisegna(); return
		["palazzi", "portico"], ["strade", "strisce"], ["strade", "stalli"], ["terreno", "rampa"], ["scale", ""]:
			tratto.append([m.x, m.y])
			if tratto.size() == 2: _due_punti()
			_ridisegna(); return
		["porte", ""]: _porta_qui(m); return
	if strumento == "palazzi" and palazzi() == 0 and te.on3d():  # 0.13.7: il palazzo che si vede sotto il dito, non quello che sta dietro
		var p: Vector2 = G.c3d.palazzo_sotto(pos, Vector2(hud.W, hud.H)); if p.is_finite(): m = p / G.PXM
	_scegli_a(m)
## 0.13.6: un tocco su un punto della scelta lo sceglie (pannello: solo quel punto, o "Togli")
func _maniglia_tocco(pos: Vector2) -> bool:
	if sel.is_empty() or te.prendi != "" or tratto.size() or posa != "": return false
	var h := _maniglia_a(pos)
	if h < 0 or h >= 1000: return h != -99 and strumento == "terrazze"
	sel_v = -1 if sel_v == h else h; _ridisegna(); return true
func _scegli_a(m: Vector2) -> void:
	sel_v = -1
	# prima le correzioni (le più piccole davanti), poi palazzi e strade dei dati
	var cand: Array = []
	for c in elementi():
		if c.get("elimina") or c.get("annullata") or c.get("tipo") in ["terreno", "blocchi", "attivita"]: continue
		if _di_strumento(c) and _dentro(c, m): cand.append(c)
	cand.sort_custom(func(a, b) -> bool: return _area(a) < _area(b))
	if cand.size(): sel = prendi(cand[0]); _ridisegna(); return
	if strumento == "palazzi":
		var f = _palazzo_a(m)
		if f: sel = _edificio_di(f); _ridisegna(); return
	if strumento == "strade":
		var f = _strada_a(m)
		if f: sel = _strada_di(f); _ridisegna(); return
	if strumento == "oggetti":  # 0.14.1: pullman, pensilina, cabina, sbarre, fermate: entrano nelle bozze quando si spostano
		var o: Dictionary = G.ogg_mappa_a(m)
		sel = sospesa(o) if o else {}
		if sel.get("annullata") or sel.get("elimina"): sel = {}; avviso("Tocca Applica, poi riprova")
		_ridisegna(); return
	sel = {}; _ridisegna()
## ogni strumento sceglie solo le sue cose
func _di_strumento(c: Dictionary) -> bool:
	var t: String = c.get("tipo", ""); var cosa = c.get("cosa")
	match strumento:
		"oggetti": return t == "oggetto" and not cosa in ["strisce", "stalli"]
		"palazzi": return t in ["edificio", "portico"]
		"strade": return (t == "strada" and c.get("classe") != "steps") or (t == "oggetto" and cosa in ["strisce", "stalli"])
		"verde": return t in ["muro", "area"] or (t == "oggetto" and cosa in ["albero", "cespuglio"])
		"scale": return t == "strada" and c.get("classe") == "steps"
		"porte": return t == "porta"
	return false
func _area(c: Dictionary) -> float:
	var P := _punti(c)
	if P.size() < 3: return 1.0
	var r := Rect2(_v(P[0]), Vector2.ZERO)
	for q in P: r = r.expand(_v(q))
	return r.get_area() + 2
func _palazzo_a(m: Vector2):
	var x := m.x * G.PXM; var y := m.y * G.PXM
	for f in G.bcell(x, y):
		if f.L == 4 and G.pip(f.p, x, y): return f
	return null
func _strada_a(m: Vector2):
	var x := m.x * G.PXM; var y := m.y * G.PXM; var best = null; var bd := INF
	for f in G.ROADS:
		var b: PackedFloat32Array = f.bb
		if x < b[0] or x > b[2] or y < b[1] or y > b[3]: continue
		for i in range(2, f.p.size(), 2):
			var d := G.seg_d2(x, y, f.p[i - 2], f.p[i - 1], f.p[i], f.p[i + 1])
			if d < maxf(f.w / 2, 25.0) ** 2 and d < bd: bd = d; best = f
	return best
## la correzione di un palazzo dei dati (se il gioco ne ha già una, quella): rif col centro, come il web
func _edificio_di(f) -> Dictionary:
	var id: String = G.CORR_IDX.B.get(f.bi, "")
	for c in elementi():
		if id != "" and c.get("id") == id: return prendi(c)
	var P: Array = G._decm(G.grezzo("B", f.bi), 1)
	fai(); var c := {tipo = "edificio", rif = {centro = G._cen(P)}, poligono = P, id = nuovo_id("edificio"), quando = oggi()}
	bozze.append(c); return c
func _strada_di(f) -> Dictionary:
	var id: String = G.CORR_IDX.R.get(f.rdi, "")
	for c in elementi():
		if id != "" and c.get("id") == id: return prendi(c)
	var e: Array = G.grezzo("R", f.rdi); var P: Array = G._decm(e, 4)
	var rif := {a = P[0], b = P[P.size() - 1]}
	if e[2] >= 0: rif.nome = G.D.names[e[2]]
	fai(); var c := {tipo = "strada", rif = rif, punti = P, larghezza = snappedf(f.w / G.PXM, 0.5), id = nuovo_id("strada"), quando = oggi()}
	bozze.append(c); return c
func _posa(m: Vector2) -> void:
	var c := {tipo = "oggetto", pos = [m.x, m.y], angolo = -G.ed_giro}
	if posa.begins_with("pezzo:"): c.cosa = "pezzo"; c.pezzo = posa.substr(6)
	else: c.cosa = posa
	if posa in ["sbarra", "paletti"]: c.fine = [m.x + 4, m.y]; c.angolo = 0.0
	if blocca_nuovi or posa in ["panchina", "fontana", "lampione", "cassonetto"]: c.blocca = true
	nuova(c)
	recenti.erase(posa); recenti.push_front(posa); recenti = recenti.slice(0, 12); G.ls_set("furo_editor_recenti", recenti)
var recenti: Array = []
func _due_punti() -> void:
	var A: Array = tratto[0]; var B: Array = tratto[1]; tratto.clear()
	if _v(A).distance_to(_v(B)) < 0.5: return
	match [strumento, modo]:
		["palazzi", "portico"]: nuova({tipo = "portico", da = A, a = B, dentro = 3.5, fuori = 0.0, passo = 4.0})
		["strade", "strisce"]: nuova({tipo = "oggetto", cosa = "strisce", pos = A, fine = B, larghezza = 3.0})
		["strade", "stalli"]: nuova({tipo = "oggetto", cosa = "stalli", pos = A, fine = B, n = maxi(1, roundi(_v(A).distance_to(_v(B)) / 2.5)), profondita = 5.0})
		["terreno", "rampa"]: _rampa(_v(A), _v(B), pennello.r * 2)
		["scale", ""]:
			var L := _v(A).distance_to(_v(B)); var dh := absf(G.quota(A[0] * G.PXM, A[1] * G.PXM) - G.quota(B[0] * G.PXM, B[1] * G.PXM))
			nuova({tipo = "strada", nuova = 1, classe = "steps", carrabile = false, punti = [A, B], larghezza = 2.5, gradini = maxi(2, roundi(maxf(L / 0.35, dh / 0.17)))})
func fine_tratto() -> void:
	if strumento == "terrazze": te.fine(); _ridisegna(); return
	var P := tratto.duplicate(); tratto.clear()
	match [strumento, modo]:
		["palazzi", "disegna"]:
			if P.size() >= 3: nuova({tipo = "edificio", nuovo = 1, poligono = P, piani = 2})
		["verde", "siepe"]:
			if P.size() >= 2: nuova({tipo = "muro", stile = "siepe", ferma = "tutti", punti = P})
		["verde", "aiuola"]:
			if P.size() >= 3: nuova({tipo = "area", nuova = 1, poligono = P, pavimento = "erba", blocca = true})
		["verde", "prato"]:
			if P.size() >= 3: nuova({tipo = "area", nuova = 1, poligono = P, pavimento = "erba"})
		["strade", "nuova"]:
			if P.size() >= 2: nuova({tipo = "strada", nuova = 1, classe = "residential", punti = P, larghezza = 6.0, carrabile = true})
	_ridisegna()

## porte: le attività con un interno più vicine al punto toccato; poi se ne sceglie una nel pannello
func _porta_qui(m: Vector2) -> void:
	porta_xy = m; scelta_poi.clear()
	var l: Array = []
	for p in G.POIS:
		var d := Vector2(p.x, p.y).distance_to(m * G.PXM)
		if d < 1200: l.append([d, p])
	l.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	for q in l.slice(0, 6): scelta_poi.append(q[1])
	if scelta_poi.is_empty(): avviso("Nessuna attività qui vicino (120 m)")
func collega_porta(p) -> void:
	nuova({tipo = "porta", poi = {nome = p.n, at = [snappedf(p.x / G.PXM, .1), snappedf(p.y / G.PXM, .1)]}, porta = [porta_xy.x, porta_xy.y]})
	scelta_poi.clear()

# ------------------------------------------------------------------ terreno e blocchi (celle da 2 m, come TERR del gioco)
func _cella_k(i: int, j: int) -> String: return str(i) + "," + str(j)
func _corr_unica(id: String, tipo: String) -> Dictionary:
	for b in bozze:
		if b.get("id") == id: return b
	for c in gioco:
		if c.get("id") == id: return prendi(c)
	var c := {id = id, tipo = tipo, cella = 2, celle = {}, quando = oggi()}
	if tipo == "terreno": c.celle3d = {}; c.editor = true
	bozze.append(c); return c
## quota attuale nella cella (gioco: h_at; città 3D: quota vera), con le bozze al posto di quelle già nel mondo
func _h(i: int, j: int, c: Dictionary, tre: bool) -> float:
	var x := (i + .5) * G.TERR_CELL; var y := (j + .5) * G.TERR_CELL; var k := _cella_k(i, j)
	if tre:
		var p := Vector2(x, y) / G.PXM; var h: float = G.quota(x, y) - G._ritocco(x, y) + float(c.celle3d.get(k, 0.0)) * G._scoperto(p, -1.0)
		for s in c.get("strati3d", []): h += float(s.celle3d.get(k, 0.0)) * G._scoperto(p, float(s.ord))
		return h
	return G.h_at(x, y) - float(_ed0.get("celle", {}).get(k, 0.0)) + float(c.get("celle", {}).get(k, 0.0))
## 0.13.8: dove scrive il pennello del 3D. Dopo un piano o una terrazza tolta si apre uno strato nuovo, che vale sopra a loro
func _strato3(c: Dictionary) -> Dictionary:
	var u := 0.0; for e in elementi(): if e.get("tipo") in ["t_piano", "t_naturale"] and not e.get("annullata"): u = maxf(u, float(e.get("ord", 0.0)))
	var S: Array = c.get_or_add("strati3d", []) if u > 0 else c.get("strati3d", [])
	if S.size() and float(S[-1].ord) > u: return S[-1].celle3d
	if u == 0.0: return c.celle3d
	S.append({ord = maxf(te.ora(), u + .01), celle3d = {}}); return S[-1].celle3d
var _spiana := {}
func _pennello(m: Vector2, dt: float) -> void:
	var cs := G.TERR_CELL / G.PXM; var r: float = pennello.r
	var i0 := floori((m.x - r) / cs); var i1 := floori((m.x + r) / cs); var j0 := floori((m.y - r) / cs); var j1 := floori((m.y + r) / cs)
	if strumento == "blocchi":
		var c := _corr_unica("ed-blocchi", "blocchi")
		for i in range(i0, i1 + 1):
			for j in range(j0, j1 + 1):
				if Vector2((i + .5) * cs, (j + .5) * cs).distance_to(m) > r: continue
				if blocco_val == "gomma": c.celle.erase(_cella_k(i, j))
				else: c.celle[_cella_k(i, j)] = blocco_val
		_coll.clear(); sporco = true; _ridisegna(); return
	var c := _corr_unica("ed-terreno", "terreno")
	if modo == "gomma":  # riporta a zero le celle toccate: solo quelle del pennello
		for i in range(i0, i1 + 1): for j in range(j0, j1 + 1):
			if Vector2((i + .5) * cs, (j + .5) * cs).distance_to(m) > r: continue
			for q in [c.celle, c.celle3d] + c.get("strati3d", []).map(func(s) -> Dictionary: return s.celle3d): q.erase(_cella_k(i, j))
		sporco = true; _ridisegna(); return
	var c3 := _strato3(c)
	if _spiana.is_empty() or _spiana.get("t", 0) != _azione_n:
		var ci := floori(m.x / cs); var cj := floori(m.y / cs)
		_spiana = {t = _azione_n, h = _h(ci, cj, c, false), h3 = _h(ci, cj, c, true)}
	for i in range(i0, i1 + 1):
		for j in range(j0, j1 + 1):
			var d := Vector2((i + .5) * cs, (j + .5) * cs).distance_to(m)
			if d > r: continue
			var f := (1.0 - d / r); f = f * f * (3 - 2 * f)  # morbido sul bordo
			var k := _cella_k(i, j)
			for tre in [false, true]:
				var q: Dictionary = c3 if tre else c.celle; var cur := _h(i, j, c, tre); var dv := 0.0
				match modo:
					"alza": dv = float(pennello.forza) * dt * f
					"abbassa": dv = -float(pennello.forza) * dt * f
					"spiana": dv = ((_spiana.h3 if tre else _spiana.h) - cur) * minf(1.0, 4 * dt * f)
					"liscia":
						var med := (_h(i - 1, j, c, tre) + _h(i + 1, j, c, tre) + _h(i, j - 1, c, tre) + _h(i, j + 1, c, tre)) / 4
						dv = (med - cur) * minf(1.0, 4 * dt * f)
				var nv := snappedf(float(q.get(k, 0.0)) + dv, 0.01)
				if absf(nv) < 0.005: q.erase(k)
				else: q[k] = nv
	sporco = true; _ridisegna()
var _azione_n := 0
## rampa da A a B larga w: le celle in mezzo vanno in pendenza dritta tra le due quote (gioco e città 3D)
func _rampa(A: Vector2, B: Vector2, w: float) -> void:
	fai(); var c := _corr_unica("ed-terreno", "terreno"); var c3 := _strato3(c); var cs := G.TERR_CELL / G.PXM
	var L := A.distance_to(B); var u := (B - A) / L; var n := Vector2(-u.y, u.x)
	var r := Rect2(A, Vector2.ZERO).expand(B).grow(w)
	var hA := [_h(floori(A.x / cs), floori(A.y / cs), c, false), _h(floori(A.x / cs), floori(A.y / cs), c, true)]
	var hB := [_h(floori(B.x / cs), floori(B.y / cs), c, false), _h(floori(B.x / cs), floori(B.y / cs), c, true)]
	for i in range(floori(r.position.x / cs), floori(r.end.x / cs) + 1):
		for j in range(floori(r.position.y / cs), floori(r.end.y / cs) + 1):
			var p := Vector2((i + .5) * cs, (j + .5) * cs); var t := (p - A).dot(u) / L; var s := absf((p - A).dot(n))
			if t < 0 or t > 1 or s > w / 2 + cs: continue
			var f := clampf((w / 2 + cs - s) / cs, 0, 1)
			for q in 2:
				var tre := q == 1; var D: Dictionary = c3 if tre else c.celle; var k := _cella_k(i, j)
				var dv: float = (lerpf(hA[q], hB[q], t) - _h(i, j, c, tre)) * f
				var nv := snappedf(float(D.get(k, 0.0)) + dv, 0.01)
				if absf(nv) < 0.005: D.erase(k)
				else: D[k] = nv
	sporco = true; avviso("Rampa da %.1f a %.1f m" % [hA[1], hB[1]]); _ridisegna()

# ------------------------------------------------------------------ mappa delle collisioni (a pezzi: 4 ms a fotogramma)
## rosso: nessuno passa; verde: si cammina; blu: solo pedoni (le auto no); giallo: strada delle auto
func _collisioni_avanza() -> void:
	var a := da_schermo(Vector2.ZERO); var b := da_schermo(Vector2(hud.W, hud.H)); var c2 := da_schermo(Vector2(hud.W, 0)); var d2 := da_schermo(Vector2(0, hud.H))
	var r := Rect2(a, Vector2.ZERO).expand(b).expand(c2).expand(d2)
	var cs := maxf(1.0, ceilf(maxf(r.size.x, r.size.y) / 140.0))
	if cs != _coll_cs: _coll.clear(); _coll_cs = cs
	var t0 := Time.get_ticks_usec(); var nuove := 0
	var bl: Dictionary = _corr_unica_vista("ed-blocchi")
	for j in range(floori(r.position.y / cs), floori(r.end.y / cs) + 1):
		for i in range(floori(r.position.x / cs), floori(r.end.x / cs) + 1):
			var k := Vector2i(i, j)
			if _coll.has(k): continue
			var x := (i + .5) * cs * G.PXM; var y := (j + .5) * cs * G.PXM
			var v = bl.get(_cella_k(floori(x / G.TERR_CELL), floori(y / G.TERR_CELL)))
			var piedi: bool; var auto: bool
			if v != null: piedi = v in ["libero", "auto"]; auto = v in ["libero", "pedoni"]
			else: piedi = not G.solid_at(x, y, false); auto = not G.car_blocked(x, y)
			_coll[k] = Color(.9, .15, .12, .42) if not piedi and not auto else (Color(.2, .45, .95, .38) if piedi and not auto else (Color(.95, .8, .15, .38) if auto and (G.on_drive_road_at(x, y) or not piedi) else Color(.2, .85, .3, .22)))
			nuove += 1
			if nuove % 32 == 0 and Time.get_ticks_usec() - t0 > 4000: _ridisegna(); return
	if nuove: _ridisegna()
func _corr_unica_vista(id: String) -> Dictionary:
	for b in bozze:
		if b.get("id") == id: return b.get("celle", {})
	return {}

# ------------------------------------------------------------------ pacchetto e scambio
## 0.13.6: il codice da mandare a Claude, tutto in un testo: FURO-ED1|versione|data|quante|controllo|dati|FINE. I dati sono lo stato
## completo (correzioni del gioco e bozze insieme), quindi SOSTITUISCE quello che c'è. Lo mette nel gioco tools/prendi_codice.py
func codice() -> String:
	var l: Array = JSON.parse_string(JSON.stringify(G.correzioni_tutte(bozze).filter(func(c) -> bool: return not c.get("annullata", false))))
	var d := Marshalls.raw_to_base64(JSON.stringify({versione = 2, correzioni = l}).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	return "FURO-ED1|%s|%s|%d|%s|%s|FINE" % [Furo.VERSIONE, oggi(), l.size(), d.md5_text().left(12), d]
## {errore} oppure {l = correzioni, completo, nota}; accetta anche il JSON dell'editor vecchio
func leggi_codice(t: String) -> Dictionary:
	var a := t.find("FURO-ED")
	if a >= 0:
		var q := t.substr(a).split("|")
		if q[0] != "FURO-ED1": return {errore = "È di una versione più nuova del gioco"}
		if q.size() < 7 or not q[6].strip_edges().begins_with("FINE"): return {errore = "Il codice è arrivato a metà: manca la fine"}
		var d := q[5]; for k in [" ", "\n", "\r", "\t"]: d = d.replace(k, "")
		if d.md5_text().left(12) != q[4].strip_edges(): return {errore = "Il codice è rotto: il controllo non torna"}
		var j = JSON.parse_string(Marshalls.base64_to_raw(d).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
		if not j is Dictionary or not j.get("correzioni") is Array or j.correzioni.size() != int(q[3]): return {errore = "Il codice è rotto: dentro non ci sono %s modifiche" % q[3]}
		return {l = j.correzioni, completo = true, nota = "Fatto con la %s, il %s: %s modifiche." % [q[1], q[2], q[3]]}
	if t.find("{") < 0: return {errore = "Negli appunti non c'è un codice dell'editor"}
	var j = JSON.parse_string(t); var l = j.get("correzioni") if j is Dictionary else j
	if not l is Array or l.is_empty() or not l.all(func(c) -> bool: return c is Dictionary and c.has("id")): return {errore = "Negli appunti non c'è un codice dell'editor"}
	return {l = l, completo = false, nota = "Formato vecchio, %d correzioni: si aggiungono a quelle di adesso." % l.size()}
func metti_codice(R: Dictionary) -> void:
	fai(); sel = {}; var ids := {}
	if R.completo:
		bozze = []; var g := {}; for c in gioco: g[c.id] = JSON.stringify(c)
		for c in R.l: ids[c.id] = 1; if g.get(c.id) != JSON.stringify(c): bozze.append(c)
		for c in gioco: if not ids.has(c.id): bozze.append({id = c.id, tipo = c.tipo, annullata = true, quando = oggi()})
	else:
		for c in R.l: ids[c.id] = 1
		bozze = bozze.filter(func(b) -> bool: return not ids.has(b.id)) + R.l
	salva(); _ridisegna(); avviso("Fatto: %d modifiche%s" % [bozze.size(), "" if te.solo_terreno() else ". Premi Applica per vedere anche palazzi e strade"])
const FILE_CODICE := "user://furo-modifiche-%s.txt"
func esporta() -> void:
	salva(); var t := codice(); var nome := (FILE_CODICE % oggi()) if not G._prova else "user://prova-furo-modifiche.txt"
	var f := FileAccess.open(nome, FileAccess.WRITE); if f: f.store_string(t); f.close()
	if not G._prova: DisplayServer.clipboard_set(t)  # nelle prove non tocca gli appunti di Gem
	var B: Array = [["Chiudi", func() -> void: dialogo = {}]]
	if OS.get_name() == "Android": B.append(["Condividi file", condividi.bind(nome), true])
	dialogo = {titolo = "Codice copiato negli appunti", righe = ["%d modifiche in tutto, %.1f KB. È lo stato completo." % [int(t.get_slice("|", 3)), t.length() / 1024.0], "Incollalo nella chat con Claude" + (", o mandalo come file." if B.size() > 1 else "."), "Sta anche nel file " + nome.get_file()], bot = B}
	print("Editor: codice di %d caratteri in %s" % [t.length(), ProjectSettings.globalize_path(nome)])
func condividi(nome: String) -> void:
	dialogo = {}; var ok = load("res://scripts/Condividi.gd").file(nome)  # se dentro qualcosa va storto torna null
	print("Editor: condivisione del file ", "aperta" if ok else "non riuscita")
	if not ok: avviso("Qui la condivisione non va: usa il codice negli appunti")
func importa() -> void:
	var R := leggi_codice(DisplayServer.clipboard_get()); var B: Array = [["Annulla", func() -> void: dialogo = {}]]
	if FileAccess.file_exists(G.BOZZE_PRIMA): B.append(["Seduta di prima", func() -> void: dialogo = {titolo = "Tornare alla seduta di prima?", righe = ["Le modifiche tornano com'erano quando hai aperto l'editor l'ultima volta.", "Se ti sbagli: Annulla (↶)."], bot = [["No", func() -> void: dialogo = {}], ["Sì, torna indietro", _seduta_prima, true]]}])
	if R.has("errore"): dialogo = {titolo = "Import: niente da leggere", righe = [R.errore + ".", "Copia il codice intero (da FURO-ED1 fino a FINE) e riprova. Le tue modifiche non sono state toccate."], bot = B}; return
	B.append(["Sostituisci" if R.completo else "Aggiungi", func() -> void: dialogo = {}; metti_codice(R), true])
	dialogo = {titolo = "Mettere queste modifiche?", righe = [R.nota, "Prende il posto di tutte le modifiche di adesso (%d)." % elementi().size() if R.completo else "Quelle con lo stesso nome si sostituiscono.", "Se ti sbagli: Annulla (↶)."], bot = B}
func _seduta_prima() -> void:
	dialogo = {}; var j = JSON.parse_string(FileAccess.get_file_as_string(G.BOZZE_PRIMA))
	if j is Dictionary and j.get("correzioni") is Array: fai(); sel = {}; bozze = j.correzioni; salva(); _ridisegna()
	else: avviso("La copia non si legge")
## finestra con testo e pulsanti sopra a tutto: {titolo, righe, bot = [[testo, funzione, principale?]]}
var dialogo := {}
func _dialogo(W: float, H: float) -> void:
	var w := minf(W - 24, 430.0); var x: Ctx = hud.x; var R: Array = []; x.font("600 13px Rubik")
	for r: String in dialogo.righe:  # a capo a parole
		var l := ""
		for p in r.split(" "):
			if l != "" and hud.tw(l + " " + p, "600 13px Rubik") > w - 32: R.append(l); l = p
			else: l = p if l == "" else l + " " + p
		R.append(l); R.append("")
	var h := 54.0 + R.size() * 14 + 54; hud.hit(Rect2(0, 0, W, H), func(_p) -> void: pass); hud.rr(Rect2(0, 0, W, H), 0, "rgba(0,0,0,.45)")
	var b := Rect2((W - w) / 2, maxf(6, (H - h) / 2), w, h); hud.rr(b, 14, "rgba(14,17,22,.98)", "#f2b632", 2); hud.t(dialogo.titolo, b.position.x + 16, b.position.y + 24, "800 16px Rubik", "#f2b632", 0, 1)
	for k in R.size(): hud.t(R[k], b.position.x + 16, b.position.y + 52 + k * 14, "600 13px Rubik", "#f6f1e4", 0, 1)
	var B: Array = dialogo.bot; var bw := (w - 24 - 8 * (B.size() - 1)) / B.size()
	for k in B.size():
		var q := Rect2(b.position.x + 12 + k * (bw + 8), b.end.y - 52, bw, 44); var on: bool = B[k].size() > 2; hud.rr(q, 10, "#7be38f" if on else "rgba(255,255,255,.14)"); hud.t(B[k][0], q.get_center().x, q.get_center().y, "800 13px Rubik", "#111" if on else "#f6f1e4", 1, 1)
		var fn: Callable = B[k][1]; hud.hit(q, func(_p) -> void: fn.call())

# ------------------------------------------------------------------ disegno: maniglie e pannelli (HUD)
func _ridisegna() -> void: te.cambia(); _ridisegna_solo()
func _ridisegna_solo() -> void:
	if strato: strato.queue_redraw()
func _campo(on: bool, r := Rect2(), scopo := "", testo := "") -> void:
	if on:
		if not campo.visible or campo_scopo != scopo: campo.text = testo; campo_scopo = scopo
		campo.position = r.position; campo.size = r.size
		if not campo.visible: campo.visible = true
	elif campo.visible: campo.release_focus(); campo.visible = false; campo_scopo = ""
var _campo_voluto := false
var menu_ed := false       # ⋯ aperto
var scegli_st := false     # scelta dello strumento aperta
var nudo := false          # nascosto tutto tranne lo strumento in uso
var lato := "d"            # dove stanno i comandi della visuale: "d" o "s"
var arredi := true         # alberi e arredi
var _pal := {terrazze = 1}  # palazzi per strumento: 0 pieni, 1 trasparenti, 2 solo base
func palazzi() -> int: return _pal.get(strumento, 0)
func _palazzi(n: int) -> void: _pal[strumento] = n; _mostra()
func _mostra() -> void:
	if G.c3d: G.c3d.ed_mostra([1.0, .3, 0.0][palazzi()], arredi)
	_ridisegna_solo()
## una maniglia sta dietro a un palazzo o al terreno? Se ne guardano poche a fotogramma
var _cop := {}
func _coperta(k: int, m: Vector2) -> bool:
	if not te.on3d(): return false
	if (Engine.get_process_frames() + k) % 8 == 0 or not _cop.has(k): _cop[k] = G.c3d.coperto(G.c3d._pp(m.x * G.PXM, m.y * G.PXM, .3), Vector3.INF, palazzi() > 0)
	return _cop[k]
func disegna() -> void:
	var W: float = hud.W; var H: float = hud.H; var ins: Vector4 = hud.ins
	_campo_voluto = false
	var x: Ctx = hud.x
	# tratto in corso e pennello
	if tratto.size():
		x.stroke_style = "#ffd34d"; x.line_width = 3; x.begin_path()
		for i in tratto.size():
			var s := a_schermo(_v(tratto[i]))
			if i: x.line_to(s.x, s.y)
			else: x.move_to(s.x, s.y)
		x.stroke()
		for q in tratto: var s := a_schermo(_v(q)); x.fill_style = "#ffd34d"; x.circle(s.x, s.y, 6)
	if (strumento == "terreno" and modo != "rampa") or strumento == "blocchi":
		var cpos: Vector2 = dita.values()[0] if dita.size() == 1 else hud.get_local_mouse_position()
		var m := da_schermo(cpos); x.stroke_style = "rgba(255,255,255,.9)"; x.line_width = 2; x.begin_path()
		for k in 33:
			var s := a_schermo(m + Vector2(pennello.r, 0).rotated(k * TAU / 32))
			if k: x.line_to(s.x, s.y)
			else: x.move_to(s.x, s.y)
		x.stroke()
	if strumento in ["terreno", "terrazze"]: te.velo_agg(); te.velo_scritte()
	# maniglie
	if sel:
		var hh := _maniglie(sel); var ss := hh.map(func(h) -> Vector2: return a_schermo(h[1]))
		for k in hh.size():
			var h: Array = hh[k]; var s: Vector2 = ss[k]; var vic := 99.0; for o: Vector2 in ss: if o != s: vic = minf(vic, o.distance_to(s))
			var r := (7.0 if h[0] >= 1000 else 9.0) * (1.35 if hud.touch and strumento == "terrazze" and vic >= 26 else 1.0)
			r = minf(r, clampf(vic * .38, 3.5, 13.0))  # punti fitti: cerchi piccoli, così si vede la linea gialla (si toccano uguale)
			x.global_alpha = .5 if _coperta(k, h[1]) else 1.0  # dietro a qualcosa: più tenue, mai invisibile
			x.fill_style = "#000"; x.circle(s.x, s.y, r + 2)
			x.fill_style = "#7be38f" if h[0] >= 1000 else ("#5fb7c9" if h[0] < 0 else ("#ff4a3d" if h[0] == sel_v else "#fff"))
			x.circle(s.x, s.y, r)
			if h[0] >= 1000 and r > 5.5: hud.t("+", s.x, s.y, "900 12px Rubik", "#111", 1, 1)
		x.global_alpha = 1.0
	if G.vista3d.has_area():  # mirino: il centro dello schermo, attorno a cui gira la visuale
		var c := Vector2(W, H) / 2
		for q in [["rgba(0,0,0,.6)", 4.0], ["#fff", 1.6]]:
			x.stroke_style = q[0]; x.line_width = q[1]; x.begin_path()
			for u in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]: x.move_to(c.x + u.x * 5, c.y + u.y * 5); x.line_to(c.x + u.x * 13, c.y + u.y * 13)
			x.stroke()
	# 0.13.7: una fila sola in alto, visuale in una colonna accanto al pollice, in basso lo strumento coi suoi modi. Caselle da 44
	var b44 := func(r: Rect2, lab: String, sotto: String, fn: Callable, on := false, col := "rgba(16,19,24,.86)") -> void:
		hud.rr(r.grow_individual(-1, -1, -1, -1), 11, "#f2b632" if on else col, "rgba(255,255,255,.2)"); var ink := "#111" if on or col == "#7be38f" else "#f6f1e4"; var f := (19 if lab.length() < 3 else 13)
		while f > 9 and hud.tw(lab, "700 %dpx Rubik" % f) > r.size.x - 8: f -= 1
		hud.t(lab, r.get_center().x, r.get_center().y - (6 if sotto != "" else 0), "700 %dpx Rubik" % f, ink, 1, 1)
		if sotto != "": hud.t(sotto, r.get_center().x, r.end.y - 9, "700 9px Rubik", ink, 1, 1)
		hud.hit(r, func(_p) -> void: fn.call())
	const L := 44.0
	var y0: float = ins.y + 3; _sotto_barra = 50.0
	if not nudo:
		var voci := [["✕ Chiudi", chiudi, 74.0, false], ["↶", annulla, 48.0, false], ["↷", rifai, 48.0, false], ["Salva", salva, 60.0, sporco], ["▶ Prova qui", applica.bind(true), 100.0, false], ["⋯", func() -> void: menu_ed = not menu_ed; scegli_st = false, 48.0, menu_ed]]
		var tot := 0.0; for v in voci: tot += v[2] + 3
		var kx := minf(1.0, (W - ins.x - ins.z - 8) / tot); var px: float = ins.x + 4
		for v in voci: b44.call(Rect2(px, y0, v[2] * kx, L), v[0], "", v[1], v[3]); px += (v[2] + 3) * kx
	# strumento e modi, in basso
	var voci: Array = []
	if strumento == "oggetti":
		voci.append(["▦ Catalogo", func() -> void: catalogo = not catalogo, catalogo]); voci.append(["Blocca nuovi: " + ("sì" if blocca_nuovi else "no"), func() -> void: blocca_nuovi = not blocca_nuovi, blocca_nuovi])
		if posa != "": voci.append(["✕ " + _nome_posa(posa), func() -> void: posa = "", true])
	else:
		for m in MODI[strumento]: var mm: String = m[0]; voci.append([m[1], scegli_modo.bind(mm), modo == mm])
	if strumento in ["terreno", "blocchi"]:
		voci.append(["Raggio −", func() -> void: pennello.r = maxf(1.0, pennello.r - 1), false]); voci.append(["Raggio + (%.0f m)" % pennello.r, func() -> void: pennello.r = minf(30.0, pennello.r + 1), false])
		if strumento == "terreno" and modo != "rampa": voci.append(["Forza −", func() -> void: pennello.forza = maxf(0.1, pennello.forza - 0.2), false]); voci.append(["Forza + (%.1f)" % pennello.forza, func() -> void: pennello.forza = minf(5.0, pennello.forza + 0.2), false])
	if strumento == "terrazze" and modo == "piano" and sel.is_empty(): voci.append(["▱ Usa la forma della piazza", func() -> void: te.forma_area = not te.forma_area; avviso("Tocca la piazza o il parcheggio") if te.forma_area else null, te.forma_area])
	if tratto.size() and modo in ["disegna", "siepe", "aiuola", "prato", "nuova", "piano", "pendenza", "muro", "naturale"]:
		voci = [["✓ Fine (%d %s)" % [tratto.size(), "punto" if tratto.size() == 1 else "punti"], fine_tratto, true], ["Togli l'ultimo", func() -> void: tratto.pop_back(), false], ["✕ Lascia perdere", func() -> void: tratto.clear(), false]]
	var tw_ := 0.0 if nudo else 64.0; var sx: float = ins.x + 4 + tw_; var largo: float = W - ins.z - 4 - sx
	var col_n := mini(voci.size(), maxi(1, int(largo / (74.0 if W < H else 92.0)))); var file_n := ceili(voci.size() / float(col_n)); var by: float = H - ins.w - 3 - file_n * (L + 2)
	for k in voci.size(): b44.call(Rect2(sx + (k % col_n) * largo / col_n + 1, by + (k / col_n) * (L + 2), largo / col_n - 2, L), voci[k][0], "", voci[k][1], false, "#7be38f" if voci[k][2] else "rgba(16,19,24,.88)")
	if not nudo:
		var sr: Array = STRUMENTI.filter(func(s) -> bool: return s[0] == strumento)[0]; b44.call(Rect2(ins.x + 4, by, tw_ - 2, file_n * (L + 2) - 2), sr[1], sr[2] + " ▴", func() -> void: scegli_st = not scegli_st; menu_ed = false, true)
	var my := by - 4
	# visuale: due colonne accanto al pollice (tre in orizzontale), a destra o a sinistra
	var pannello_su: bool = (sel and strumento == "terrazze") or sel or scelta_poi.size() or (catalogo and strumento == "oggetti")
	var pr := _pannello(W, H, ins, my, INF) if pannello_su else Rect2()
	var V: Array = [["⟲", "gira", _p_sin, false], ["⟳", "gira", _p_des, false], ["▲", "inclina", _p_su, false], ["▼", "inclina", _p_giu, false], ["⌂", "dall'alto", dall_alto, false], ["N", "nord su", nord, false],
		["+", "vicino", _p_piu, false], ["−", "lontano", _p_meno, false], ["🏠", ["pieni", "traspar.", "solo base"][palazzi()], func() -> void: _palazzi(posmod(palazzi() + 1, 3)), palazzi() > 0], ["🌳", "alberi sì" if arredi else "alberi no", func() -> void: arredi = not arredi; _mostra(), not arredi],
		["👁", "nascondi", func() -> void: nudo = true; menu_ed = false; scegli_st = false, false], ["⇄", "sposta", func() -> void: lato = "s" if lato == "d" else "d"; G.ls_set("furo_editor_lato", lato), false]]
	if sel: V = [["⌖", "attorno", gira_attorno, true], ["✕", "lascia", func() -> void: sel = {}; sel_v = -1; _ridisegna(), false]] + V
	if nudo: V = [["👁", "mostra", func() -> void: nudo = false, true]] + ([["⌖", "attorno", gira_attorno, true]] if sel else [])
	var giu: float = pr.position.y - 4 if pannello_su and H >= W else my; var alto_v: float = giu - (ins.y + _sotto_barra + (30 if H >= W else 0))
	var rn := clampi(int(alto_v / (L + 2)), 1, 7); var cn := ceili(V.size() / float(rn)); if cn < 2 and not nudo: cn = 2
	rn = ceili(V.size() / float(cn)); var sin_ := lato == "s" or (pannello_su and W > H)  # in orizzontale col pannello aperto a destra vanno a sinistra: il centro resta libero
	var vx: float = ins.x + 4 if sin_ else W - ins.z - 4 - cn * (L + 2); var vy := giu - rn * (L + 2)
	for k in V.size(): b44.call(Rect2(vx + (k % cn) * (L + 2), vy + (k / cn) * (L + 2), L, L), V[k][0], V[k][1], V[k][2], V[k][3])
	if te.avvisi.size() and not nudo: b44.call(Rect2(ins.x + 4 if not sin_ else W - ins.z - (68 if not pannello_su or H >= W else pr.size.x + 72), ins.y + _sotto_barra + 32, 60, L), "⚠ %d" % te.avvisi.size(), "avvisi", te.vai_avviso, true)
	# pannelli: catalogo, proprietà, scelta dell'attività della porta
	if catalogo and strumento == "oggetti": _catalogo(W, H, ins, my)
	elif sel and strumento == "terrazze": te.pannello(W, H, ins, my)
	elif sel: _proprieta(W, H, ins, my)
	elif scelta_poi.size(): _scelta_porta(W, H, ins, my)
	if collisioni and not (sel or catalogo):  # legenda
		var lx := W - ins.z - 128; var ly := ins.y + _sotto_barra
		hud.rr(Rect2(lx, ly, 122, 92), 10, "rgba(12,14,18,.88)")
		for k in 4:
			var q: Array = [["rgba(230,38,31,.9)", "Nessuno passa"], ["rgba(51,115,242,.9)", "Solo a piedi"], ["rgba(242,204,38,.9)", "Auto"], ["rgba(51,217,77,.9)", "Tutti"]][k]
			hud.rr(Rect2(lx + 8, ly + 9 + k * 20, 14, 14), 3, q[0]); hud.t(q[1], lx + 28, ly + 16 + k * 20, "700 12px Rubik", "#f6f1e4", 0, 1)
	var cx: float = te.pan.position.x / 2 if sel and strumento == "terrazze" and W > H and te.pan.position.x > W / 2 else W / 2  # le scritte in alto non vanno sopra il pannello
	if t_msg > 0 and messaggio != "":
		var w: float = hud.tw(messaggio, "700 14px Rubik") + 28; var r := Rect2(maxf(6, cx - w / 2), ins.y + _sotto_barra + 32, w, 34)
		hud.rr(r, 10, "rgba(16,19,24,.92)", "#f2b632"); hud.t(messaggio, r.get_center().x, r.get_center().y, "700 14px Rubik", "#f6f1e4", 1, 1)
	if strumento in ["terrazze", "terreno", "scale"]:
		var s: String = te.lettura() if strumento == "terrazze" or te.letto else ""
		if strumento == "terrazze" and not te.on3d(): s = "Accendi la città 3D (Impostazioni → Grafica): in 2D i muri non si vedono"
		if te.prendi != "": s = "Tocca il punto da cui prendere la quota"
		if s != "": var w: float = minf(hud.tw(s, "700 12px Rubik") + 20, W - 20); var r := Rect2(maxf(6, cx - w / 2), ins.y + _sotto_barra + 2, w, 26); hud.rr(r, 9, "rgba(16,19,24,.8)"); hud.t(s, r.get_center().x, r.get_center().y, "700 %dpx Rubik" % (12 if w < W - 21 else 10), "#f6f1e4", 1, 1)
	if te.num: te.finestra_num(W, ins)
	if scegli_st or menu_ed:  # scelta dello strumento, o il resto dei comandi (⋯)
		var Q: Array = STRUMENTI.map(func(s) -> Array: return [s[1], s[2], func() -> void: scegli_strumento(s[0]), strumento == s[0]]) if scegli_st else [["Applica", "rifà la mappa", applica.bind(false), false], ["Altezze", "a colori", func() -> void: te.altezze = not te.altezze; te._alt.clear(); _ridisegna_solo(), te.altezze],
			["Griglia", "di un metro", func() -> void: griglia = not griglia; _ridisegna(), griglia], ["Collisioni", "chi passa", func() -> void: collisioni = not collisioni; _ridisegna(), collisioni], ["⬇ Pacchetto", "da mandare", esporta, false], ["⬆ Import", "incolla codice", importa, false],
			["◎ Vai da te", "personaggio", al_giocatore, false], ["? Aiuto", "istruzioni", te.aiuto, false]] + ([["Da parte", "%d modifiche" % da_parte().size(), chiedi_da_parte, true]] if da_parte().size() else [])
		var cn2 := 3 if scegli_st else 2; var cw := 86.0 if scegli_st else 118.0; var fn2 := ceili(Q.size() / float(cn2)); var d := Vector2(cw * cn2 + 12, fn2 * 54 + (10 if scegli_st else 30))
		var p := Rect2(Vector2(ins.x + 4, by - d.y - 4), d) if scegli_st else Rect2(Vector2(clampf(330 - d.x, ins.x + 4, W - d.x - 4), ins.y + _sotto_barra), d)
		hud.hit(Rect2(0, 0, W, H), func(_p) -> void: scegli_st = false; menu_ed = false); hud.rr(p, 14, "rgba(12,14,18,.97)", "#f2b632", 1.5); hud.hit(p, func(_p) -> void: pass)
		for k in Q.size():
			var fq: Callable = Q[k][2]; b44.call(Rect2(p.position.x + 6 + (k % cn2) * cw, p.position.y + 5 + (k / cn2) * 54, cw - 2, 52), Q[k][0], Q[k][1], func() -> void: scegli_st = false; menu_ed = false; fq.call(), Q[k][3], "rgba(255,255,255,.1)")
		if menu_ed: hud.t("FURO v" + Furo.VERSIONE, p.get_center().x, p.end.y - 12, "600 10px Rubik", "rgba(255,255,255,.5)", 1, 1)
	if dialogo: _dialogo(W, H)
	if not _campo_voluto: _campo(false)
	hud.hit(Rect2(0, 0, 0, 0), func(_p) -> void: pass)
func _p_su() -> void: premi(inclina_di.bind(15.0), func(dt: float) -> void: inclina(45 * dt))
func _p_giu() -> void: premi(inclina_di.bind(-15.0), func(dt: float) -> void: inclina(-45 * dt))
func _p_sin() -> void: premi(gira_di.bind(-1), func(dt: float) -> void: gira(-1.3 * dt))
func _p_des() -> void: premi(gira_di.bind(1), func(dt: float) -> void: gira(1.3 * dt))
func _p_piu() -> void: premi(zoom.bind(1.25), func(dt: float) -> void: zoom(exp(1.4 * dt)))
func _p_meno() -> void: premi(zoom.bind(1 / 1.25), func(dt: float) -> void: zoom(exp(-1.4 * dt)))
func _nome_posa(p: String) -> String: return p.substr(6).get_slice("/", 1).replace("_", " ") if p.begins_with("pezzo:") else p

## pannello a destra (orizzontale) o in basso (verticale). In verticale resta sempre sotto il centro dello schermo, dove sta il perno
func _pannello(W: float, H: float, ins: Vector4, fondo: float, alto := 300.0) -> Rect2:
	var t := ins.y + (4.0 if nudo else _sotto_barra)
	if W > H: var w := clampf(W * .34, 250, 320); return Rect2(W - ins.z - w - 4, t, w, fondo - t - 2)
	alto = minf(alto, fondo - H / 2 - 26); return Rect2(ins.x + 4, fondo - alto, W - ins.x - ins.z - 8, alto)
## 0.13.7: quello che si modifica non resta sotto il pannello o sotto i pulsanti: se ci finisce, la mappa si sposta da sola
func _scopri(m: Vector2, r: Rect2, W: float, H: float) -> void:
	var su: float = _sotto_barra + 34; var lib := Rect2(150, su, r.position.x - 174, H - su - 60) if W > H else Rect2(24 if lato == "d" else 106, su, W - 130, r.position.y - su - 24)
	var P: Array = [m] if sel_v >= 0 else _punti(sel).map(func(p) -> Vector2: return _v(p)); if P.is_empty(): P = [m]
	var bb := Rect2(a_schermo(P[0]), Vector2.ZERO); for p in P: bb = bb.expand(a_schermo(p))
	if lib.encloses(bb.grow(12)) or (lib.has_point(a_schermo(m)) and (bb.size.x > lib.size.x - 24 or bb.size.y > lib.size.y - 24)): return
	var q := da_schermo(bb.get_center()) if bb.size.x < lib.size.x and bb.size.y < lib.size.y else m  # tutto l'oggetto in mezzo allo spazio libero; se non ci sta, il suo centro
	var c := da_schermo(lib.get_center())
	if q.is_finite() and c.is_finite(): guarda(Vector2(G.cam_x, G.cam_y) / G.PXM + (q - c).limit_length(minf(lib.size.x, lib.size.y) / maxf(metri_px(), .01)))  # molto inclinata lo spazio libero è lontanissimo
	else: guarda(m)
func _catalogo(W: float, H: float, ins: Vector4, fondo: float) -> void:
	var r := _pannello(W, H, ins, fondo, 330); if W > H: r = Rect2(W - ins.z - minf(360.0, W * .42) - 6, r.position.y, minf(360.0, W * .42), r.size.y)
	hud.rr(r, 12, "rgba(12,14,18,.94)", "rgba(255,255,255,.18)")
	hud.hit(r, func(_p) -> void: pass)
	var kx := r.position.x + 8; var ky := r.position.y + 8
	for k in [["recenti", "Recenti"], ["arredi", "Arredi"], ["natura", "Natura"], ["borgo", "Borgo"], ["citta", "Città"]]:
		var w: float = (r.size.x - 16) / 5 - 4; var b := Rect2(kx, ky, w, 44); var on: bool = cat_kit == k[0]
		hud.rr(b, 8, "#f2b632" if on else "rgba(255,255,255,.08)"); hud.t(k[1], b.get_center().x, b.get_center().y, "700 12px Rubik", "#111" if on else "#f6f1e4", 1, 1)
		var kk: String = k[0]; hud.hit(b, func(_p) -> void: cat_kit = kk; hud.scroll["ed_cat"] = 0.0); kx += w + 4
	ky += 48
	_campo_voluto = true; _campo(true, Rect2(r.position.x + 8, ky, r.size.x - 16, 32), "cerca", cerca)
	campo.placeholder_text = "🔍 Cerca (es. panchina, barrel, fence)"
	ky += 38
	var lista: Array = []
	if cerca != "":
		for a in ARREDI: if cerca in a: lista.append(a)
		for k in G.PEZZI: if cerca in k.to_lower(): lista.append("pezzo:" + k)
	elif cat_kit == "recenti": lista = recenti
	elif cat_kit == "arredi": lista = ARREDI
	else:
		for k in G.PEZZI: if G.PEZZI[k].kit == cat_kit: lista.append("pezzo:" + k)
	var area := Rect2(r.position.x + 4, ky, r.size.x - 8, r.end.y - ky - 6)
	var cw := 78.0; var cols := maxi(1, int(area.size.x / cw)); cw = area.size.x / cols
	var sc: float = clampf(hud.scroll.get("ed_cat", 0.0), 0, maxf(0, ceilf(lista.size() / float(cols)) * 92 - area.size.y)); hud.scroll["ed_cat"] = sc
	hud.hits.append([area, func(_p) -> void: pass, "ed_cat"])
	var x: Ctx = hud.x; x.save(); x.begin_path(); x.rect(area.position.x, area.position.y, area.size.x, area.size.y); x.clip()
	for i in lista.size():
		var cx := area.position.x + (i % cols) * cw; var cy := area.position.y + (i / cols) * 92 - sc
		if cy > area.end.y or cy + 92 < area.position.y: continue
		var it: String = lista[i]; var b := Rect2(cx + 3, cy + 3, cw - 6, 86)
		hud.rr(b, 8, "#f2b632" if posa == it else "rgba(255,255,255,.06)")
		if b.end.y > area.end.y + 40 or b.position.y < area.position.y - 40: continue  # le scritte non si ritagliano: a metà fuori non si disegna
		if it.begins_with("pezzo:"):
			var tex = _miniatura(it.substr(6))
			if tex: x.draw_image(tex, b.get_center().x - 30, b.position.y + 4, 60, 60)
		else: hud.t(ICONE.get(it, "•"), b.get_center().x, b.position.y + 34, "30px Rubik", "#fff", 1, 1)
		if b.end.y - 4 < area.end.y: hud.t(_nome_posa(it).left(13), b.get_center().x, b.end.y - 10, "600 10px Rubik", "#111" if posa == it else "#f6f1e4", 1, 1)
		if b.intersects(area): hud.hit(b.intersection(area), func(_p) -> void: posa = it; catalogo = false; avviso("Tocca dove metterlo"))
	x.restore()
func _miniatura(k: String):
	if not _mini.has(k): var f: String = G.PEZZI.get(k, {}).get("mini", ""); _mini[k] = load(f) if f != "" and ResourceLoader.exists(f) else null
	return _mini[k]

func _proprieta(W: float, H: float, ins: Vector4, fondo: float) -> void:
	var c := sel; var righe: Array = []
	var riga := func(lab: String, meno: Callable, piu: Callable) -> void: righe.append([lab, meno, piu])
	var bot := func(lab: String, fn: Callable) -> void: righe.append([lab, fn])
	var tipo: String = c.get("tipo", "")
	var titolo: String = {oggetto = "Oggetto: " + _nome_posa(("pezzo:" + str(c.get("pezzo"))) if c.get("cosa") == "pezzo" else str(c.get("cosa"))), edificio = "Palazzo", strada = "Scala" if c.get("classe") == "steps" else "Strada",
		muro = "Siepe" if c.get("stile") == "siepe" else "Muro", area = "Aiuola" if c.get("blocca") else "Prato / area", porta = "Porta: " + str(c.get("poi", {}).get("nome", "")), portico = "Portico"}.get(tipo, tipo)
	var cen := _centro(c)
	var passo := 1.0 if griglia else 0.5
	riga.call("X %.1f m" % cen.x, func() -> void: fai(); _trasla(c, Vector2(-passo, 0)), func() -> void: fai(); _trasla(c, Vector2(passo, 0)))
	riga.call("Y %.1f m" % cen.y, func() -> void: fai(); _trasla(c, Vector2(0, -passo)), func() -> void: fai(); _trasla(c, Vector2(0, passo)))
	var mappa: bool = c.get("cosa") == "mappa"
	if mappa: titolo = str(c.get("nome", "Oggetto")).capitalize()
	if tipo == "oggetto" and not c.get("fine"):
		riga.call("Rotazione %d°" % roundi(rad_to_deg(float(c.get("angolo", 0)))), func() -> void: fai(); c.angolo = float(c.get("angolo", 0)) - PI / 12, func() -> void: fai(); c.angolo = float(c.get("angolo", 0)) + PI / 12)
		if not mappa and c.get("cosa") != "cabina": riga.call("Scala %.2f" % float(c.get("scala", 1.0)), func() -> void: fai(); c.scala = maxf(0.2, float(c.get("scala", 1.0)) - 0.1), func() -> void: fai(); c.scala = minf(5.0, float(c.get("scala", 1.0)) + 0.1))
	if tipo in ["oggetto", "area"] and not c.get("cosa") in ["strisce", "stalli", "mappa", "cabina"]:
		bot.call("Blocca chi passa: " + ("sì" if c.get("blocca") else "no"), func() -> void: fai(); c.blocca = not c.get("blocca", false))
	if c.get("cosa") == "stalli": riga.call("Stalli %d" % int(c.get("n", 1)), func() -> void: fai(); c.n = maxi(1, int(c.get("n", 1)) - 1), func() -> void: fai(); c.n = int(c.get("n", 1)) + 1)
	if c.get("cosa") == "strisce": riga.call("Larghezza %.1f m" % float(c.get("larghezza", 3)), func() -> void: fai(); c.larghezza = maxf(1.0, float(c.get("larghezza", 3)) - .5), func() -> void: fai(); c.larghezza = float(c.get("larghezza", 3)) + .5)
	if tipo == "edificio":
		riga.call("Piani %s" % (str(int(c.piani)) if c.get("piani") else "auto"), func() -> void: fai(); c.piani = maxi(1, int(c.get("piani", 3)) - 1), func() -> void: fai(); c.piani = mini(12, int(c.get("piani", 1)) + 1))
		riga.call("Tetto: " + (str(c.get("tetto")) if c.get("tetto") else "auto"), func() -> void: fai(); c.tetto = _ciclo(TETTI, c.get("tetto", ""), -1), func() -> void: fai(); c.tetto = _ciclo(TETTI, c.get("tetto", ""), 1))
		riga.call("Intonaco " + (str(INTONACI.find(c.get("intonaco", "")))  if c.get("intonaco") else "auto"), func() -> void: fai(); c.intonaco = _ciclo(INTONACI, c.get("intonaco", ""), -1), func() -> void: fai(); c.intonaco = _ciclo(INTONACI, c.get("intonaco", ""), 1))
		riga.call("Persiane " + PERSIANE[int(c.get("persiane", 0))], func() -> void: fai(); c.persiane = posmod(int(c.get("persiane", 0)) - 1, 6), func() -> void: fai(); c.persiane = posmod(int(c.get("persiane", 0)) + 1, 6))
		if sel_v >= 0: bot.call("Togli il vertice %d" % sel_v, togli_vertice)
	if tipo == "strada":
		riga.call("Larghezza %.1f m" % float(c.get("larghezza", 6)), func() -> void: fai(); c.larghezza = maxf(1.0, float(c.get("larghezza", 6)) - .5), func() -> void: fai(); c.larghezza = float(c.get("larghezza", 6)) + .5)
		if c.get("classe") == "steps": riga.call("Gradini %d" % int(c.get("gradini", 10)), func() -> void: fai(); c.gradini = maxi(2, int(c.get("gradini", 10)) - 1), func() -> void: fai(); c.gradini = int(c.get("gradini", 10)) + 1)
		else:
			riga.call("Marciapiedi %.1f m" % float(c.get("marciapiedi", 1.1)), func() -> void: fai(); c.marciapiedi = maxf(0.0, float(c.get("marciapiedi", 1.1)) - .25), func() -> void: fai(); c.marciapiedi = float(c.get("marciapiedi", 1.1)) + .25)
			bot.call("Auto: " + ("sì" if c.get("carrabile", true) else "no"), func() -> void: fai(); c.carrabile = not c.get("carrabile", true))
		if sel_v >= 0: bot.call("Togli il vertice %d" % sel_v, togli_vertice)
	if tipo == "muro":
		bot.call("Ferma: " + str(c.get("ferma", "tutti")), func() -> void: fai(); c.ferma = _ciclo(["tutti", "auto", "pedoni"], c.get("ferma", "tutti"), 1))
		if sel_v >= 0: bot.call("Togli il vertice %d" % sel_v, togli_vertice)
	if tipo == "area" and sel_v >= 0: bot.call("Togli il vertice %d" % sel_v, togli_vertice)
	if tipo == "portico":
		riga.call("Dentro %.1f m" % float(c.get("dentro", 3.5)), func() -> void: fai(); c.dentro = maxf(1.0, float(c.get("dentro", 3.5)) - .5), func() -> void: fai(); c.dentro = float(c.get("dentro", 3.5)) + .5)
		var ter: bool = c.get("sopra") == "terrazza"
		bot.call("Sopra: " + ("terrazza" if ter else "palazzo"), func() -> void:
			fai(); c.sopra = "palazzo" if ter else "terrazza"
			if not ter: c.fuori = maxf(4.0, float(c.get("fuori", 0.0))))
	if tipo in ["oggetto", "muro", "area", "portico"] and not mappa: bot.call("Duplica", func() -> void: duplica(c))
	if not c.get("_sosp"): bot.call("Rimetti al suo posto" if mappa else "Elimina", func() -> void: elimina(c))
	bot.call("Nota" + (" ✓" if c.get("commento") else ""), func() -> void: te.num = {nome = "Nota (per Claude)", v = str(c.get("commento", "")), testo = true, metti = func(t: String) -> void: fai(); c.commento = t})
	var R: Array = []  # i pulsanti semplici vanno a due per riga
	for q in righe:
		if q.size() == 3: R.append({pm = q})
		elif R.size() and R[-1].has("bot") and R[-1].bot.size() < 2: R[-1].bot.append(q)
		else: R.append({bot = [q]})
	te.pannello_di(titolo, R, W, H, ins, fondo)
func _ciclo(l: Array, v, d: int): return l[posmod(l.find(v) + d, l.size())]
func _centro(c: Dictionary) -> Vector2:
	if c.get("pos"): return _v(c.pos)
	if c.get("porta"): return _v(c.porta)
	if c.get("da"): return (_v(c.da) + _v(c.a)) / 2
	var P := _punti(c); var s := Vector2.ZERO
	for q in P: s += _v(q)
	return s / maxf(1, P.size())
func _scelta_porta(W: float, H: float, ins: Vector4, fondo: float) -> void:
	var r := _pannello(W, H, ins, fondo, 44.0 + scelta_poi.size() * 46)
	hud.rr(r, 12, "rgba(12,14,18,.94)", "rgba(255,255,255,.18)"); hud.hit(r, func(_p) -> void: pass)
	hud.t("Collega la porta a…", r.position.x + 10, r.position.y + 18, "800 14px Rubik", "#f2b632", 0, 1)
	var yy := r.position.y + 36
	for p in scelta_poi:
		var b := Rect2(r.position.x + 8, yy, r.size.x - 16, 44); hud.rr(b, 8, "rgba(255,255,255,.1)")
		hud.t(str(p.n).left(28), b.get_center().x, b.get_center().y, "700 13px Rubik", "#f6f1e4", 1, 1); hud.hit(b, func(_p) -> void: collega_porta(p)); yy += 46

# ------------------------------------------------------------------ strato nel mondo 2D: le forme delle correzioni (anche sul suolo 3D)
class Strato extends Node2D:
	var ed
	func _draw() -> void:
		var M: float = G.PXM
		if ed.palazzi() > 0 and ed.te.on3d():  # 0.13.7: la pianta dei palazzi trasparenti o spariti
			var base: bool = ed.palazzi() == 2
			for b in G.c3d.blocchi.values():
				for e in b.edif:
					var P := PackedVector2Array(); for v: Vector2 in e[1]: P.append((v + G.c3d.O) * M)
					if P.size() < 3: continue
					if base and not Geometry2D.triangulate_polygon(P).is_empty(): draw_colored_polygon(P, Color(.27, .22, .19, .72))
					P.append(P[0]); draw_polyline(P, Color(.98, .9, .72, .9) if base else Color(.12, .1, .09, .7), 2.5)
		if ed.collisioni or ed.strumento == "blocchi":
			var cs: float = ed._coll_cs * M
			for k: Vector2i in ed._coll: draw_rect(Rect2(k.x * cs, k.y * cs, cs, cs), ed._coll[k])
		if ed.griglia:
			var c := Vector2(G.cam_x, G.cam_y); var R := 600.0
			for i in range(-60, 61):
				var g := Color(1, 1, 1, .25 if i % 5 == 0 else .1)
				var x0 := snappedf(c.x, M) + i * M; var y0 := snappedf(c.y, M) + i * M
				draw_line(Vector2(x0, c.y - R), Vector2(x0, c.y + R), g, 1); draw_line(Vector2(c.x - R, y0), Vector2(c.x + R, y0), g, 1)
		if ed.strumento == "terrazze" or ed.te.altezze: ed.te.disegna(self)
		if ed.strumento in ["terreno", "terrazze"]:
			ed.te.velo_agg()
			for q in ed.te.velo: draw_rect(q[0], Color(1, .5, .2, clampf(absf(q[1]) / 6 + .1, 0, .4)) if q[1] > 0 else Color(.2, .5, 1, clampf(absf(q[1]) / 6 + .1, 0, .4)))
		for c in ed.elementi():
			var mia: bool = c in ed.bozze; var scelta: bool = c == ed.sel
			var col := Color("#ffd34d") if scelta else (Color("#ff9d3d") if mia else Color(1, 1, 1, .55))
			if c.get("elimina") or c.get("annullata"): col = Color(1, .3, .25, .8)
			var P: Array = ed._punti(c).map(func(q) -> Vector2: return Vector2(q[0], q[1]) * M)
			if ed.te.e_mia(c):
				if ed.strumento == "terrazze" and not c.get("annullata"): ed.te.forma(self, c, col, scelta)
				continue
			match c.get("tipo"):
				"terreno": pass  # il velo del pennello è qui sotto
				"blocchi":
					var cs: float = G.TERR_CELL
					for k in c.get("celle", {}):
						var ij: PackedStringArray = k.split(","); draw_rect(Rect2(float(ij[0]) * cs, float(ij[1]) * cs, cs, cs), ed.COL.get(c.celle[k], Color.WHITE))
				"oggetto":
					if c.get("fine"):
						draw_line(Vector2(c.pos[0], c.pos[1]) * M, Vector2(c.fine[0], c.fine[1]) * M, col, 4)
					else:
						var mi: Vector2 = (G.misure_ogg(c) * M).max(Vector2(2, 2))
						draw_set_transform(Vector2(c.pos[0], c.pos[1]) * M, float(c.get("angolo", 0)))
						if mia: draw_rect(Rect2(-mi, 2 * mi), Color(col, .25))
						draw_rect(Rect2(-mi, 2 * mi), col, false, 2.5); draw_line(Vector2.ZERO, Vector2(mi.x + 6, 0), col, 2)
						draw_set_transform(Vector2.ZERO)
				"porta":
					var p := Vector2(c.porta[0], c.porta[1]) * M; draw_circle(p, 9, Color(0, 0, 0, .6)); draw_circle(p, 7, col)
				"portico":
					draw_line(Vector2(c.da[0], c.da[1]) * M, Vector2(c.a[0], c.a[1]) * M, col, float(c.get("dentro", 3.5)) * M * .5)
				_:
					if P.size() < 2: continue
					if c.has("poligono"):
						if P.size() > 2 and mia and not Geometry2D.triangulate_polygon(PackedVector2Array(P)).is_empty(): draw_colored_polygon(PackedVector2Array(P), Color(col, .18))
						draw_polyline(PackedVector2Array(P + [P[0]]), col, 3)
					else:
						var w := float(c.get("larghezza", 1.0)) * M if c.get("tipo") == "strada" else (1.0 * M if c.get("stile") == "siepe" else 6.0)
						draw_polyline(PackedVector2Array(P), Color(col, .35), w); draw_polyline(PackedVector2Array(P), col, 2)
						if c.get("classe") == "steps" and c.get("gradini"):
							var A: Vector2 = P[0]; var B: Vector2 = P[P.size() - 1]; var u := (B - A).normalized(); var n := Vector2(-u.y, u.x) * float(c.get("larghezza", 2.5)) * M / 2
							for k in int(c.gradini) + 1: var p := A.lerp(B, k / float(c.gradini)); draw_line(p - n, p + n, col, 1.5)
