extends RefCounted
## 0.17.0: lo schermo della pallavolo (gze_pallavolo): tabellone, esito dei tocchi, barra della battuta, scelta dell'alzata, lezione,
## presentazione, fine set e tabellone finale, e la finestra dell'allenatore. h = Hud.
var h
func _init(hud) -> void: h = hud
func disegna() -> void:
	var K: Dictionary = G.pv; var m = K.m; var py: float = 10 + h.ins.y; var oriz: bool = h.W > h.H; var cx: float = h.W / 2
	var w := minf(320, h.W - 130); var r := Rect2(cx - w / 2, py, w, 46)
	if K.schermo != "fine" and K.turno != -2: h._pezzo("pv_punti", [m.punti.duplicate(), K.set.duplicate(), m.batte, K.avv[0], r], func() -> void:
		h.pannello(r)
		for s in 2:
			var q: Array = G.PV_NOI if s == 0 else K.avv; var y := r.position.y + 14 + s * 19
			h.rr(Rect2(r.position.x + 10, y - 6, 12, 12), 3, q[1]); h.t(q[0], r.position.x + 28, y, "800 12px Rubik", h.FG, 0, 1)
			if m.batte == s: h.x.fill_style = h.SUN; h.x.circle(r.end.x - 66, y, 4)
			if K.turno == 2: h.t(str(K.set[s]), r.end.x - 48, y, "700 12px Rubik", h.MUTED, 1, 1)
			h.t(str(m.punti[s]), r.end.x - 12, y, "800 17px Rubik", h.SUN if s == 0 else h.FG, 2, 1))
	h._pezzo("pv_pausa", [h.W], func() -> void:
		var q := Rect2(h.W - h.ins.z - 48, py, 38, 38); h.pannello(q); h.x.fill_style = h.FG; h.x.fill_rect(q.position.x + 12, q.position.y + 11, 5, 16); h.x.fill_rect(q.position.x + 21, q.position.y + 11, 5, 16)
		h.hit(q.grow(5), func(_p) -> void: G.set_pause(true)))
	var ya := py + (62 if K.turno != -2 else 14)
	if K.schermo == "" or K.schermo == "foto":
		if m.fase == "punto": _cartello(m.detto.x, ("Punto nostro" if m.detto.chi == 0 else "Punto loro") if K.turno != -2 else "", ya, h.SUN if m.detto.chi == 0 else "#ff8a7a")
		elif K.turno == -2: _lezione(m, ya)
		elif m.esito.size() and m.t - m.esito.t < .9: _cartello(m.esito.x, "", ya, {Perfetta = h.OK, Sporca = "#ff8a7a"}.get(m.esito.x.trim_suffix("!"), h.SUN))
		if m.momento == "servizio": _battuta(m)
		if m.momento == "alza": _alza(m)
	match K.schermo:
		"presenta": _presenta(K)
		"set": _finito_set(K)
		"fine": _fine(K)
		"imparato": _imparato()
func _cartello(a: String, b: String, y: float, col) -> void:
	var w: float = maxf(h.tw(a, "800 18px Rubik"), h.tw(b, "600 12px Rubik")) + 30; var q := Rect2(h.W / 2 - w / 2, y, w, 30 if b == "" else 46); h.rr(q, 12, "rgba(12,14,18,.72)")
	h.t(a, h.W / 2, y + 15, "800 18px Rubik", col, 1, 1); if b != "": h.t(b, h.W / 2, y + 34, "600 12px Rubik", "#fff4dc", 1, 1)
## barra: verde = battuta buona da fermo, arancio = in salto (più forte e più rischiosa)
func _battuta(m) -> void:
	var w := 220.0; var r := Rect2(h.W / 2 - w / 2, h.H - h.ins.w - (64 if h.W > h.H else 190), w, 16); h.rr(r.grow(4), 10, "rgba(12,14,18,.72)"); var k := w / 1.6
	h.rr(r, 6, "rgba(255,255,255,.14)"); h.rr(Rect2(r.position.x + .68 * k, r.position.y, .24 * k, 16), 2, "#3fae5a"); h.rr(Rect2(r.position.x + 1.13 * k, r.position.y, .24 * k, 16), 2, "#e0782b")
	if m.carica >= 0: h.rr(Rect2(r.position.x + m.carica * k - 2, r.position.y - 5, 5, 26), 2, "#ffffff")
	h.t("Tieni premuto BATTI e lascia nel verde" if m.carica <= 1.0 else "In salto: lascia nell'arancio", h.W / 2, r.position.y - 16, "700 12px Rubik", "#fff4dc", 1, 1)
func _alza(m) -> void:
	var c := Vector2(h.W / 2, h.H - h.ins.w - (74 if h.W > h.H else 220)); var poche: bool = m.qual == 0
	for z in [["sx", "Sinistra", Vector2(-92, 0)], ["ce", "Centro", Vector2(0, -26)], ["dx", "Destra", Vector2(92, 0)], ["se", "Seconda linea", Vector2(0, 26)]]:
		var no: bool = poche and z[0] in ["ce", "se"]; var on: bool = (m.scelta if m.scelta != "" else "sx") == z[0]; var w: float = h.tw(z[1], "800 13px Rubik") + 22; var q := Rect2(c.x + z[2].x - w / 2, c.y + z[2].y - 12, w, 24)
		h.rr(q, 12, h.SUN if on and not no else "rgba(12,14,18,.72)"); h.t(z[1], q.get_center().x, q.get_center().y, "800 13px Rubik", "#16130c" if on and not no else ("rgba(255,255,255,.28)" if no else "#fff4dc"), 1, 1)
func _lezione(m, y: float) -> void:
	var s: String = {servizio = "Tieni premuto BATTI e lascialo nel verde", ricevi = "Sta cadendo nel cerchio: mettiti lì col joystick e premi BAGHER quando si stringe", alza = "Scegli a chi alzare col joystick: sinistra, centro, destra o indietro", attacca = "Salta mentre la palla scende" if m.prem < 0 else "Adesso COLPISCI! Il joystick decide dove", mura = "Attaccano loro: spostati davanti alla palla e salta con MURO"}.get(m.momento, "Guarda l'anello giallo: è il giocatore che comandi")
	var w := minf(400, h.W - 120); var R: Array = h.a_capo(s, "700 15px Rubik", w - 24); var q := Rect2(h.W / 2 - w / 2, y, w, 16 + 19 * R.size()); h.rr(q, 12, "rgba(12,14,18,.78)")
	for i in R.size(): h.t(R[i], h.W / 2, y + 17 + i * 19, "700 15px Rubik", "#fff4dc", 1, 1)
	h.bottone(Rect2(h.ins.x + 10, 10 + h.ins.y, 84, 38), "Salta", func(_p) -> void: G.pv.schermo = "imparato", false, "800 14px Rubik")
func _fondo(w: float, hh: float) -> Rect2:
	h.blocco(Rect2(0, 0, h.W, h.H)); h.x.fill_style = "rgba(6,8,12,.45)"; h.x.fill_rect(0, 0, h.W, h.H); w = minf(w, h.W - 24); hh = minf(hh, h.H - 16)
	var r := Rect2(h.W / 2 - w / 2, h.H / 2 - hh / 2, w, hh); h.pannello(r, 16); return r
func _squadre(r: Rect2, y: float, K: Dictionary) -> void:
	var c: float = h.W / 2
	for s in 2:
		var q: Array = G.PV_NOI if s == 0 else K.avv; var x := c + (-1 if s == 0 else 1) * r.size.x * .26
		h.x.fill_style = q[1]; h.x.circle(x, y, 13); h.t(q[0], x, y + 26, "800 13px Rubik", h.FG, 1, 1)
func _presenta(K: Dictionary) -> void:
	var r := _fondo(390, 236); var c: float = h.W / 2; var y := r.position.y
	h.t("LEZIONE" if K.turno == -2 else ("AMICHEVOLE" if K.turno == -1 else G.PV_TURNI[K.turno].to_upper()), c, y + 30, "400 20px Bungee", h.SUN, 1, 1); _squadre(r, y + 72, K); h.t("contro", c, y + 72, "600 12px Rubik", h.MUTED, 1, 1)
	h.t("Una ricezione, un'alzata, una schiacciata: 40 secondi" if K.turno == -2 else ("Al meglio dei tre set" if K.turno == 2 else "Un set ai 15, due punti di vantaggio"), c, y + 128, "600 13px Rubik", h.FG, 1, 1)
	h.t("Comandi chi ha l'anello giallo", c, y + 148, "600 13px Rubik", h.MUTED, 1, 1); h.bottone(Rect2(r.position.x + 20, r.end.y - 58, r.size.x - 40, 42), "In campo", func(_p) -> void: G.pv_inizia(), true)
func _finito_set(K: Dictionary) -> void:
	var r := _fondo(360, 200); var c: float = h.W / 2; var p: Array = K.parz[-1]
	h.t("SET %s" % ("NOSTRO" if p[0] > p[1] else "LORO"), c, r.position.y + 34, "400 22px Bungee", h.SUN, 1, 1); h.t("%d - %d" % p, c, r.position.y + 76, "800 30px Rubik", h.FG, 1, 1); h.t("Set: %d a %d" % K.set, c, r.position.y + 108, "600 14px Rubik", h.MUTED, 1, 1)
	h.bottone(Rect2(r.position.x + 20, r.end.y - 58, r.size.x - 40, 42), "Prossimo set", func(_p) -> void: G.pv_altro_set(), true)
func _fine(K: Dictionary) -> void:
	var r := _fondo(420, 340); var c: float = h.W / 2; var y := r.position.y
	h.t("VITTORIA!" if K.vinta else "SCONFITTA", c, y + 30, "400 24px Bungee", h.SUN if K.vinta else "#ff8a7a", 1, 1); _squadre(r, y + 66, K)
	h.t(" · ".join(K.parz.map(func(p) -> String: return "%d-%d" % p)), c, y + 66, "800 %dpx Rubik" % (30 if K.parz.size() == 1 else 15), h.FG, 1, 1); y += 118
	for k in [["servizio", "Ace e battute"], ["attacco", "Attacchi"], ["muro", "Muri"], ["errore", "Errori avversari"]]:
		h.t(k[1], c, y, "600 13px Rubik", h.MUTED, 1, 1); for s in 2: h.t(str(K.conti[s].get(k[0], 0)), c + (-1 if s == 0 else 1) * r.size.x * .26, y, "800 15px Rubik", h.FG, 1, 1)
		y += 23
	h.t("Premio: %d €" % G.pv_premio(K.turno, K.vinta), c, y + 10, "800 15px Rubik", h.OK, 1, 1); h.bottone(Rect2(r.position.x + 20, r.end.y - 56, r.size.x - 40, 42), "Avanti", func(_p) -> void: G.pv_chiudi(), true)
func _imparato() -> void:
	var r := _fondo(360, 190); var c: float = h.W / 2; h.t("SAI GIOCARE", c, r.position.y + 34, "400 22px Bungee", h.SUN, 1, 1)
	h.t("Il resto viene da sé: guarda l'anello giallo", c, r.position.y + 70, "600 13px Rubik", h.FG, 1, 1); h.t("e ascolta la palla.", c, r.position.y + 88, "600 13px Rubik", h.FG, 1, 1)
	h.bottone(Rect2(r.position.x + 20, r.end.y - 58, r.size.x - 40, 42), "Finito", func(_p) -> void: G.pv_st.n = maxi(1, int(G.pv_st.n)); G.pv_chiudi(); G.pv_chiede = true, true)
## la domanda dell'allenatore
func chiede() -> void:
	var nuovo: bool = int(G.pv_st.n) == 0; var r := _fondo(370, 330); var c: float = h.W / 2; var y := r.position.y; var tu: int = G.pv_st.turno
	h.t("PALLAVOLO", c, y + 30, "400 22px Bungee", h.SUN, 1, 1)
	var yy := y + 56; for s in h.a_capo("Sei contro sei, un set ai 15. Torneo di tre partite: premi %d, %d e %d €. Amichevole %d €. Chi perde prende %d €." % [G.pv_premio(0, true), G.pv_premio(1, true), G.pv_premio(2, true), G.pv_premio(-1, true), G.pv_premio(0, false)], "600 13px Rubik", r.size.x - 40): h.t(s, c, yy, "600 13px Rubik", h.FG, 1, 1); yy += 18
	var B := [["Torneo · " + G.PV_TURNI[tu].to_lower(), func(_p) -> void: G.pv_parti(tu), not nuovo], ["Amichevole", func(_p) -> void: G.pv_parti(-1), false], ["Impara in 40 secondi", func(_p) -> void: G.pv_parti(-2), nuovo], ["Non adesso", func(_p) -> void: G.pv_chiede = false; G.sfx("tick"), false]]
	if nuovo: B = [B[2], B[0], B[1], B[3]]
	for i in 4: h.bottone(Rect2(r.position.x + 20, r.end.y - 196 + i * 47, r.size.x - 40, 40), B[i][0], B[i][1], B[i][2], "800 15px Rubik")
