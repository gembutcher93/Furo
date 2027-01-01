extends RefCounted
## 0.13.6: lo strumento "Terrazze" dell'editor (scripts/Editor.gd lo crea e gli passa tocchi, maniglie e pannello). Qui si scrivono le
## correzioni t_piano, t_muro, t_togli, t_varco, t_strada e le scale con le quote; il terreno lo cambia G.ritocca() (gr_ritocchi.gd), lo
## stesso codice che le applica nel gioco finito: quello che si vede qui è quello che esce nell'APK.
## Dopo ogni modifica: subito terreno, muri e scale della zona (Citta3D.terra_subito), poi, da fermi, i blocchi interi e gli avvisi.

const MODI := [["", "Modifica muro"], ["piano", "Piano"], ["pendenza", "Pendenza"], ["strada", "Quota strada"], ["muro", "Muro nuovo"], ["togli", "Togli muro"], ["naturale", "Togli terrazza"], ["varco", "Varco"], ["scala", "Scala"]]
const CIME := ["ringhiera", "muretto", "niente"]
const BORDI := {muro = "muro tutto attorno", basso = "muro solo sul lato basso", scarpata = "scarpata, niente muro"}
const DICE := {"" = "Tocca un muro (linee rosse) o una modifica già fatta", piano = "Tocca gli angoli dell'area, poi ✓ Fine", pendenza = "Tocca gli angoli dell'area, poi ✓ Fine", strada = "Tocca il punto della strada da alzare o abbassare",
	muro = "Tocca i punti del muro, poi ✓ Fine", togli = "Tocca il muro da togliere", naturale = "Tocca i punti attorno alla zona, poi ✓ Fine", varco = "Tocca il muro dove vuoi passare", scala = "Tocca una scala, o due punti per farne una nuova"}
## istruzioni brevi del pulsante ? (le stesse di docs/editor.md): "strumento" oppure "terrazze:modo"
const AIUTO := {
	"terrazze:" = ["Tocca un muro (linea rossa): diventa giallo.", "Trascina i punti bianchi per spostarlo; il primo e l'ultimo dicono dove comincia e dove finisce. Il + verde aggiunge un punto.", "Nel pannello: Sopra e Sotto (tutto il muro, o solo il punto che hai toccato), Aspetto, In cima.", "\"Togli muro\" (rosso) lo elimina; \"Com'era prima\" rimette il muro originale."],
	"terrazze:piano" = ["Tocca gli angoli dell'area, uno dopo l'altro, poi ✓ Fine: l'area diventa piana.", "Quota: − e +, tocca il numero per scriverlo, o \"prendi da un punto\" e tocca dove copiarla.", "Bordo: muro tutto attorno, solo sul lato basso, o scarpata. Raccordo: in quanti metri il terreno attorno si adatta."],
	"terrazze:pendenza" = ["Come Piano, ma l'area scende da A a B.", "Le due maniglie azzurre sono A e B: spostale per girare la pendenza, poi cambia Quota A e Quota B."],
	"terrazze:strada" = ["Tocca un punto della strada, poi cambia la Quota.", "La strada attorno si raccorda da sola: \"Distanza del raccordo\" dice in quanti metri."],
	"terrazze:muro" = ["Tocca i punti del muro, poi ✓ Fine. I trattini gialli guardano il lato alto: se è sbagliato, \"Gira il lato alto\".", "Sopra e Sotto sono i due livelli. \"Sopra in piano\" mette la cima tutta alla stessa quota.", "\"Estremi che scendono in\": in quanti metri il muro cala a terra ai due capi."],
	"terrazze:togli" = ["Tocca il muro: sparisce.", "Al suo posto scegli Scarpata (ripida e corta) o Rampa (dolce e lunga). \"Rimetti il muro\" lo fa tornare."],
	"terrazze:naturale" = ["Tocca i punti attorno alla terrazza, un po' fuori dai muri, poi ✓ Fine.", "Dentro spariscono tutti i muri e il terreno diventa una pendenza liscia tra le quote del bordo.", "Trascina i punti bianchi per allargare la zona. Se viene ripida, allargala verso il piano.", "Quello che fai dopo (muri, piani, scale) vale sopra. \"Elimina\" rimette tutto com'era."],
	"terrazze:varco" = ["Tocca il muro dove vuoi passare: si apre un passaggio con la rampa.", "Trascina il punto azzurro per spostarlo; Larghezza per allargarlo. \"Chiudi il varco\" lo toglie."],
	"terrazze:scala" = ["Tocca una scala che c'è già (anche della mappa) per cambiarla, o due punti per farne una nuova.", "Trascina i capi; nel pannello Quota A e B, Gradini, Larghezza, In cima. \"Togli la scala\" la toglie.", "Le scale entrano del tutto nel gioco con Applica o Prova qui."],
	oggetti = ["▦ Catalogo: scegli una cosa, poi tocca dove metterla.", "Tocca un oggetto per spostarlo, girarlo (maniglia azzurra) o toglierlo."], palazzi = ["Tocca un palazzo per cambiare forma, piani, tetto, intonaco e persiane.", "\"Disegna nuovo\": tocca gli angoli, poi ✓ Fine. \"Portico\": due punti."],
	strade = ["Tocca una strada per spostarla o allargarla. \"Strada nuova\": tocca i punti, poi ✓ Fine.", "Strisce e Stalli: due punti."], verde = ["Siepe, Aiuola, Prato: tocca i punti, poi ✓ Fine. Albero e Cespuglio: tocca dove metterli."],
	terreno = ["Passa il dito: Alza, Abbassa, Spiana, Liscia. Raggio e Forza si cambiano in basso.", "Il velo arancione è terreno alzato, quello azzurro abbassato: il numero dice di quanto.", "\"Gomma\" riporta com'era dove passi. Un Piano fatto dopo copre il pennello; il pennello usato dopo vale sopra al Piano."], scale = ["Tocca due punti: nasce una scala che segue il terreno.", "Per scegliere le quote, o cambiare una scala che c'è già, usa Terrazze → Scala."],
	blocchi = ["Passa il dito dove nessuno deve passare; \"Libera\" apre, \"Gomma\" cancella."], porte = ["Tocca il muro dove va la porta, poi scegli l'attività."]}
const TITOLI := {oggetti = "Oggetti", palazzi = "Palazzi", strade = "Strade", verde = "Verde", terreno = "Terreno", scale = "Scale", blocchi = "Blocchi", porte = "Porte"}
func aiuto() -> void:
	var k: String = "terrazze:" + ed.modo if attivo() else ed.strumento; var t: String = TITOLI.get(ed.strumento, ""); if attivo(): for m in MODI: if m[0] == ed.modo: t = m[1]
	ed.dialogo = {titolo = t, righe = AIUTO[k] + ["Un dito sposta la vista; due dita: zoom, giro, e insieme su o giù per inclinare. ↶ annulla, ▶ Prova qui per camminarci."], bot = [["Ho capito", func() -> void: ed.dialogo = {}, true]]}
var ed
var forma_area := false   # modo Piano: il prossimo tocco prende il contorno di una piazza
var _par := false         # "Pareggia al bordo più alto": si fa in _applica, a thread fermi
var prendi := ""          # prossimo tocco: la quota di quel punto va in questo campo della scelta
var letto := {}           # ultimo punto toccato: {m, q, prima}
var num = null            # numero (o nota) da scrivere con la tastiera: {nome, v, metti, testo}
var altezze := false      # mappa colorata per altezza
var avvisi: Array = []    # {t, m}
var _avv_i := 0
var _rdi := {}            # id della correzione -> strada della mappa che sostituisce (scale prese dalla mappa in questa seduta)
var _serve := false       # il terreno va portato alle correzioni di adesso
var _acc := Rect2()       # px cambiati e non ancora rifatti per intero
var _fermo := 0.0
var _coda: Array = []     # controlli da fare, uno a fotogramma
var _firme := {}          # scale: id -> [testo, riquadro px]
var _alt := {}            # immagine delle altezze: {r (m), n, img, tex, riga}
var _cam := Vector2.INF
var _pa: Node
var _visto := ""
var ms := 0.0             # ultima modifica: ms di calcolo del terreno

static func q2(v: float) -> float: return snappedf(v, .01)
static func e_mia(c: Dictionary) -> bool: return str(c.get("tipo", "")).begins_with("t_")
static func e_scala(c: Dictionary) -> bool: return c.get("tipo") == "strada" and c.get("classe") == "steps"
func ora() -> float: return snappedf(Time.get_unix_time_from_system(), .01)
func attivo() -> bool: return ed.strumento == "terrazze"
func on3d() -> bool: return G.c3d != null and G.c3d.attiva

# ------------------------------------------------------------------ il terreno segue le correzioni
func cambia() -> void: _serve = true; _lin_giu = true; _velo_giu = true
func passo(dt: float) -> void:
	var trascina: bool = (ed._azione in ["maniglia", "sposta"] and ed._mosso > 10) or ed._azione == "pennello"
	if _serve and not trascina:
		G.ed_terra = true  # i thread dei blocchi leggono il terreno: si aspetta che finiscano, senza farne partire altri
		if G.c3d == null or G.c3d.libera_terreno(): _applica()
	elif _acc.has_area() and not trascina and (G.c3d == null or G.c3d.libera_terreno()):
		_fermo += dt
		if _fermo > 1.0:
			if on3d(): G.c3d.rifai_blocchi(_acc)
			_prepara_controlli(_acc); _acc = Rect2()
	elif _coda.size() and dt < .1:
		var f: Callable = _coda.pop_front(); f.call()
		if _coda.is_empty(): ed._ridisegna_solo()
	if altezze: _altezze_avanza()
	linee()
	var c := Vector2(G.cam_x, G.cam_y)
	if attivo() and c.distance_to(_cam) > 400: _cam = c; ed._ridisegna_solo()
## 0.14.1: uscendo (o con Prova qui) prima che finisse, case e oggetti restavano alla quota vecchia: si finisce anche a editor chiuso
func finisci() -> void:
	if not _serve and not _acc.has_area(): return
	if _serve: G.ed_terra = true
	if G.c3d != null and not G.c3d.libera_terreno(): return
	if _serve: _applica()
	if _acc.has_area() and (G.c3d == null or G.c3d.libera_terreno()):
		if on3d(): G.c3d.rifai_blocchi(_acc)
		_acc = Rect2()
func _applica() -> void:
	_serve = false; for c in ed.bozze: if c.get("tipo") == "t_piano" and not c.get("da_parte"): apri_strade(c)
	var l: Array = ed.elementi(); var t0 := Time.get_ticks_usec(); var r: Rect2 = G.metti_strati(l)
	if _par:  # il bordo si misura sul terreno senza questo piano
		_par = false
		if ed.sel.get("tipo") == "t_piano": r = _unisci(r, G.ritocca(G.ritocchi_di(l.filter(func(c) -> bool: return c.id != ed.sel.id)))); ed.sel.quota = bordo_alto(ed.sel.poligono); ed.avviso("Quota %.2f m: il lato più alto attorno" % ed.sel.quota)
	r = _unisci(r, G.ritocca(G.ritocchi_di(l))); _velo_giu = true; var f := {}
	for c in l:
		if e_scala(c): f[c.id] = ["" if c.get("annullata") else JSON.stringify(c), _riq(c.get("punti", []), 5)]
	if _firme.is_empty(): for c in G.CORR: if e_scala(c): _firme[c.id] = [JSON.stringify(c), _riq(c.get("punti", []), 5)]
	for id in f: if not _firme.has(id) or _firme[id][0] != f[id][0]: r = _unisci(r, f[id][1]); if _firme.has(id): r = _unisci(r, _firme[id][1])
	for id in _firme: if not f.has(id): r = _unisci(r, _firme[id][1])
	_firme = f; G.scale_vive(l, _rdi); G.ed_terra = false
	if not r.has_area(): return
	ms = (Time.get_ticks_usec() - t0) / 1000.0
	if on3d(): G.c3d.terra_subito(r)
	_acc = _unisci(_acc, r); _fermo = 0.0; _alt.clear(); _coda.clear(); ed._coll.clear(); _lin_giu = true; ed._ridisegna_solo()
	if letto: letto.q = G.quota(letto.m.x * G.PXM, letto.m.y * G.PXM)
func _unisci(a: Rect2, b: Rect2) -> Rect2: return b if not a.has_area() else (a if not b.has_area() else a.merge(b))
func _riq(P: Array, m: float) -> Rect2:
	if P.is_empty(): return Rect2()
	var r: Rect2 = G._bb(P).grow(m); return Rect2(r.position * G.PXM, r.size * G.PXM)
## le altre correzioni sono già nel mondo? (allora "Prova qui" non deve rifare la mappa)
func solo_terreno() -> bool:
	var g := {}; for c in G.CORR: g[c.get("id", "")] = JSON.stringify(c)
	var ora_ := {}; for c in ed.elementi(): ora_[c.get("id", "")] = 1
	if G.CORR.any(func(c) -> bool: return not e_mia(c) and not ora_.has(c.get("id", ""))): return false
	return ed.elementi().all(func(c) -> bool: return e_mia(c) or g.get(c.get("id", "")) == JSON.stringify(c))

# ------------------------------------------------------------------ 0.14.3: un piano non chiude le strade
## dove le strade percorribili attraversano il bordo: [x, y, metà larghezza coi marciapiedi]. Il motore lì fa una rampa al posto del muro.
## Stanno scritte nella correzione (così il gioco finito fa lo stesso conto); quelle con 4 numeri sono messe a mano e restano
func apri_strade(c: Dictionary) -> void:
	var fisse: Array = c.get("aperti", []).filter(func(a) -> bool: return a.size() > 3); var P := PackedVector2Array(c.get("poligono", []).map(_v2)); var out: Array = fisse.duplicate()
	if c.get("bordo", "muro") != "scarpata" and P.size() > 2:
		var r: Rect2 = G._bb(c.poligono).grow(1)
		for f in G.ROADS:
			if f.pr < 2 or f.cls in ["pedestrian", "steps"] or not r.intersects(Rect2(f.bb[0] / G.PXM, f.bb[1] / G.PXM, (f.bb[2] - f.bb[0]) / G.PXM, (f.bb[3] - f.bb[1]) / G.PXM)): continue
			for i in range(2, f.p.size(), 2):
				var a := Vector2(f.p[i - 2], f.p[i - 1]) / G.PXM; var b := Vector2(f.p[i], f.p[i + 1]) / G.PXM
				if G.ponte_vicino((a.x + b.x) / 2 * G.PXM, (a.y + b.y) / 2 * G.PXM): continue
				for j in P.size():
					var x = Geometry2D.segment_intersects_segment(a, b, P[j], P[(j + 1) % P.size()])
					if x == null: continue
					var d := (P[(j + 1) % P.size()] - P[j]).normalized(); var sen := maxf(.5, absf(d.cross((b - a).normalized())))  # di sbieco il passaggio è più largo
					if not fisse.any(func(q) -> bool: return _v2(q).distance_to(x) < 6): out.append([q2(x.x), q2(x.y), q2((f.w / 2 + G._marciapiede(f)) / G.PXM / sen + .3)])
	if out.size(): c.aperti = out
	else: c.erase("aperti")
func apri_strade_vecchie() -> void:  # piani fatti prima della 0.14.3
	for c in ed.bozze: if c.get("tipo") == "t_piano" and not c.has("aperti") and not c.get("da_parte"): apri_strade(c); if c.has("aperti"): cambia(); ed.sporco = true
## il muro nuovo taglia una strada: si chiede subito se aprire un varco
func _chiedi_varco(op: String, f, px: Vector2) -> void:
	var k := op + "/" + str(f.id)
	if _chiesti.has(k) or ed.dialogo: return
	_chiesti[k] = true; var m := px / G.PXM
	ed.dialogo = {titolo = "Il muro chiude la strada", righe = ["%s: dove c'è il punto rosso non passa più nessuno." % (f.name if f.name != "" else "Una strada")], bot = [["Lascia così", func() -> void: ed.dialogo = {}],
		["Apri varco", _apri_varco.bind(m, q2((f.w + 2 * G._marciapiede(f)) / G.PXM)), true]]}
func _apri_varco(m: Vector2, largo: float) -> void:
	ed.dialogo = {}; _varco_qui(m, 4.0)
	if ed.sel.get("tipo") == "t_varco": ed.sel.larghezza = largo; cambia()
var _chiesti := {}

# ------------------------------------------------------------------ avvisi (non bloccano): porte, fermate, strade, salti senza muro
func _prepara_controlli(r: Rect2) -> void:
	if not on3d(): return
	if _pa == null: _pa = load("res://scripts/ProvaAutomatica.gd").new()
	avvisi = avvisi.filter(func(a) -> bool: return not r.has_point(a.m * G.PXM)); _coda.clear()
	for p in G.POIS:
		if not r.has_point(Vector2(p.x, p.y)) and not (p.has("door3d") and r.has_point(Vector2(p.door3d.x, p.door3d.y))): continue
		if G.enterable(p) and G.porta_vera(p): _coda.append(_c_posto.bind("Porta: " + str(p.n), Vector2(G.porta_vera(p).x, G.porta_vera(p).y)))
	for s in G.STOPS: if r.has_point(Vector2(s.x, s.y)): _coda.append(_c_posto.bind("Fermata: " + str(s.n), Vector2(G.stop_spot(s).x, G.stop_spot(s).y)))
	for f in G.ROADS: if f.pr >= 2 and r.intersects(Rect2(f.bb[0], f.bb[1], f.bb[2] - f.bb[0], f.bb[3] - f.bb[1]).grow(1)): _coda.append(_c_strada.bind(f, r))
	for o in G.OGG_MAPPA: if r.intersects(Rect2(o.x, o.y, 0, 0).grow(o.hl + o.hw)): _coda.append(_c_meta.bind(str(o.nome), o.x, o.y, o.a, o.hl, o.hw))
	for c in G.CORR_OBJ:
		if c.get("fine") or not c.get("pos") or not r.has_point(_v2(c.pos) * G.PXM): continue
		var mi: Vector2 = G.misure_ogg(c) * G.PXM; _coda.append(_c_meta.bind(ed._nome_posa(("pezzo:" + str(c.get("pezzo"))) if c.cosa == "pezzo" else str(c.cosa)), c.pos[0] * G.PXM, c.pos[1] * G.PXM, float(c.get("angolo", 0)), mi.x, mi.y))
	for c in ed.elementi(): if c.get("tipo") == "t_piano" and not c.get("annullata"): for a in c.get("aperti", []): if r.has_point(_v2(a) * G.PXM): _coda.append(_c_aperto.bind(str(c.id), _v2(a)))
	_coda.append(_c_salti.bind(Rect2(r.position / G.PXM, r.size / G.PXM)))
func _c_aperto(op: String, m: Vector2) -> void:  # una strada che il piano non ha potuto lasciare aperta: il dislivello è troppo per una rampa
	var h := muro_a(m, 1.5)
	if h and h.M.op == op and h.alto > .5: _avvisa("Qui la strada resta bloccata: abbassa il piano o aggiungi una scala", m * G.PXM, true)
static func _v2(q) -> Vector2: return Vector2(q[0], q[1])
func _c_meta(nome: String, x: float, y: float, a: float, hl: float, hw: float) -> void:
	if load("res://scripts/Arredi3D.gd").sotto(G, x, y, a, hl, hw)[2] > 1.0: _avvisa("A metà tra due quote: %s. Spostalo" % nome if nome != "pensilina" else "La pensilina è a metà tra due quote: spostala", Vector2(x, y))
func _avvisa(t: String, px: Vector2, rosso := false) -> void: avvisi.append({t = t, m = px / G.PXM, rosso = rosso}); ed.avviso("⚠ " + t)
func _c_posto(nome: String, p: Vector2) -> void:
	if load("res://scripts/Arredi3D.gd").sotto(G, p.x, p.y, 0, 7, 7)[2] > 1.0: _avvisa(nome + ": è a cavallo di un bordo", p); return
	var q := p if G.free_circle(p.x, p.y, 7) else G.debug_libero(p.x, p.y)
	if q.distance_to(p) > 60 or not _pa._alla_strada(q): _avvisa(nome + ": non ci si arriva più", p)
func _c_strada(f, r: Rect2) -> void:
	var nome: String = f.name if f.name != "" else "la strada"
	for i in range(2, f.p.size(), 2):
		var a := Vector2(f.p[i - 2], f.p[i - 1]); var b := Vector2(f.p[i], f.p[i + 1]); var l := a.distance_to(b); var d := (b - a) / maxf(l, .1); var s := 0.0
		while s < l:
			var q := a + d * s; s += 10
			if not r.has_point(q) or G.ponte_vicino(q.x, q.y): continue
			if G.muro_auto(q.x, q.y, d.angle()) and s > 35 and l - s > 25:
				var h := muro_a(q / G.PXM, 4.0); var op := _op(str(h.M.op)) if h and h.M.op != "" else {}
				_avvisa("Qui la strada resta bloccata: abbassa il piano o aggiungi una scala" if op.get("tipo") == "t_piano" else "Un muro chiude " + nome, q, true)
				if op.get("tipo") == "t_muro": _chiedi_varco(str(op.id), f, q)
				return
			var e := q + d * minf(50, l - s + 10); var m := q.distance_to(e)
			if m > 25 and absf(G.quota(q.x, q.y) - G.quota(e.x, e.y)) / m * G.PXM > .33: _avvisa("Troppo ripida: %s, %.0f%%" % [nome, absf(G.quota(q.x, q.y) - G.quota(e.x, e.y)) / m * G.PXM * 100], q); return
func _c_salti(z: Rect2) -> void:
	var g: Rect2i = G._gr(z); var peggio := 1.4; var dove := Vector2.ZERO; var N: int = G.TN
	for j in range(g.position.y, g.end.y): for i in range(g.position.x, g.end.x):
		var k := j * N + i; var h: int = G.TQ.decode_u16(k * 2)
		for e in 2:
			var k2 := k + (N if e else 1); var d := absi(h - G.TQ.decode_u16(k2 * 2)) * .01
			if d > peggio and not G.TG.has(k * 2 + e) and (G.TG0.has(k * 2 + e) or d > absi(G.TQ0.decode_u16(k * 2) - G.TQ0.decode_u16(k2 * 2)) * .01 + .2): peggio = d; dove = G._pm(k)
	if dove != Vector2.ZERO: _avvisa("Pendenza troppo ripida senza muro: %.0f%%" % (peggio / G.TPM * 100), dove * G.PXM)
func vai_avviso() -> void:
	if avvisi.is_empty(): return
	_avv_i = (_avv_i + 1) % avvisi.size(); var a: Dictionary = avvisi[_avv_i]; ed.guarda(a.m); ed.avviso("⚠ " + a.t)

# ------------------------------------------------------------------ tocchi
func tap(m: Vector2) -> void:
	leggi(m)
	if prendi != "" and ed.sel:
		var k := prendi; prendi = ""; ed.fai(); _metti_campo(ed.sel, k, letto.q); ed._ridisegna(); return
	match ed.modo:
		"piano" when forma_area: _forma_qui(m)
		"piano", "pendenza", "muro", "naturale":
			if ed.sel and ed.tratto.is_empty(): ed.sel = {}
			else: ed.tratto.append([q2(m.x), q2(m.y)])
		"strada": _strada_qui(m)
		"scala":
			if ed.tratto.is_empty():
				var s := _scala_a(m)
				if s: ed.sel = s; ed._ridisegna(); return
				if ed.sel: ed.sel = {}; ed._ridisegna(); return
			ed.tratto.append([q2(m.x), q2(m.y)])
			if ed.tratto.size() == 2: _nuova_scala()
		"togli": _togli_qui(m)
		"varco": _varco_qui(m)
		_: ed.sel = _scegli(m)
	ed.sel_v = -1; ed._ridisegna()
func leggi(m: Vector2) -> void:
	var q: float = G.quota(m.x * G.PXM, m.y * G.PXM); letto = {m = m, q = q, prima = [letto.m, letto.q] if letto else null}
## cosa c'è scritto in alto: quota del punto e, dal punto di prima, distanza, dislivello e pendenza
func lettura() -> String:
	if letto.is_empty(): return DICE.get(ed.modo, "")
	var s := "Quota %.2f m" % letto.q
	if letto.prima:
		var d: float = letto.m.distance_to(letto.prima[0]); var h: float = letto.q - letto.prima[1]
		if d > .3 and d < 300: s += " · da prima %.1f m, dislivello %+.2f m, pendenza %.0f%%" % [d, h, absf(h) / d * 100]
	return s
func _raggio() -> float: return clampf(26.0 / maxf(ed.metri_px(), .1), 1.2, 8.0)
## 0.13.7: il muro sotto il dito si cerca sullo schermo (cima e piede della linea che si vede): preciso a ogni giro e inclinazione
var tocco_px := Vector2.INF
func _muro_schermo(s: Vector2) -> Dictionary:
	var bd := 28.0; var out := {}; var dim := Vector2(ed.hud.W, ed.hud.H); var c := Vector2(G.cam_x, G.cam_y) / G.PXM; var R := clampf((dim.x + dim.y) / maxf(ed.metri_px(), .1), 90, 420) * 1.5
	for M: Dictionary in G.TMU:
		var p: PackedFloat32Array = M.p
		if M.get("alto", 1.0) < .25 or absf(p[0] - c.x) + absf(p[1] - c.y) > R + M.u[-1]: continue
		for su in [3, 2]:
			var a := Vector2(-9999, 0)
			for k in range(0, p.size(), 5):
				var b: Vector2 = G.c3d.a_schermo_q(p[k], p[k + 1], p[k + su], dim)
				if a.x > -9000 and b.x > -9000:
					var q := Geometry2D.get_closest_point_to_segment(s, a, b); var d := q.distance_to(s) + (3.0 if su == 2 else 0.0)
					if d < bd: bd = d; var t := a.distance_to(q) / maxf(a.distance_to(b), .001); out = {M = M, p = Vector2(p[k - 5], p[k - 4]).lerp(Vector2(p[k], p[k + 1]), t), alto = lerpf(p[k - 2] - p[k - 3], p[k + 3] - p[k + 2], t)}
				a = b
	return out
## muro più vicino: {M, p (punto sul muro), alto}
func muro_a(m: Vector2, entro := 0.0) -> Dictionary:  # entro = metri (0 = quanto basta per il dito)
	if entro == 0 and tocco_px.is_finite() and on3d(): return _muro_schermo(tocco_px)
	var bd := entro if entro else _raggio(); var out := {}
	for M: Dictionary in G.TMU:
		var p: PackedFloat32Array = M.p
		if absf(p[0] - m.x) + absf(p[1] - m.y) > M.u[-1] * 1.5 + 12: continue
		for k in range(0, p.size() - 5, 5):
			var a := Vector2(p[k], p[k + 1]); var b := Vector2(p[k + 5], p[k + 6]); var c := Geometry2D.get_closest_point_to_segment(m, a, b); var d := c.distance_to(m)
			if d < bd: bd = d; var t := a.distance_to(c) / maxf(a.distance_to(b), .001); out = {M = M, p = c, alto = lerpf(p[k + 3] - p[k + 2], p[k + 8] - p[k + 7], t)}
	return out
func punti_muro(M: Dictionary) -> Array: return G.punti_muro(M)
func _cima(M: Dictionary) -> String:
	if M.muretto: return "muretto"
	for k in range(4, M.p.size(), 5): if M.p[k] > 0: return "ringhiera"
	return "niente"
func _op(id: String) -> Dictionary:
	for c in ed.elementi(): if c.get("id") == id: return c
	return {}
func _nuova(c: Dictionary) -> Dictionary: c.id = ed.nuovo_id(c.tipo); c.ord = ora(); return ed.sospesa(c)
## tocco in "Modifica muro": un muro, o una modifica già fatta (piano, pendenza, quota strada, varco, muro tolto)
func _scegli(m: Vector2) -> Dictionary:
	var h := muro_a(m)
	if h:
		if h.M.op != "": var c := _op(h.M.op); if c: return ed.sospesa(c)
		var P := punti_muro(h.M); return _nuova({tipo = "t_muro", punti = P, togli = P.duplicate(true), aspetto = int(h.M.a), cima = _cima(h.M), raccordo = 8.0})
	var cand: Array = ed.elementi().filter(func(c) -> bool: return e_mia(c) and not c.get("annullata") and dentro(c, m))
	cand.sort_custom(func(a, b) -> bool: return ed._area(a) < ed._area(b))
	return ed.sospesa(cand[0]) if cand else {}
func dentro(c: Dictionary, m: Vector2) -> bool:
	match c.tipo:
		"t_piano", "t_naturale": return Geometry2D.is_point_in_polygon(m, PackedVector2Array(c.poligono.map(ed._v)))
		"t_varco", "t_strada": return m.distance_to(ed._v(c.pos)) < maxf(2.5, _raggio())
	return ed._dist_linea(c.punti, m) < maxf(1.2, _raggio())
## 0.13.8: il pulsante rosso del pannello e Canc. Un muro della mappa o già modificato: t_togli sulla sua linea, con "Rimetti il muro" torna
## com'era un momento prima. Un muro fatto qui: si elimina e basta
func togli_muro(c: Dictionary) -> void:
	ed.sel_v = -1
	if not c.get("togli"): ed.elimina(c); ed.avviso("Muro tolto (↶ per rimetterlo)"); return
	var P: Array = c.punti if ed.del_gioco(c.id) or not c.get("_sosp") else c.togli
	ed.sel = _nuova({tipo = "t_togli", punti = P.duplicate(true), come = "scarpata"}); ed.fai(); ed._ridisegna(); ed.avviso("Muro tolto")
func _togli_qui(m: Vector2) -> void:
	var h := muro_a(m)
	if h.is_empty():
		var c := _scegli(m)
		if c.get("tipo") == "t_togli": ed.sel = c
		else: ed.avviso("Qui non c'è un muro: tocca una linea rossa")
		return
	var o := _op(h.M.op)
	if o.get("tipo") == "t_muro" and not o.get("togli"): ed.elimina(o); ed.avviso("Muro tolto"); return  # un muro fatto qui: si toglie e basta
	ed.sel = _nuova({tipo = "t_togli", punti = punti_muro(h.M), come = "scarpata"}); ed.fai()
func _varco_qui(m: Vector2, entro := 0.0) -> void:
	for c in ed.elementi(): if c.tipo == "t_varco" and not c.get("annullata") and dentro(c, m): ed.sel = ed.sospesa(c); return
	var h := muro_a(m, entro)
	if h.is_empty(): ed.avviso("Qui non c'è un muro: tocca una linea rossa"); return
	ed.sel = _nuova({tipo = "t_varco", pos = [q2(h.p.x), q2(h.p.y)], punti = punti_muro(h.M), larghezza = 3.0, alto = q2(h.alto), come = "rampa"}); ed.fai()
func fine() -> void:
	var P: Array = ed.tratto.duplicate(); ed.tratto.clear()
	if ed.modo == "muro":
		if P.size() < 2: ed.avviso("Servono almeno due punti"); return
		var L: Dictionary = G._linea(P); var su := 0.0
		for i in L.n.size(): var c: Vector2 = (L.p[i] + L.p[i + 1]) / 2; su += G._qm(c + L.n[i] * 3) - G._qm(c - L.n[i] * 3)
		if su < 0: P.reverse()  # il lato alto dov'è già più alto
		ed.sel = _nuova({tipo = "t_muro", punti = P.map(func(q) -> Array: var h := q2(G._qm(ed._v(q))); return [q[0], q[1], h, h + 2]), aspetto = 0, cima = "ringhiera", raccordo = 8.0, sfuma = 2.0}); ed.fai(); return
	if P.size() < 3 or Geometry2D.triangulate_polygon(PackedVector2Array(P.map(ed._v))).is_empty(): ed.avviso("Servono almeno tre punti, con i lati che non si incrociano"); return
	if ed.modo == "naturale": ed.sel = _nuova({tipo = "t_naturale", poligono = P}); ed.fai(); return
	_nuovo_piano(P)
func _nuovo_piano(P: Array) -> void:
	var H: Array = P.map(func(q) -> float: return q2(G._qm(ed._v(q))))
	var c := {tipo = "t_piano", poligono = P, quota = snappedf(H.reduce(func(a, b): return a + b) / H.size(), .1), bordo = "muro", aspetto = 0, cima = "ringhiera", raccordo = 4.0}
	if ed.modo == "pendenza": var a := H.find(H.min()); var b := H.find(H.max()); c.da = P[a].duplicate(); c.a = P[b if b != a else (a + 1) % P.size()].duplicate(); c.quota = H[a]; c.quota2 = H[b]
	ed.sel = _nuova(c); ed.fai()
## 0.13.8: il contorno di una piazza, un piazzale o un parcheggio (della mappa o disegnato con l'editor)
const PIAZZE := [4, 6, 9, 11, 13]  # G.AREA_COL
func _forma_qui(m: Vector2) -> void:
	var P: Array = piazza_a(m)
	if P.size() < 3: ed.avviso("Qui non c'è una piazza: tocca dentro una piazza o un parcheggio"); return
	forma_area = false; _nuovo_piano(P)
func piazza_a(m: Vector2) -> Array:
	var x := m.x * G.PXM; var y := m.y * G.PXM; var best := 4e6; var out: Array = []  # oltre 200 x 200 m non è una piazza: è il terreno di un quartiere
	for f in G.cell_l(0, G.gi(floori(x / G.CS), floori(y / G.CS))):
		var a: float = (f.bb[2] - f.bb[0]) * (f.bb[3] - f.bb[1])
		if f.t in PIAZZE and a < best and G.pip(f.p, x, y): best = a; out = []; for i in range(0, f.p.size(), 2): out.append([q2(f.p[i] / G.PXM), q2(f.p[i + 1] / G.PXM), 0.0, 0.0])
	if out.size() < 3: return []
	if out[0] != out[-1]: out.append(out[0].duplicate())
	out = G.semplifica(out); out.pop_back(); return out.map(func(q) -> Array: return [q[0], q[1]])
## quota del lato più alto attorno a un'area: media su quattro metri, un metro fuori dal bordo (senza il pennello: lì sotto non conta)
func bordo_alto(P: Array) -> float:
	var F: Array = Geometry2D.offset_polygon(PackedVector2Array(P.map(ed._v)), 1.2); if F.is_empty(): return q2(G._qm(ed._v(P[0])))
	var L: Array = Array(F[0]).map(func(v: Vector2) -> Array: return [v.x, v.y]); L.append(L[0]); L = G._fitta(L, 1.0); L.pop_back(); var H: Array = L.map(func(q) -> float: return G._qm(ed._v(q))); var best := -INF
	for i in H.size(): best = maxf(best, range(5).reduce(func(t: float, k: int) -> float: return t + H[(i + k) % H.size()], 0.0) / 5)
	return q2(best)
func _nuova_scala() -> void:
	var A: Array = ed.tratto[0]; var B: Array = ed.tratto[1]; ed.tratto.clear()
	if ed._v(A).distance_to(ed._v(B)) < .8: ed.avviso("I due punti sono troppo vicini"); return
	var c := {tipo = "strada", nuova = 1, classe = "steps", carrabile = false, punti = [A, B], larghezza = 2.5, cima = "ringhiera", aspetto = 0, quote = [q2(G._qm(ed._v(A))), q2(G._qm(ed._v(B)))], grad_auto = true}
	_gradini(c); ed.sel = _nuova(c); ed.fai()
func _gradini(c: Dictionary) -> void:
	if not c.get("grad_auto"): return
	var q := quote_scala(c); c.gradini = maxi(2, roundi(absf(q[1] - q[0]) / .16))
func quote_scala(c: Dictionary) -> Array: return c.quote if c.get("quote") else [q2(G._qm(ed._v(c.punti[0]))), q2(G._qm(ed._v(c.punti[-1])))]
## una scala già fatta (correzione) o una della mappa: quella della mappa diventa una correzione appena si cambia qualcosa
func _scala_a(m: Vector2) -> Dictionary:
	for c in ed.elementi(): if e_scala(c) and not c.get("elimina") and not c.get("annullata") and ed._dist_linea(c.punti, m) < maxf(float(c.get("larghezza", 3)) / 2 + .5, _raggio()): return ed.sospesa(c)
	var bd := INF; var best = null
	for S in G.SCALE:
		if S.f.rdi < 0 or G.CORR_IDX.R.has(S.f.rdi) or S.pezzi.is_empty(): continue
		var d: float = ed._dist_linea(S.P.map(func(q) -> Array: return [q.x / G.PXM, q.y / G.PXM]), m)
		if d < maxf(S.w / 2 + .5, _raggio()) and d < bd: bd = d; best = S
	if best == null: return {}
	var e: Array = G.grezzo("R", best.f.rdi); var T: Array = G._decm(e, 4); var rif := {a = T[0], b = T[-1]}
	if e[2] >= 0: rif.nome = G.D.names[e[2]]
	var s0: float = best.pezzi[0][0]; var s1: float = best.pezzi[-1][1]; var P: Array = []  # solo la parte che si vede: il resto sta sotto la strada
	for s in [s0] + best.cum.filter(func(v) -> bool: return v > s0 + .1 and v < s1 - .1) + [s1]: var v: Vector2 = G.scala_punto(best, s) / G.PXM; P.append([q2(v.x), q2(v.y)])
	var c := _nuova({tipo = "strada", classe = "steps", rif = rif, punti = P, larghezza = snappedf(best.w, .1), gradini = maxi(2, roundi(best.n * (s1 - s0) / best.L))})
	_rdi[c.id] = best.f.rdi; return c

# ------------------------------------------------------------------ quota strada: pesi lungo la rete delle strade
func _strada_qui(m: Vector2) -> void:
	for c in ed.elementi(): if c.tipo == "t_strada" and not c.get("annullata") and dentro(c, m): ed.sel = ed.sospesa(c); return
	var c := {tipo = "t_strada", pos = [m.x, m.y], alza = 0.0, dist = 25.0}
	if not rete(c): ed.avviso("Tocca più vicino alla strada"); return
	c.base = q2(G._qm(ed._v(c.pos))); ed.sel = _nuova(c)
## tratti [x, y, peso] da pos fino a dist metri lungo tutte le strade collegate; pos va sulla strada
func rete(c: Dictionary) -> bool:
	var p: Vector2 = ed._v(c.pos); var D := float(c.dist); var nodi := {}; var vic := {}; var best := INF; var via := Vector2i.ZERO; var largo := 6.0
	for f in G.ROADS:
		if f.cls == "steps" or not Rect2(f.bb[0], f.bb[1], f.bb[2] - f.bb[0], f.bb[3] - f.bb[1]).grow(D * G.PXM + 80).has_point(p * G.PXM): continue
		var prec = null
		for i in range(0, f.p.size(), 2):
			var b := Vector2(f.p[i], f.p[i + 1]) / G.PXM; var a := b if i == 0 else Vector2(f.p[i - 2], f.p[i - 1]) / G.PXM; var n := maxi(1, ceili(a.distance_to(b) / 2))
			for k in range(1 if i else n, n + 1):
				var q := a.lerp(b, k / float(n)); var key := Vector2i((q * 2).round())
				if not nodi.has(key): nodi[key] = q; vic[key] = []
				if prec != null and prec != key: var l: float = nodi[prec].distance_to(nodi[key]); vic[prec].append([key, l]); vic[key].append([prec, l])
				prec = key; var d := q.distance_to(p)
				if d < best and d < f.w / G.PXM / 2 + 2: best = d; via = key; largo = f.w / G.PXM + 2.5
	if best == INF: return false
	var dd := {via: 0.0}; var aperti := {via: 0.0}; var chiusi := {}
	while aperti.size():
		var u = null; var du := INF
		for k in aperti: if aperti[k] < du: du = aperti[k]; u = k
		aperti.erase(u); chiusi[u] = 1
		if du >= D: continue
		for e in vic[u]: if not chiusi.has(e[0]) and du + e[1] < dd.get(e[0], INF): dd[e[0]] = du + e[1]; aperti[e[0]] = du + e[1]
	var T: Array = []; var fatti := {}
	var peso := func(k) -> Array: return [q2(nodi[k].x), q2(nodi[k].y), snappedf(1 - smoothstep(0.0, D, dd.get(k, D)), .001)]
	for u in dd:
		if dd[u] >= D: continue
		for e in vic[u]:
			var kk := [mini(hash(u), hash(e[0])), maxi(hash(u), hash(e[0]))]
			if not fatti.has(kk): fatti[kk] = 1; T.append([peso.call(u), peso.call(e[0])])
	c.pos = [q2(nodi[via].x), q2(nodi[via].y)]; c.tratti = T; c.largo = snappedf(largo, .1); return T.size() > 0

# ------------------------------------------------------------------ maniglie
func maniglie(c: Dictionary) -> Array:
	var out: Array = []
	match c.tipo:
		"t_varco", "t_strada": return [[-5, ed._v(c.pos)]]
		"t_togli": return []
	var P: Array = ed._punti(c); var n := P.size() if ed._chiusa(c) else P.size() - 1
	for i in n: if ed._v(P[i]).distance_to(ed._v(P[(i + 1) % P.size()])) > 1.5: out.append([1000 + i, (ed._v(P[i]) + ed._v(P[(i + 1) % P.size()])) / 2])
	for i in P.size(): out.append([i, ed._v(P[i])])
	if c.get("quota2") != null: out.append([-4, ed._v(c.da)]); out.append([-3, ed._v(c.a)])
	return out
## terreno di partenza senza i muri, appianato: per far seguire il livello a un punto che si sposta
func _liscia(p: Vector2) -> float:
	var s := 0.0
	for j in range(-1, 2): for i in range(-1, 2):
		var g := ((p + Vector2(i, j) * 3 - Vector2(G.TX0M, G.TY0M)) / G.TPM).round(); s += G.TQ0.decode_u16((clampi(int(g.y), 0, G.TN - 1) * G.TN + clampi(int(g.x), 0, G.TN - 1)) * 2) * .01
	return s / 9
## fine di un trascinamento: P0 = punti di prima (stesso ordine; uno in più se è nato un vertice)
func mollata(c: Dictionary, P0: Array, man: int) -> void:
	match c.tipo:
		"t_muro":
			for i in c.punti.size():
				var q: Array = c.punti[i]
				if P0.size() == c.punti.size() and P0[i][0] == q[0] and P0[i][1] == q[1]: continue
				if P0.size() != c.punti.size() and i != man: continue
				var da: Vector2 = ed._v(P0[i]) if P0.size() == c.punti.size() else (ed._v(c.punti[i - 1]) + ed._v(c.punti[i + 1])) / 2
				var d := q2(_liscia(ed._v(q)) - _liscia(da)); q[2] = q2(q[2] + d); q[3] = q2(q[3] + d)
		"t_strada": if rete(c): c.base = q2(G._qm(ed._v(c.pos)) - float(c.alza))
		"t_varco":
			var L: Dictionary = G._linea(c.punti); var v: Vector3 = G._vicino_l(L, ed._v(c.pos)); var s := 0.0
			for i in L.p.size() - 1: if v.y <= L.s[i + 1] or i == L.p.size() - 2: var p: Vector2 = L.p[i].lerp(L.p[i + 1], clampf((v.y - L.s[i]) / (L.s[i + 1] - L.s[i]), 0, 1)); c.pos = [p.x, p.y]; s = v.y; break
			c.alto = q2(maxf(.3, G._val_a(L, G._per_punto(L, c.punti.map(func(q) -> Array: return [q[0], q[1], q[3] - q[2]]), 2), s)))
		"strada":
			if man >= 0 or P0.size():
				if not c.get("ord"): c.ord = ora()
				c.quote = [q2(G._qm(ed._v(c.punti[0]))) if ed._v(P0[0]) != ed._v(c.punti[0]) or not c.get("quote") else c.quote[0], q2(G._qm(ed._v(c.punti[-1]))) if ed._v(P0[-1]) != ed._v(c.punti[-1]) or not c.get("quote") else c.quote[1]]
				_gradini(c)
	for k in ["punti", "poligono"]: if c.get(k): c[k] = c[k].map(func(q) -> Array: return q.map(q2))
	for k in ["pos", "da", "a"]: if c.get(k): c[k] = c[k].map(q2)

# ------------------------------------------------------------------ pannello
func _metti_campo(c: Dictionary, k: String, v: float) -> void:
	v = q2(v)
	match k:
		"alza": c.alza = q2(v - float(c.base))
		"qa", "qb": var q := quote_scala(c).duplicate(); q[0 if k == "qa" else 1] = v; c.quote = q; if not c.get("ord"): c.ord = ora(); _gradini(c)
		"sotto", "sopra":  # il muro intero, o solo il punto scelto
			var i := 2 if k == "sotto" else 3; var d := v - _livello(c, i)
			for n in c.punti.size():
				if ed.sel_v >= 0 and n != ed.sel_v: continue
				if not c.get("sfuma") and ed.sel_v < 0 and c.punti[n][3] - c.punti[n][2] < .06: continue  # gli estremi a zero restano a terra
				c.punti[n][i] = q2(c.punti[n][i] + d); if c.punti[n][3] < c.punti[n][2]: c.punti[n][5 - i] = c.punti[n][i]
		"dist": c.dist = clampf(v, 5, 80); rete(c)
		"larghezza": c.larghezza = clampf(v, 1, 40)
		"gradini": c.gradini = clampi(roundi(v), 2, 200); c.erase("grad_auto")
		"raccordo": c.raccordo = clampf(v, 1, 25)
		"sfuma": c.sfuma = clampf(v, 0, 12)
		_: c[k] = v
## livello sotto (2) o sopra (3) del muro: del punto scelto, o del punto più alto da terra
func _livello(c: Dictionary, i: int) -> float:
	if ed.sel_v >= 0 and ed.sel_v < c.punti.size(): return c.punti[ed.sel_v][i]
	var best: Array = c.punti[0]; for q in c.punti: if q[3] - q[2] > best[3] - best[2]: best = q
	return best[i]
func righe(c: Dictionary) -> Array:
	var R: Array = []
	var n := func(lab: String, k: String, v: float, un := "m", passi := [-1.0, -.1, .1, 1.0], quota := true) -> void: R.append({lab = lab, k = k, v = v, un = un, passi = passi, quota = quota})
	var b := func(l: Array) -> void: R.append({bot = l})
	var fa := func(f: Callable) -> Callable: return func() -> void: ed.fai(); f.call()
	var aspetto := func() -> void: b.call([["Aspetto: " + G.T_ASPETTI[int(c.get("aspetto", 0))], fa.call(func() -> void: c.aspetto = (int(c.get("aspetto", 0)) + 1) % 4)]])
	var cima := func() -> void: b.call([["In cima: " + str(c.get("cima", "muretto dove serve")), fa.call(func() -> void: c.cima = ed._ciclo(CIME, c.get("cima", "niente"), 1))]])
	var lar := [-1.0, -.5, .5, 1.0]
	match c.tipo:
		"t_piano":
			if c.get("quota2") == null: n.call("Quota", "quota", float(c.quota)); b.call([["Pareggia al bordo più alto", fa.call(func() -> void: _par = true)]])
			else: n.call("Quota A", "quota", float(c.quota)); n.call("Quota B", "quota2", float(c.quota2)); R.append({testo = "Pendenza %.1f%% (A e B: maniglie azzurre)" % (absf(float(c.quota2) - float(c.quota)) / maxf(.1, ed._v(c.da).distance_to(ed._v(c.a))) * 100)})
			b.call([["Bordo: " + BORDI[c.get("bordo", "muro")], fa.call(func() -> void: c.bordo = ed._ciclo(BORDI.keys(), c.get("bordo", "muro"), 1))]])
			if c.get("bordo", "muro") != "scarpata": aspetto.call(); cima.call()
			n.call("Raccordo", "raccordo", float(c.get("raccordo", 4)), "m", [-1.0, 1.0], false)
		"t_naturale": R.append({testo = "Niente muri: terreno liscio da bordo a bordo."}); R.append({testo = "Trascina i punti bianchi per allargarla."})
		"t_muro":
			b.call([["Togli muro", togli_muro.bind(c)]])
			var p: bool = ed.sel_v >= 0; R.append({testo = "Solo il punto rosso" if p else "Tutto il muro (o tocca un punto)"})
			n.call("Sopra", "sopra", _livello(c, 3)); n.call("Sotto", "sotto", _livello(c, 2)); R.append({testo = "Alto %.2f m" % (_livello(c, 3) - _livello(c, 2))})
			b.call([["Sopra in piano", fa.call(func() -> void: var h := _livello(c, 3); for q in c.punti: if c.get("sfuma") or q[3] - q[2] >= .06: q[3] = maxf(h, q[2]))], ["Gira il lato alto", fa.call(func() -> void: c.punti.reverse())]])
			aspetto.call(); cima.call()
			n.call("Estremi che scendono in", "sfuma", float(c.get("sfuma", 0)), "m", [-1.0, 1.0], false); n.call("Raccordo", "raccordo", float(c.get("raccordo", 8)), "m", [-1.0, 1.0], false)
			if p: b.call([["Togli il punto", ed.togli_vertice], ["Tutto il muro", func() -> void: ed.sel_v = -1]])
		"t_togli": b.call([["Scarpata", fa.call(func() -> void: c.come = "scarpata"), c.come == "scarpata"], ["Rampa", fa.call(func() -> void: c.come = "rampa"), c.come == "rampa"]])
		"t_varco":
			n.call("Larghezza", "larghezza", float(c.larghezza), "m", lar, false); b.call([["Rampa dolce", fa.call(func() -> void: c.come = "rampa"), c.come == "rampa"], ["Rampa corta", fa.call(func() -> void: c.come = "scarpata"), c.come != "rampa"]])
		"t_strada": n.call("Quota", "alza", float(c.base) + float(c.alza)); R.append({testo = "Prima %.2f m, adesso %+.2f m" % [float(c.base), float(c.alza)]}); n.call("Distanza del raccordo", "dist", float(c.dist), "m", [-5.0, 5.0], false)
		"strada":
			var q := quote_scala(c); n.call("Quota A", "qa", q[0]); n.call("Quota B", "qb", q[1]); n.call("Gradini", "gradini", float(c.get("gradini", 10)), "", [-5.0, -1.0, 1.0, 5.0], false)
			R.append({testo = "Alzata %.0f cm" % (absf(q[1] - q[0]) / maxf(1, float(c.get("gradini", 10))) * 100)}); n.call("Larghezza", "larghezza", float(c.get("larghezza", 2.5)), "m", lar, false); cima.call()
	var nota := [["Nota" + (" ✓" if c.get("commento") else ""), func() -> void: num = {nome = "Nota (per Claude)", v = str(c.get("commento", "")), testo = true, metti = func(t: String) -> void: ed.fai(); c.commento = t}],
		[{t_togli = "Rimetti il muro", t_varco = "Chiudi il varco", strada = "Togli la scala"}.get(c.tipo, "Com'era prima" if c.get("togli") else "Elimina"), func() -> void: ed.elimina(c)]]
	if c.tipo == "t_muro" and not c.get("togli"): nota.pop_back()  # un muro fatto qui: basta "Togli muro"
	b.call(nota); return R
func titolo(c: Dictionary) -> String: return {t_piano = "Pendenza" if c.get("quota2") != null else "Piano", t_muro = "Muro", t_togli = "Muro tolto", t_naturale = "Terrazza tolta", t_varco = "Varco", t_strada = "Quota strada", strada = "Scala"}.get(c.tipo, "")
func pannello(W: float, H: float, ins: Vector4, fondo: float) -> void: pannello_di(titolo(ed.sel), righe(ed.sel), W, H, ins, fondo)
## 0.13.7: lo usano tutti gli strumenti. Righe: {testo}, {bot = [[scritta, fn, acceso?]…]}, {pm = [scritta, meno, più]}, {lab, k, v, un, passi, quota}
var pan := Rect2()  # dov'è il pannello
func pannello_di(tit: String, R: Array, W: float, H: float, ins: Vector4, fondo: float) -> void:
	var c: Dictionary = ed.sel; var hud = ed.hud; var x: Ctx = hud.x
	var tot := 0.0; for q in R: tot += 20 if q.has("testo") else (47 if q.has("bot") or q.has("pm") else 66)
	var r: Rect2 = ed._pannello(W, H, ins, fondo, tot + 52)
	pan = r; var chi := str(c.get("id")) + str(ed.sel_v)
	if _visto != chi:  # appena scelto (lui, o un suo punto): se sta sotto il pannello la vista si sposta
		if not _visto.begins_with(str(c.get("id"))): hud.scroll["ed_terr"] = 0.0
		_visto = chi; ed._scopri(ed.perno_di(c), r, W, H)
	hud.rr(r, 12, "rgba(12,14,18,.94)", "rgba(255,255,255,.18)"); hud.hit(r, func(_p) -> void: pass)
	hud.t(tit, r.position.x + 10, r.position.y + 22, "800 15px Rubik", "#f2b632", 0, 1)
	var xr := Rect2(r.end.x - 44, r.position.y, 44, 44); hud.t("✕", xr.get_center().x, xr.get_center().y, "800 18px Rubik", "#f6f1e4", 1, 1); hud.hit(xr, func(_p) -> void: ed.sel = {}; ed.sel_v = -1; prendi = ""; ed._ridisegna_solo())
	var a := Rect2(r.position.x + 4, r.position.y + 44, r.size.x - 8, r.size.y - 48); var mx := maxf(0, tot - a.size.y)
	hud._scroll_max["ed_terr"] = mx; var sc: float = clampf(hud.scroll.get("ed_terr", 0.0), 0, mx); hud.scroll["ed_terr"] = sc
	hud.hits.append([a, func(_p) -> void: pass, "ed_terr"]); x.save(); x.begin_path(); x.rect(a.position.x, a.position.y, a.size.x, a.size.y); x.clip()
	var y := a.position.y - sc; var w := a.size.x - 8; var x0 := a.position.x + 4
	var dentro_y := func(yy: float) -> bool: return yy > a.position.y + 5 and yy < a.end.y - 5  # il testo non si ritaglia: o si vede intero o niente
	var bt := func(b: Rect2, lab: String, fn: Callable, on := false, col := "rgba(255,255,255,.12)", f := 13) -> void:
		if not b.intersects(a): return
		hud.rr(b, 9, "#7be38f" if on else col); var ff := f
		while ff > 9 and hud.tw(lab, "700 %dpx Rubik" % ff) > b.size.x - 6: ff -= 1
		if dentro_y.call(b.get_center().y): hud.t(lab, b.get_center().x, b.get_center().y, "700 %dpx Rubik" % ff, "#111" if on else "#f6f1e4", 1, 1)
		if b.intersects(a): hud.hit(b.intersection(a), func(_p) -> void: fn.call(); ed._ridisegna())
	for q in R:
		if q.has("testo"):
			if dentro_y.call(y + 10): hud.t(q.testo, x0 + 4, y + 10, "600 11px Rubik", "#c9c3b4", 0, 1)
			y += 20; continue
		if q.has("bot"):
			var bw: float = (w - 6 * (q.bot.size() - 1)) / q.bot.size()
			for k in q.bot.size(): var b: Array = q.bot[k]; bt.call(Rect2(x0 + k * (bw + 6), y, bw, 44), b[0], b[1], b.size() > 2 and b[2], "#c8322a" if b[0] == "Togli muro" else "rgba(255,74,61,.4)" if b[0] in ["Elimina", "Togli la scala"] else "rgba(255,255,255,.12)")
			y += 47; continue
		if q.has("pm"):
			if dentro_y.call(y + 22): hud.t(q.pm[0], x0 + 4, y + 22, "700 13px Rubik", "#f6f1e4", 0, 1)
			for k in 2: bt.call(Rect2(x0 + w - 98 + k * 50, y, 48, 44), ["−", "+"][k], q.pm[1 + k], false, "rgba(255,255,255,.12)", 18)
			y += 47; continue
		var vede: bool = dentro_y.call(y + 9)
		if vede: hud.t(q.lab, x0 + 4, y + 9, "700 12px Rubik", "#f6f1e4", 0, 1)
		var k: String = q.k; var v: float = q.v; var np: int = q.passi.size(); var lw := 44.0; var cx := x0; var fin := w - (48.0 if q.quota else 0.0)
		if q.quota: bt.call(Rect2(x0 + w - 44, y + 19, 44, 44), "⌖", func() -> void: prendi = "" if prendi == k else k; ed.avviso("Tocca il punto da cui prendere la quota"), prendi == k, "rgba(95,183,201,.28)", 18)
		if q.quota and vede: hud.t("prendi da un punto", x0 + w - 2, y + 9, "700 10px Rubik", "#5fb7c9", 2, 1)
		var metti := func(nv: float) -> void: ed.fai(); _metti_campo(c, k, nv)
		for i in np:
			if i == np / 2: bt.call(Rect2(cx, y + 19, fin - np * (lw + 4), 44), ("%.2f %s" if q.un == "m" and q.quota else ("%.1f %s" if q.un == "m" else "%.0f%s")) % [v, q.un], func() -> void: num = {nome = q.lab, v = "%.2f" % v if q.un == "m" else "%d" % v, metti = func(t: String) -> void: if t.replace(",", ".").is_valid_float(): metti.call(float(t.replace(",", ".")))}, false, "rgba(95,183,201,.28)", 14); cx += fin - np * (lw + 4) + 4 + 4
			var d: float = q.passi[i]; bt.call(Rect2(cx, y + 19, lw, 44), ("%+.1f" if absf(d) < 1 else "%+.0f") % d, func() -> void: metti.call(v + d)); cx += lw + 4
		y += 66
	x.restore()
	if mx > 4: hud.rr(Rect2(r.end.x - 5, a.position.y + sc / tot * a.size.y, 3, a.size.y * a.size.y / tot), 2, "rgba(255,255,255,.35)")
## numero o nota con la tastiera: in alto, così la tastiera del telefono non lo copre
func finestra_num(W: float, ins: Vector4) -> void:
	var hud = ed.hud; var w := minf(330, W - 20); var r := Rect2((W - w) / 2, ins.y + 8, w, 114); var chi = num
	hud.hit(Rect2(0, 0, W, hud.H), func(_p) -> void: pass); hud.rr(r, 12, "rgba(12,14,18,.98)", "#f2b632", 2); hud.t(num.nome, r.position.x + 12, r.position.y + 16, "800 14px Rubik", "#f2b632", 0, 1)
	ed._campo_voluto = true; ed._campo(true, Rect2(r.position.x + 10, r.position.y + 30, w - 20, 30), "num" + str(num.nome), num.v)
	if not num.get("pronto"): num.pronto = true; ed.campo.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT if num.get("testo") else LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL; ed.campo.grab_focus.call_deferred(); ed.campo.select_all.call_deferred()
	for k in 2:
		var b := Rect2(r.position.x + 10 + k * (w / 2 - 6), r.position.y + 64, w / 2 - 14, 44); hud.rr(b, 8, "#7be38f" if k else "rgba(255,255,255,.14)"); hud.t(["Annulla", "OK"][k], b.get_center().x, b.get_center().y, "800 14px Rubik", "#111" if k else "#f6f1e4", 1, 1)
		hud.hit(b, func(_p) -> void: if k and num == chi: num_ok() else: num_via())
func num_via() -> void: num = null; ed._campo(false); ed.campo.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
func num_ok() -> void: var f: Callable = num.metti; var t: String = ed.campo.text; num_via(); f.call(t); ed._ridisegna()

# ------------------------------------------------------------------ 0.13.8: le zone alzate o abbassate col pennello (velo e valore)
var _velo_giu := true
var velo: Array = []      # [riquadro px, m]
var velo_t: Array = []    # [posto (m), m]: il punto più alto o più basso di ogni macchia
func velo_agg() -> void:
	if not _velo_giu: return
	_velo_giu = false; velo = []; velo_t = []; var V := {}; var cs: float = G.TERR_CELL
	for s in G.strati_di(ed.elementi()):
		for k: Vector2i in s.c: V[k] = V.get(k, 0.0) + s.c[k] * G._scoperto((Vector2(k) + Vector2(.5, .5)) * cs / G.PXM, s.ord)
	var visti := {}
	for k: Vector2i in V:
		if absf(V[k]) < .05: continue
		velo.append([Rect2(Vector2(k) * cs, Vector2(cs, cs)), V[k]])
		if visti.has(k): continue
		var coda: Array = [k]; var top := k; visti[k] = 1
		while coda.size():
			var q: Vector2i = coda.pop_back(); if absf(V[q]) > absf(V[top]): top = q
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: var a := q + d; if not visti.has(a) and absf(V.get(a, 0.0)) >= .05 and V[a] * V[k] > 0: visti[a] = 1; coda.append(a)
		if absf(V[top]) >= .15: velo_t.append([(Vector2(top) + Vector2(.5, .5)) * cs / G.PXM, V[top]])
	velo_t.sort_custom(func(a, b) -> bool: return absf(a[1]) > absf(b[1]))
## le più grandi per prime: dove due scritte si coprono resta quella che conta
func velo_scritte() -> void:
	var hud = ed.hud; var W: float = hud.W; var H: float = hud.H; var forte := .15 if ed.metri_px() > 3 else .8; var fatti: Array = []
	for q in velo_t:
		if absf(q[1]) < forte or (q[0] * G.PXM).distance_to(Vector2(G.cam_x, G.cam_y)) > 4000: continue
		var p: Vector2 = ed.a_schermo(q[0]); if not Rect2(20, 60, W - 40, H - 120).has_point(p): continue
		var t := ("%+.1f m" % q[1]).replace(".", ","); var w: float = hud.tw(t, "800 13px Rubik") + 12; var r := Rect2(p.x - w / 2, p.y - 11, w, 22)
		if fatti.any(func(f: Rect2) -> bool: return f.intersects(r)): continue
		fatti.append(r); hud.rr(r, 8, "rgba(16,19,24,.8)"); hud.t(t, p.x, p.y, "800 13px Rubik", "#ffb066" if q[1] > 0 else "#8fc4ff", 1, 1)

# ------------------------------------------------------------------ disegno nel mondo (strato): altezze, muri in rosso, modifiche
func _altezze_avanza() -> void:
	var c := Vector2(G.cam_x, G.cam_y) / G.PXM; var m := clampf(maxf(ed.hud.W, ed.hud.H) / maxf(ed.metri_px(), .1) * 1.3, 40, 600)
	if _alt.is_empty() or not _alt.r.grow(-_alt.r.size.x * .18).has_point(c) or m > _alt.r.size.x * 1.3 or m < _alt.r.size.x * .4:
		_alt = {r = Rect2(c - Vector2(m, m) / 2, Vector2(m, m)), n = 160, img = Image.create_empty(160, 160, false, Image.FORMAT_RGBA8), tex = null, riga = 0}
	if _alt.riga >= _alt.n: return
	var t0 := Time.get_ticks_usec(); var p: float = _alt.r.size.x / _alt.n
	while _alt.riga < _alt.n and Time.get_ticks_usec() - t0 < 4000:
		for i in _alt.n: _alt.img.set_pixel(i, _alt.riga, colore(G.quota((_alt.r.position.x + (i + .5) * p) * G.PXM, (_alt.r.position.y + (_alt.riga + .5) * p) * G.PXM)))
		_alt.riga += 1
	if _alt.tex: _alt.tex.update(_alt.img)
	else: _alt.tex = ImageTexture.create_from_image(_alt.img)
	ed._ridisegna_solo()
## colore per altezza: gira ogni 24 m (si distinguono anche dislivelli piccoli), a fasce di un metro chiare e scure
static func colore(q: float) -> Color: return Color.from_hsv(fposmod(.66 - q / 24.0, 1.0), .75, .95 if posmod(floori(q), 2) else .75, .55)
func disegna(s: Node2D) -> void:
	var M: float = G.PXM
	if altezze and _alt.get("tex"): s.draw_texture_rect(_alt.tex, Rect2(_alt.r.position * M, _alt.r.size * M), false)
	var scala := maxf(1.0, 9.0 / maxf(ed.metri_px(), .1))  # da lontano le linee restano visibili
	for a in avvisi:
		var co := Color("#ff2222") if a.get("rosso") else Color("#ff2fd0")
		s.draw_arc(a.m * M, 14 * scala, 0, TAU, 20, co, 4 * scala); s.draw_line((a.m * M) - Vector2(0, 7) * scala, (a.m * M) + Vector2(0, 3) * scala, co, 4 * scala); s.draw_circle((a.m * M) + Vector2(0, 8) * scala, 2.4 * scala, co)
	if ed.sel.get("_sosp"): forma(s, ed.sel, Color("#ffd34d"), true)
	if letto: s.draw_circle(letto.m * M, 3.5 * scala, Color("#fff")); s.draw_arc(letto.m * M, 6 * scala, 0, TAU, 16, Color.BLACK, 2)
## 0.13.7: le linee stanno nel 3D (shaders/c3d_linea), larghe uguali sullo schermo: piene dove si vedono, tenui dove un palazzo o il
## terreno le coprono, mai invisibili. Due mesh: muri e modifiche (si rifà quando cambiano o ci si sposta), scelta (a ogni cambiamento)
var _lin: Array = []       # MeshInstance3D [muri, scelta]
var _lin_c := Vector2.INF
var _lin_k := ""
var _lin_sel := ""
var _lin_giu := true
func sporca_linee() -> void: _lin_giu = true
func linee() -> void:
	if not on3d(): return
	if _lin.is_empty() or not is_instance_valid(_lin[0]):
		_lin.clear(); _lin_giu = true; _lin_sel = "-"; var tenue := ShaderMaterial.new(); var piena := ShaderMaterial.new(); piena.shader = load("res://shaders/c3d_linea.gdshader")
		tenue.shader = Shader.new(); tenue.shader.code = piena.shader.code.replace("blend_mix;", "blend_mix, depth_test_disabled;"); tenue.set_shader_parameter("alfa", .4); tenue.render_priority = 100; piena.render_priority = 101; tenue.next_pass = piena
		for i in 2: var mi := MeshInstance3D.new(); mi.material_override = _mat_linea(tenue, i); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.extra_cull_margin = 16384.0; G.c3d.add_child(mi); _lin.append(mi)
	var dim := Vector2(ed.hud.W, ed.hud.H); var vic: float = G.c3d.cam.position.distance_to(G.c3d._pp(G.cam_x, G.cam_y)) * 1.15
	for mi in _lin: for m: ShaderMaterial in [mi.material_override, mi.material_override.next_pass]: m.set_shader_parameter("dim", dim); m.set_shader_parameter("vicino", vic)
	_lin[0].visible = attivo() or altezze; _lin[1].visible = not ed.sel.is_empty()
	var c := Vector2(G.cam_x, G.cam_y) / G.PXM; var R := clampf((dim.x + dim.y) / maxf(ed.metri_px(), .1), 90, 420)
	if _lin[0].visible and (_lin_giu or c.distance_to(_lin_c) > R * .3):
		_lin_giu = false; _lin_c = c; var S: Array = []
		for W: Dictionary in G.TMU:
			if not W.has("alto"):  # una volta per muro: linea semplificata e altezza
				var P: Array = []; W.alto = 0.0
				for k in range(0, W.p.size(), 5): P.append([W.p[k], W.p[k + 1], W.p[k + 2], W.p[k + 3]]); W.alto = maxf(W.alto, W.p[k + 3] - W.p[k + 2])
				W.lin = G.semplifica(P)
			if W.alto < .25 or absf(W.p[0] - c.x) + absf(W.p[1] - c.y) > R * 1.5 + W.u[-1]: continue
			S.append([W.lin.map(func(q) -> Array: return [q[0], q[1], q[3]]), Color("#ff2a1c"), clampf(2.5 + W.alto * .6, 3, 6)])
		for o in ed.elementi(): if e_mia(o) and not o.get("annullata") and o.tipo != "t_muro" and c.distance_to(ed._centro(o)) < R * 1.5: S.append_array(_contorni(o, Color("#ff9d3d"), 2.5))
		_lin[0].mesh = _nastri(S)
	if _lin[1].visible:
		var k := JSON.stringify(ed.sel) + str(ms)
		if k != _lin_sel: _lin_sel = k; _lin[1].mesh = _nastri(_contorni(ed.sel, Color("#ffd34d"), 4.5))
func _mat_linea(t: ShaderMaterial, i: int) -> ShaderMaterial:  # la scelta sta sopra ai muri rossi
	var m: ShaderMaterial = t.duplicate(); m.next_pass = t.next_pass.duplicate(); m.render_priority += i * 2; m.next_pass.render_priority += i * 2; return m
func via_linee() -> void:
	for mi in _lin: if is_instance_valid(mi): mi.queue_free()
	_lin.clear()
## linee [punti [x, y, quota], colore, larghezza] di una correzione; dove la quota non è scritta seguono il terreno a passi di due metri
func _contorni(c: Dictionary, col: Color, w: float) -> Array:
	var terra := func(P: Array, chiuso := false) -> Array:
		var out: Array = []; var n := P.size() if chiuso else P.size() - 1
		for i in n:
			var a: Vector2 = ed._v(P[i]); var b: Vector2 = ed._v(P[(i + 1) % P.size()]); var m := clampi(ceili(a.distance_to(b) / 2), 1, 60)
			for k in m + int(i == n - 1): var q := a.lerp(b, k / float(m)); out.append([q.x, q.y, G.quota(q.x * G.PXM, q.y * G.PXM) + G.scala_su(q.x * G.PXM, q.y * G.PXM)])
		return out
	match c.get("tipo"):
		"t_piano", "t_naturale":
			var L := [[terra.call(c.poligono, true), col, w]]
			if c.get("quota2") != null: L.append([terra.call([c.da, c.a]), Color("#5fb7c9"), w])
			return L
		"t_muro": return [[c.punti.map(func(q) -> Array: return [q[0], q[1], q[3]]), col, w], [c.punti.map(func(q) -> Array: return [q[0], q[1], q[2]]), Color(col, .7), w * .5]]
		"t_varco": return [[terra.call(range(16).map(func(k: int) -> Array: var v: Vector2 = ed._v(c.pos) + Vector2(float(c.larghezza) / 2, 0).rotated(k * TAU / 16); return [v.x, v.y]), true), col, w]]
		"t_strada": return c.tratti.map(func(T) -> Array: return [terra.call([T[0], T[1]]), Color(col, .25 + .7 * T[0][2]), w])
		"oggetto":
			if c.get("fine"): return [[terra.call([c.pos, c.fine]), col, w]]
			var m: Vector2 = G.misure_ogg(c); return [[terra.call([[-1, -1], [1, -1], [1, 1], [-1, 1]].map(func(q) -> Array: var v: Vector2 = ed._v(c.pos) + Vector2(q[0] * m.x, q[1] * m.y).rotated(float(c.get("angolo", 0))); return [v.x, v.y]), true), col, w * .7]]
		"portico": return [[terra.call([c.da, c.a]), col, w]]
	var P: Array = ed._punti(c)
	if P.size() < 2: return []
	if e_scala(c): P = Array(G.striscia(c.punti, float(c.get("larghezza", 2.5)) / 2)).map(func(v) -> Array: return [v.x, v.y]); return [[terra.call(P, true), col, w * .7]]
	return [[terra.call(P, ed._chiusa(c)), col, w * .8]]
func _nastri(S: Array) -> ArrayMesh:
	var V := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var C := PackedColorArray(); var o := Vector3(G.c3d.O.x, G.c3d.q0 - .12, G.c3d.O.y)
	for giro in 2:  # prima il bordo scuro, poi il colore
		for s in S:
			var col: Color = s[1] if giro else Color(0, 0, 0, .55 * s[1].a); var w: float = s[2] + (0.0 if giro else 2.5)
			for i in range(1, s[0].size()):
				var a := Vector3(s[0][i - 1][0], s[0][i - 1][2], s[0][i - 1][1]) - o; var b := Vector3(s[0][i][0], s[0][i][2], s[0][i][1]) - o
				if a.distance_squared_to(b) < .0001: continue
				var d := (b - a).normalized()
				for q in [[a, -1, -1], [a, 1, -1], [b, 1, 1], [a, -1, -1], [b, 1, 1], [b, -1, 1]]: V.append(q[0]); N.append(d); U.append(Vector2(q[1], w)); U2.append(Vector2(q[2] * .5, 0)); C.append(col)
	var m := ArrayMesh.new()
	if V.is_empty(): return m
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = U2; A[Mesh.ARRAY_COLOR] = C
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); return m
func forma(s: Node2D, c: Dictionary, col: Color, scelta := false) -> void:
	var M: float = G.PXM; var g := maxf(1.0, 9.0 / maxf(ed.metri_px(), .1)); var px := func(P: Array) -> PackedVector2Array: return PackedVector2Array(P.map(func(q) -> Vector2: return Vector2(q[0], q[1]) * M))
	match c.tipo:
		"t_piano", "t_naturale":
			var P: PackedVector2Array = px.call(c.poligono); if P.size() > 2 and not Geometry2D.triangulate_polygon(P).is_empty(): s.draw_colored_polygon(P, Color(col, .22 if scelta else .1))
			P.append(P[0]); s.draw_polyline(P, col, 3 * g)
			if c.get("quota2") != null: s.draw_line(ed._v(c.da) * M, ed._v(c.a) * M, Color("#5fb7c9"), 3 * g)
		"t_muro", "strada":
			var P: PackedVector2Array = px.call(c.punti); s.draw_polyline(P, col, (6 if c.tipo == "t_muro" else 3) * g)
			if c.tipo == "strada": var S: PackedVector2Array = px.call(Array(G.striscia(c.punti, float(c.get("larghezza", 2.5)) / 2)).map(func(v) -> Array: return [v.x, v.y])); S.append(S[0]); s.draw_polyline(S, col, 2)
			elif scelta:  # trattini verso il lato alto
				for i in P.size() - 1:
					var d := (P[i + 1] - P[i]).normalized(); var no := Vector2(-d.y, d.x) * 12; var l := P[i].distance_to(P[i + 1]); var t := 8.0
					while t < l: s.draw_line(P[i] + d * t, P[i] + d * t + no, col, 2); t += 16
		"t_togli": s.draw_dashed_line(ed._v(c.punti[0]) * M, ed._v(c.punti[0]) * M, col, 2); for i in range(1, c.punti.size()): s.draw_dashed_line(ed._v(c.punti[i - 1]) * M, ed._v(c.punti[i]) * M, col, 4, 8)
		"t_varco": s.draw_arc(ed._v(c.pos) * M, float(c.larghezza) / 2 * M, 0, TAU, 24, col, 3 * g)
		"t_strada":
			for T in c.tratti: s.draw_line(ed._v(T[0]) * M, ed._v(T[1]) * M, Color(col, .25 + .6 * T[0][2]), (5 if scelta else 3) * g)
			s.draw_circle(ed._v(c.pos) * M, 8 * g, col)
