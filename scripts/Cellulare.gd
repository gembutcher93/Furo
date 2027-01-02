extends RefCounted
## La schermata del cellulare, le notifiche e la chiamata in arrivo (0.14.0). Disegna con gli attrezzi dell'HUD (h);
## lo stato è in scripts/g/gs_cellulare.gd, colori e icone in data/cellulare.json.
var h: Control
var C: Dictionary
var ic := {}
var sfondo: Texture2D
var an := 0.0        # 0 chiuso, 1 aperto
var _ms := 0
var tab := 0         # Telefono: rubrica o recenti
var S := Rect2()     # schermo del telefono
const F14 := "600 14px Rubik"
const F14B := "800 14px Rubik"
const F15B := "800 15px Rubik"

func _init(hud: Control) -> void:
	h = hud; C = G.TEL.colori; sfondo = load(G.TEL.sfondo)
	for a in G.TEL.app: ic[a.id] = load(a.icona)
func visibile() -> bool: return G.tel_open or an > 0
func _nome_app(id: String) -> String:
	for a in G.TEL.app: if a.id == id: return a.nome
	return ""
func pallino(p: Vector2, n: int) -> void:
	h.x.fill_style = C.rosso; var s := str(mini(n, 99)); var w := maxf(18.0, h.tw(s, "800 12px Rubik") + 9)
	h.rr(Rect2(p.x - w / 2, p.y - 9, w, 18), 9, C.rosso); h.t(s, p.x, p.y, "800 12px Rubik", "#fff", 1, 1)
func icona(id: String, r: Rect2) -> void:
	if not ic.has(id): return
	var v := r.intersection(h._clip) if h._clip.has_area() else r  # le immagini non passano dal ritaglio di Ctx: si taglia qui
	if v.has_area(): var k: float = ic[id].get_width() / r.size.x; var o := (v.position - r.position) * k; h.x.draw_image_region(ic[id], o.x, o.y, v.size.x * k, v.size.y * k, v.position.x, v.position.y, v.size.x, v.size.y)
func faccia(chi: String, c: Vector2, r: float, nome := "") -> void:
	var sp: Dictionary = G.SPEAKERS.get(chi, {}); var n: String = nome if nome != "" else sp.get("n", "?"); var s := ""
	for p in n.split(" ", false): if s.length() < 2: s += p.substr(0, 1)
	h.x.fill_style = sp.get("c", C.accento); h.x.circle(c.x, c.y, r); h.t(s, c.x, c.y, "800 %dpx Rubik" % int(r * .8), "#15120a", 1, 1)
func tasto(r: Rect2, s: String, fn: Callable, col := "", fg := "#fff") -> void:
	h.rr(r, 12, col if col != "" else C.riga, C.linea if col == "" else null); h.t(s, r.get_center().x, r.get_center().y, F15B, fg, 1, 1); h.hit(r, fn)

# ------------------------------------------------------------------ il telefono
func disegna() -> void:
	var ora := Time.get_ticks_msec(); var dt := minf(.05, (ora - _ms) / 1000.0); _ms = ora
	an = clampf(an + (dt if G.tel_open else -dt) / .2, 0, 1)
	if an <= 0: return
	var x: Ctx = h.x; var W: float = h.W; var H: float = h.H; var ins: Vector4 = h.ins; var su := 1 - pow(1 - an, 3)
	x.fill_style = Color(.03, .03, .03, .5 * su); x.fill_rect(0, 0, W, H)
	if G.tel_open: h.blocco(Rect2(0, 0, W, H)); h.hit(Rect2(0, 0, W, H), func(_p) -> void: G.sfx("tick"); G.tel_chiudi())
	var alto := H - ins.y - ins.w - 14; var B: Rect2
	if W > H: var w := minf(alto * .64, 262.0); B = Rect2(W - ins.z - 26 - w, ins.y + 7, w, alto)
	else: var w := minf(W * .88, 370.0); var hh := minf(alto, w * 1.95); B = Rect2(W / 2 - w / 2, ins.y + 7 + (alto - hh) / 2, w, hh)
	B.position.y += (1 - su) * (H - B.position.y + 10)
	# scocca: tasti laterali, bordo metallico, corpo
	for q in [[-2.5, .2, .06], [-2.5, .29, .09], [B.size.x - 1.5, .24, .11]]: h.rr(Rect2(B.position.x + q[0], B.position.y + B.size.y * q[1], 4, B.size.y * q[2]), 2, C.tasti)
	var g := Ctx.linear(B.position.x, B.position.y, B.end.x, B.end.y); g.add_color_stop(0, C.bordo_luce); g.add_color_stop(.35, C.bordo); g.add_color_stop(.7, C.tasti); g.add_color_stop(1, C.bordo_luce)
	h.rr(B, 32, g); h.rr(B.grow(-2), 30, C.scocca)
	S = B.grow(-8)
	if G.tel_app != "": h.rr(S, 24, C.pagina)
	else:  # il ritaglio di Ctx non vale per le immagini: si prende il pezzo giusto e gli angoli li copre il bordo della scocca
		var k := maxf(S.size.x / sfondo.get_width(), S.size.y / sfondo.get_height()); var q := (S.size - Vector2(4, 4)) / k
		x.draw_image_region(sfondo, (sfondo.get_width() - q.x) / 2, (sfondo.get_height() - q.y) / 2, q.x, q.y, S.position.x + 2, S.position.y + 2, S.size.x - 4, S.size.y - 4)
		h.rr(S.grow(6), 30, null, C.scocca, 7.5)
	var pag := Rect2(S.position.x, S.position.y + 28, S.size.x, S.size.y - 28 - 26)  # tra la barra in alto e la barretta
	match G.tel_app:
		"": _casa(pag)
		"telefono": _telefono(_testa(pag))
		"messaggi": _messaggi(pag)
		"missioni": _missioni(_testa(pag))
		"soldi": _soldi(_testa(pag))
		"eventi": _eventi(_testa(pag))
		"giochi": _giochi(_testa(pag))
		"impostazioni": _impostazioni(_testa(pag))
	_barra()
	if G.tel_nota != "":
		var L: Array = h.a_capo(G.tel_nota, F14, S.size.x - 48); var r := Rect2(S.position.x + 12, pag.end.y - L.size() * 18 - 22, S.size.x - 24, L.size() * 18 + 16)
		h.rr(r, 12, C.accento); for i in L.size(): h.t(L[i], r.get_center().x, r.position.y + 17 + i * 18, F14, C.su_accento, 1, 1)
	# riflesso del vetro
	x.save(); x.begin_path(); x.round_rect(S.position.x, S.position.y, S.size.x, S.size.y, 24); x.clip()
	x.fill_style = "rgba(255,255,255,.028)"; x.begin_path(); x.move_to(S.position.x + S.size.x * .5, S.position.y); x.line_to(S.end.x, S.position.y); x.line_to(S.end.x, S.position.y + S.size.y * .42); x.line_to(S.position.x + S.size.x * .12, S.end.y); x.line_to(S.position.x, S.end.y); x.line_to(S.position.x, S.position.y + S.size.y * .75); x.close_path(); x.fill(); x.restore()
	# barretta: un passo indietro (zona di 44 punti, scende sotto il bordo del telefono)
	h.rr(Rect2(S.get_center().x - 38, S.end.y - 13, 76, 5), 2.5, "rgba(255,255,255,.75)")
	if G.tel_open: h.hit(Rect2(S.position.x, S.end.y - 26, S.size.x, 44), func(_p) -> void: G.tel_indietro())
	else:
		h.hits.clear()  # si sta chiudendo: il gioco riprende subito, niente tocchi qui
func _barra() -> void:
	var x: Ctx = h.x; var y := S.position.y + 15; h.t(G.ora_txt(), S.position.x + 20, y, F14B, C.testo, 0, 1)
	x.fill_style = "#000"; x.circle(S.get_center().x, y, 6.5); x.fill_style = "#1d2733"; x.circle(S.get_center().x, y, 3); x.fill_style = "rgba(160,200,255,.6)"; x.circle(S.get_center().x - 1, y - 1, 1)
	var bx := S.end.x - 46; var tacche := 1 if G.INT and G.INT.get("garage") else (2 if G.cur_district == "Campagna" else 4)
	for i in 4: x.fill_style = C.testo if i < tacche else "rgba(255,255,255,.28)"; x.fill_rect(bx - 22 + i * 5, y + 5 - (4 + i * 2.2), 3.4, 4 + i * 2.2)
	var c := 1.0 - fmod(G.time / 3600.0, .85)  # batteria: un'ora di gioco ne consuma quasi tutta
	h.rr(Rect2(bx + 2, y - 5, 21, 11), 3, null, C.testo, 1.2); x.fill_style = C.testo; x.fill_rect(bx + 24, y - 2, 2, 5); h.rr(Rect2(bx + 4, y - 3, 17 * c, 7), 1.5, C.testo if c > .2 else C.rosso)
## titolo della pagina con la freccia indietro; torna la parte sotto
func _testa(p: Rect2, titolo := "", chi := "") -> Rect2:
	h.x.fill_style = C.testata; h.x.fill_rect(p.position.x, p.position.y, p.size.x, 44)
	var cx := p.position.x + 24; var cy := p.position.y + 22; var x: Ctx = h.x
	x.stroke_style = C.accento; x.line_width = 3; x.join("round"); x.cap("round"); x.begin_path(); x.move_to(cx + 4, cy - 8); x.line_to(cx - 4, cy); x.line_to(cx + 4, cy + 8); x.stroke(); x.cap("butt")
	if chi != "": faccia(chi, Vector2(cx + 34, cy), 14)
	var sx := cx + (56.0 if chi != "" else 20.0)
	h.t(h._taglia(titolo if titolo != "" else _nome_app(G.tel_app), "800 17px Rubik", p.end.x - sx - 8), sx, cy, "800 17px Rubik", C.testo, 0, 1)
	h.hit(Rect2(p.position, Vector2(p.size.x, 44)), func(_q) -> void: G.tel_indietro())
	return Rect2(p.position.x, p.position.y + 44, p.size.x, p.size.y - 44)
## righe {h, draw(px, py, larghezza)} che scorrono col dito, con l'inerzia dell'HUD (stesse chiavi di scroll)
func lista(r: Rect2, key: String, righe: Array) -> void:
	var x: Ctx = h.x; var tot := 16.0
	for q in righe: tot += q.h
	h._scroll_max[key] = maxf(0, tot - r.size.y); var sc: float = clampf(h.scroll.get(key, 0.0), 0, h._scroll_max[key]); h.scroll[key] = sc
	h.hits.append([r, func(_p) -> void: pass, key])
	x.save(); x.begin_path(); x.rect(r.position.x, r.position.y, r.size.x, r.size.y); x.clip(); h._clip = r
	var y := r.position.y + 8 - sc; var n0: int = h.hits.size()
	for q in righe:
		if y + q.h > r.position.y and y < r.end.y: q.draw.call(r.position.x + 10, y, r.size.x - 20)
		y += q.h
	for i in range(h.hits.size() - 1, n0 - 1, -1):  # i pulsanti a metà sul bordo si toccano solo nella parte che si vede
		var v: Rect2 = (h.hits[i][0] as Rect2).intersection(r)
		if v.has_area(): h.hits[i][0] = v
		else: h.hits.remove_at(i)
	x.restore(); h._clip_ultimo = r; h._clip = Rect2()
	if tot > r.size.y: var bh := maxf(24, r.size.y * r.size.y / tot); h.rr(Rect2(r.end.x - 5, r.position.y + 4 + (r.size.y - 8 - bh) * sc / h._scroll_max[key], 3, bh), 1.5, "rgba(255,255,255,.4)")
func _titolo(s: String) -> Dictionary: return {h = 28.0, draw = func(px: float, py: float, _w: float) -> void: h.t(s, px + 2, py + 15, F14B, C.accento, 0, 1)}
func _testo(s: String, w: float, col := "", f := F14) -> Dictionary:
	var L: Array = h.a_capo(s, f, w - 24)
	return {h = L.size() * 18.0 + 6, draw = func(px: float, py: float, _w: float) -> void: for i in L.size(): h.t(L[i], px + 2, py + 11 + i * 18, f, col if col != "" else C.testo2, 0, 1)}
func _bott(s: String, fn: Callable, col := "", fg := "#fff") -> Dictionary: return {h = 52.0, draw = func(px: float, py: float, w: float) -> void: tasto(Rect2(px, py + 2, w, 44), s, fn, col, fg)}
## riga con faccina, due scritte e pulsante intero
func _riga(chi: String, a: String, b: String, fn: Callable, extra := Callable(), colb := "") -> Dictionary:
	return {h = 62.0, draw = func(px: float, py: float, w: float) -> void:
		var r := Rect2(px, py + 2, w, 56); h.rr(r, 14, C.riga)
		if chi != "": faccia(chi, Vector2(px + 28, r.get_center().y), 18)
		else: icona("mappa", Rect2(px + 12, r.get_center().y - 16, 32, 32))
		h.t(h._taglia(a, F15B, w - 60 - (34 if extra.is_valid() else 6)), px + 54, py + 20, F15B, C.testo, 0, 1); h.t(h._taglia(b, F14, w - 60 - (34 if extra.is_valid() else 6)), px + 54, py + 41, F14, colb if colb != "" else C.testo2, 0, 1)
		h.hit(r, fn)
		if extra.is_valid(): extra.call(Vector2(r.end.x - 20, r.get_center().y))}

# ------------------------------------------------------------------ le app
func _casa(p: Rect2) -> void:
	var col := 2 if h.W > h.H else 3; var A: Array = G.TEL.app; var n := ceili(A.size() / float(col))
	var cw := (p.size.x - 16) / col; var ch := minf(p.size.y / n, 116.0); var s := minf(ch - 26, 62.0); var y0 := p.position.y + maxf(0.0, (p.size.y - ch * n) * .35)
	for i in A.size():
		var c := Vector2(p.position.x + 8 + cw * (i % col + .5), y0 + ch * (i / col)); var r := Rect2(c.x - s / 2, c.y + 4, s, s)
		icona(A[i].id, r); h.x.stroke_style = "rgba(0,0,0,.85)"; h.x.line_width = 3; h.x.font(F14); h.x.text_align = 1; h.x.text_baseline = 1; h.x.stroke_text(A[i].nome, c.x, r.end.y + 11); h.t(A[i].nome, c.x, r.end.y + 11, F14, C.testo, 1, 1)
		var m: int = G.non_letti(A[i].id)
		if m: pallino(Vector2(r.end.x - 3, r.position.y + 4), m)
		h.hit(Rect2(c.x - cw / 2, c.y, cw, ch), func(_q) -> void: _apri(A[i].id))
func _apri(id: String) -> void:
	h.scroll["tel_" + id] = 0.0
	match id:
		"mappa":
			if G.INT: G.tel_nota = "Esci all'aperto per vedere la mappa"; G.sfx("hurt")
			else: G.tel_chiudi(); G.toggle_big()
		"zaino": G.bag_apri()
		_: G.tel_apri(id)
func _telefono(p: Rect2) -> void:
	for i in 2:
		var r := Rect2(p.position.x + 10 + i * (p.size.x - 20) / 2, p.position.y + 6, (p.size.x - 20) / 2, 44); h.rr(r, 12, C.riga if tab == i else null); h.t(["Rubrica", "Recenti"][i], r.get_center().x, r.get_center().y, F15B, C.accento if tab == i else C.testo2, 1, 1)
		h.hit(r, func(_q) -> void: tab = i; h.scroll["tel_telefono"] = 0.0; G.sfx("tick"))
	var R: Array = []
	if tab == 0:
		var L: Array = G.tel.contatti.duplicate(); L.sort_custom(func(a, b): return G.speaker_name(a) < G.speaker_name(b))
		for chi in L: R.append(_riga(chi, G.speaker_name(chi), "Chiama", func(_q) -> void: G.tel_chiama(chi), _cornetta))
		if L.is_empty(): R.append(_testo("Qui trovi chi conosci. Per ora nessuno.", p.size.x))
	else:
		for c in G.tel.recenti:
			var persa: bool = c.k == "persa"
			R.append(_riga(c.chi, G.speaker_name(c.chi), {persa = "Persa", fatta = "Fatta", ricevuta = "Ricevuta"}.get(c.k, "") + " · " + c.t, func(_q) -> void: G.tel_chiama(c.chi), _cornetta, "#ff7d70" if persa else ""))
			c.l = 1
		if R.is_empty(): R.append(_testo("Nessuna chiamata.", p.size.x))
	lista(Rect2(p.position.x, p.position.y + 54, p.size.x, p.size.y - 54), "tel_telefono", R)
func _cornetta(c: Vector2) -> void: icona("telefono", Rect2(c.x - 14, c.y - 14, 28, 28))
func _messaggi(pag: Rect2) -> void:
	var chi: String = G.tel_arg
	if chi == "":
		var p := _testa(pag); var R: Array = []; var K: Array = G.tel.msg.keys(); K.reverse()
		for k in K:
			var L: Array = G.tel.msg[k]
			if L.is_empty(): continue
			var nl := L.filter(func(m) -> bool: return not int(m.l)).size()
			R.append(_riga(k, G.speaker_name(k), ("Tu: " if int(L[-1].io) else "") + L[-1].x, func(_q) -> void: h.scroll["tel_chat"] = 1e9; G.tel_apri("messaggi", k), func(c: Vector2) -> void: if nl: pallino(c, nl)))
		if R.is_empty(): R.append(_testo("Nessun messaggio.", p.size.x))
		lista(p, "tel_messaggi", R); return
	var p := _testa(pag, G.speaker_name(chi), chi); var R: Array = []; var ult = null
	if G.tel.msg.get(chi, []).any(func(m) -> bool: return not int(m.l)): h.scroll["tel_chat"] = 1e9; G.tel_letti(chi)
	for m in G.tel.msg.get(chi, []):
		var io := bool(int(m.io)); var mw := p.size.x * .8; var L: Array = h.a_capo(m.x, F14, mw - 24); var w := 60.0
		for l in L: w = maxf(w, h.tw(l, F14))
		R.append({h = L.size() * 18.0 + 40, draw = func(px: float, py: float, cw: float) -> void:
			var r := Rect2(px + (cw - w - 24 if io else 0.0), py, w + 24, L.size() * 18 + 14); h.rr(r, 14, C.bolla_io if io else C.bolla_loro)
			for i in L.size(): h.t(L[i], r.position.x + 12, py + 16 + i * 18, F14, C.testo, 0, 1)
			h.t(m.t, r.end.x - 4 if io else r.position.x + 4, r.end.y + 11, F14, C.testo2, 2 if io else 0, 1)})
		ult = m
	if ult and not int(ult.io):
		for s in ult.get("r", []): R.append(_bott(s.t, func(_q) -> void: h.scroll["tel_chat"] = 1e9; G.tel_rispondi(chi, ult, s), C.accento, C.su_accento))
	lista(p, "tel_chat", R)
func _missioni(p: Rect2) -> void:
	var M: Dictionary = G.tel_missioni(); var R: Array = []; var w := p.size.x
	if G.sospesa:
		R.append(_titolo("DA RICHIAMARE")); R.append(_testo(G.sospesa.nome + " ti ha cercato.", w, C.testo)); R.append(_bott("Richiama", func(_q) -> void: G.tel_chiama(G.sospesa.chi), C.verde))
	R.append(_titolo("PRINCIPALE"))
	if M.ora:
		R.append(_testo(M.ora.t, w, C.testo, "800 16px Rubik")); R.append(_testo(M.ora.x, w))
		if G.MISS.size() and not G.MISS[0].get("segno"): var m: Dictionary = G.MISS[0]; R.append(_bott("Segna sulla mappa", func(_q) -> void: G.segna(m.t, m.d, m.x, m.y), C.accento, C.su_accento))
	else: R.append(_testo("Per ora niente. Le prossime arrivano qui, sul cellulare.", w))
	if M.side:
		R.append(_titolo("IN CORSO")); R.append(_testo(M.side.t, w, C.testo, "800 16px Rubik")); R.append(_testo(M.side.text, w)); var tg = M.side.get("target")
		if tg and tg.x: R.append(_bott("Segna sulla mappa", func(_q) -> void: G.segna(M.side.t, M.side.text, tg.x, tg.y)))
	if M.aperte.size():
		R.append(_titolo("SECONDARIE"))
		for q in M.aperte: R.append(_riga("", q.t, G.speaker_name(q.chi) + (" · " + q.zona if q.zona != "" else ""), func(_q) -> void: if q.p: G.segna(q.t, "Parla con " + G.speaker_name(q.chi), q.p.x, q.p.y)))
	if M.fatte.size():
		R.append(_titolo("FATTE"))
		for f in M.fatte: R.append(_testo("✓  " + f, w))
	lista(p, "tel_missioni", R)
func _soldi(p: Rect2) -> void:
	var R: Array = [{h = 74.0, draw = func(px: float, py: float, w: float) -> void:
		h.rr(Rect2(px, py, w, 66), 14, C.riga); h.t("Contanti", px + 14, py + 18, F14, C.testo2, 0, 1); h.t(h._euro(G.player.money) + " €", px + 14, py + 44, "800 24px Rubik", C.accento, 0, 1)}, _titolo("ULTIMI MOVIMENTI")]
	for m in G.tel.mov:
		R.append({h = 46.0, draw = func(px: float, py: float, w: float) -> void:
			var s: String = ("+" if m.n > 0 else "") + h._euro(int(m.n)) + " €"; h.t(s, px + w - 2, py + 13, F15B, "#6fd58c" if m.n > 0 else "#ff7d70", 2, 1)
			h.t(h._taglia(m.w, F14, w - h.tw(s, F15B) - 12), px + 2, py + 13, F14, C.testo, 0, 1); h.t(m.t, px + 2, py + 32, F14, C.testo2, 0, 1); h.x.fill_style = C.linea; h.x.fill_rect(px, py + 43, w, 1)})
	if G.tel.mov.is_empty(): R.append(_testo("Ancora nessun movimento.", p.size.x))
	lista(p, "tel_soldi", R)
func _giochi(p: Rect2) -> void:  # 0.15.1
	var R: Array = []
	for g in G.giochi():
		R.append(_testo(g.n, p.size.x, C.testo, "800 16px Rubik")); R.append(_testo(g.x, p.size.x))
		if g.no != "": R.append(_testo(g.no, p.size.x, C.accento))
		else: R.append(_bott("Gioca", func(_q) -> void: G.tel_chiudi(); g.fn.call(), C.verde))
	if R.is_empty(): R = [_testo("Ancora niente", p.size.x, C.accento, "800 20px Rubik"), _testo("Qui trovi i giochi che hai già provato in giro, per rifarli quando vuoi.", p.size.x)]
	lista(p, "tel_giochi", R)
func _eventi(p: Rect2) -> void:
	var R: Array = []
	for e in G.tel.eventi:
		e.l = 1; R.append(_testo(e.t, p.size.x, C.testo, "800 16px Rubik")); R.append(_testo(e.get("quando", "") + (" · " + e.dove if e.get("dove", "") != "" else ""), p.size.x, C.accento)); R.append(_testo(e.get("x", ""), p.size.x))
		if e.get("iscrizione"): R.append(_bott("Iscritto · annulla" if int(e.iscritto) else "Iscriviti", func(_q) -> void: G.evento_iscrivi(e), "" if int(e.iscritto) else C.verde))
	if R.is_empty(): R = [_testo("Presto", p.size.x, C.accento, "800 20px Rubik"), _testo("Qui ci saranno il calendario e le iscrizioni a tornei e campionati.", p.size.x)]
	lista(p, "tel_eventi", R)
func _impostazioni(p: Rect2) -> void:
	var sn := func(v: bool) -> String: return "sì" if v else "no"
	lista(p, "tel_impostazioni", [_bott("Silenzioso: " + sn.call(G.silenzioso()), func(_q) -> void: G.ls_set("furo_silenzioso", not G.silenzioso()); G.sfx("tick"), C.accento if G.silenzioso() else "", C.su_accento if G.silenzioso() else "#fff"),
		_testo("Niente suoneria e niente suono delle notifiche. La vibrazione resta.", p.size.x),
		_bott("Audio: " + sn.call(not G.muted), func(_q) -> void: G.set_muto(not G.muted)),
		_bott("Tutte le altre", func(_q) -> void: G.sfx("tick"); h.impost_open = true)])

# ------------------------------------------------------------------ sopra il gioco
func notifica() -> void:
	var n = G.notif
	if not n: return
	var a: float = minf(1, minf(n.t / .22, (G.NOTIF_S - n.t) / .22)); var w := minf(h.W * .92, 360.0); var r := Rect2(h.W / 2 - w / 2, h.ins.y + 10 - (1 - a) * 80, w, 60)
	h.rr(Rect2(r.position + Vector2(0, 3), r.size), 18, "rgba(0,0,0,.45)"); h.rr(r, 18, C.testata, C.linea); icona(n.app, Rect2(r.position.x + 11, r.position.y + 11, 38, 38))
	h.t(h._taglia(n.n, F15B, w - 76), r.position.x + 60, r.position.y + 20, F15B, C.testo, 0, 1); h.t(h._taglia(n.x, F14, w - 76), r.position.x + 60, r.position.y + 41, F14, C.testo2, 0, 1)
	h.hit(r, func(_p) -> void: G.tocca_notifica())
func chiamata() -> void:
	var w := minf(h.W * .92, 350.0); var r := Rect2(h.W / 2 - w / 2, 12 + h.ins.y, w, 126); var x: Ctx = h.x
	h.rr(Rect2(r.position + Vector2(0, 4), r.size), 24, "rgba(0,0,0,.5)"); h.rr(r, 24, C.testata, C.linea)
	var c := r.position + Vector2(38, 36); var on := fmod(h._t, 1.6) / 1.6
	x.stroke_style = Color(1, .8, .3, .5 * (1 - on)); x.line_width = 2; x.begin_path(); x.arc(c.x, c.y, 22 + 12 * on, 0, TAU); x.stroke()
	faccia(G._chi_e(G.call_who), c, 22, G.call_who)
	h.t(h._taglia(G.call_who, "800 18px Rubik", w - 90), r.position.x + 74, r.position.y + 26, "800 18px Rubik", C.testo, 0, 1); h.t("Chiamata in arrivo…", r.position.x + 74, r.position.y + 48, F14, C.testo2, 0, 1)
	var bw := (w - 36) / 2
	tasto(Rect2(r.position.x + 12, r.end.y - 56, bw, 44), "Rifiuta", func(_p) -> void: G.rifiuta_call(), C.rosso); tasto(Rect2(r.end.x - 12 - bw, r.end.y - 56, bw, 44), "Rispondi", func(_p) -> void: G.answer_call(), C.verde)
## l'icona nell'HUD, al posto dello zaino
func iconcina(c: Vector2, col) -> void:
	h.rr(Rect2(c.x - 7.5, c.y - 12.5, 15, 25), 4, null, col, 2); h.x.fill_style = col; h.x.circle(c.x, c.y - 8.5, 1.1); h.x.fill_rect(c.x - 3, c.y + 8, 6, 1.6)
