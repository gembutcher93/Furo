extends RefCounted
## 0.16.0: lo schermo del torneo (gzb_torneo). Al posto dell'HUD di sempre: resistenza, scudo e arma a sinistra, vivi e timer della zona,
## minimappa col cerchio, avvisi; poi conto alla rovescia, "Fuori", classifica e iscrizione da Grodde. h = Hud.
var h
func _init(hud) -> void: h = hud
func _mmss(s: float) -> String: var n := ceili(maxf(0, s)); return "%d:%02d" % [n / 60, n % 60]

func disegna() -> void:
	var K: Dictionary = G.torneo; var P = G.player; var X: Dictionary = P.x_.g; var Z: Dictionary = K.z; var oriz: bool = h.W > h.H
	var px: float = 10 + h.ins.x; var py: float = 10 + h.ins.y
	# resistenza, scudo, arma
	var chi = K.vista if K.vista != null else P; var Y: Dictionary = chi.x_.g; var W: Dictionary = G.WEAPONS[chi.weapon]
	h._pezzo("t_stato", [ceili(chi.hp), ceili(Y.scudo), chi.weapon, G.carico(chi), G.scorta(chi), chi.x_.get("ric", 0.0) > 0, Y.n], func() -> void:
		h.pannello(Rect2(px, py, 150, 62)); var x = h.x
		for b in [[py + 9, Y.scudo / G.SCUDO_MAX, "#4fb4ff"], [py + 21, chi.hp / 100.0, h.SUN if chi.hp > 35 else "#ff5a4a"]]:
			h.rr(Rect2(px + 9, b[0], 132, 8), 4, "rgba(128,128,128,.35)"); if b[1] > 0: h.rr(Rect2(px + 9, b[0], maxf(8, 132 * clampf(b[1], 0, 1)), 8), 4, b[2])
		h.t(W.n if K.vista == null else Y.n, px + 9, py + 46, "800 12px Rubik", h.FG, 0, 1)
		h.t("ricarica" if chi.x_.get("ric", 0.0) > 0 else ("%d" % G.carico(chi) + ("" if W.k == "g_pistola" else " · %d" % G.scorta(chi))), px + 141, py + 46, "800 12px Rubik", h.MUTED if chi.x_.get("ric", 0.0) > 0 else h.FG, 2, 1))
	# vivi, fuori, zona
	var vivi: int = G.torneo_vivi(); var st: String = "La zona si chiude" if Z.f >= G.ZONE.size() - 1 and Z.st == "stringe" else ("Si stringe" if Z.st == "stringe" else "Zona tra"); var sec := ceili(Z.t)
	var r := Rect2(h.W / 2 - 112, py, 224, 40) if oriz else Rect2(px, py + 68, 224, 40)
	if K.schermo != "fine": h._pezzo("t_zona", [vivi, X.fuori, st, sec], func() -> void:
		h.pannello(r); var c := r.get_center().y
		h.t(str(vivi), r.position.x + 12, c - 5, "800 18px Rubik", h.FG, 0, 1); h.t("vivi", r.position.x + 12, c + 11, "600 10px Rubik", h.MUTED, 0, 1)
		h.t(str(int(X.fuori)), r.position.x + 54, c - 5, "800 18px Rubik", h.SUN, 0, 1); h.t("fuori da te", r.position.x + 54, c + 11, "600 10px Rubik", h.MUTED, 0, 1)
		h.t(_mmss(Z.t), r.end.x - 12, c - 5, "800 18px Rubik", "#ff6fa0" if Z.st == "stringe" else h.FG, 2, 1); h.t(st, r.end.x - 12, c + 11, "600 10px Rubik", h.MUTED, 2, 1))
	# minimappa e pausa
	var md := 118.0; var mr := Rect2(h.W - h.ins.z - 10 - md, py, md, md); h._mini_on = true; h._mini_r = mr; h._mini_tonda = int(h.tema.get("mappa", 0)) == 1
	h._pezzo("t_pausa", [oriz], func() -> void:
		if not h._mini_tonda: h.rr(mr, 14 * h.RAGGIO, null, h.LINE, 2)
		var q := Rect2(mr.position.x - 46, py, 38, 38); h.pannello(q); h.x.fill_style = h.FG; h.x.fill_rect(q.position.x + 12, q.position.y + 11, 5, 16); h.x.fill_rect(q.position.x + 21, q.position.y + 11, 5, 16)
		h.hit(q.grow(5), func(_p) -> void: G.set_pause(true)))
	# avvisi a sinistra, sotto i riquadri
	var A: Array = K.avvisi.filter(func(a) -> bool: return K.t - a.t < 4.5); var ay: float = py + (74 if oriz else 120)
	h._pezzo("t_avvisi", A.map(func(a) -> String: return a.x), func() -> void:
		for i in A.size():
			var w: float = h.tw(A[i].x, "600 12px Rubik") + 16; h.rr(Rect2(px, ay + i * 22, w, 19), 8, "rgba(12,14,18,.62)"); h.t(A[i].x, px + 8, ay + i * 22 + 10, "600 12px Rubik", "#fff4dc", 0, 1))
	var D = K.get("detto"); var da: float = K.t - D.t if D != null else 99.0; var giu := 0.0
	if da < 2.6:
		var dw: float = maxf(h.tw(D.a, "800 16px Rubik"), h.tw(D.b, "600 12px Rubik")) + 28; giu = 34.0 if D.b == "" else 48.0
		var q := Rect2(h.W / 2 - dw / 2, (py + 48) if oriz else h.H * .17, dw, giu - 4); h.x.global_alpha = clampf((2.6 - da) * 3, 0, 1); h.rr(q, 12, "rgba(12,14,18,.72)"); h.t(D.a, h.W / 2, q.position.y + 15, "800 16px Rubik", h.SUN, 1, 1)
		if D.b != "": h.t(D.b, h.W / 2, q.position.y + 33, "600 12px Rubik", "#fff4dc", 1, 1)
		h.x.global_alpha = 1.0
	if K.fase == "gioco" and not X.out:
		var me := Vector2(P.x, P.y); var dn: float = me.distance_to(Z.n) - Z.nr
		if X.fz or dn > 0: h._freccia({x = Z.n.x, y = Z.n.y}, "#ffffff" if not X.fz else "#ff3d7f", 52, 15, -9, -3, 10)
		if X.fz or (Z.st == "stringe" and dn > 0):
			var s: String = ("FUORI ZONA · " if X.fz else "Zona sicura a ") + "%d m" % ceili((me.distance_to(Z.c) - Z.r if X.fz else dn) / 10.0)
			var w: float = h.tw(s, "800 15px Rubik") + 26; var q := Rect2(h.W / 2 - w / 2, ((py + 48) if oriz else h.H * .17) + giu, w, 28); h.rr(q, 12, "#c2255c" if X.fz else "rgba(12,14,18,.72)"); h.t(s, h.W / 2, q.get_center().y, "800 15px Rubik", "#fff", 1, 1)
		var c = G.scambio(P)
		if c != null: var s: String = "A terra: " + (G.WEAPONS[G.arma_i(c.v)].n if c.k == "arma" else G.ABIL[c.v][0]); var w: float = h.tw(s, "800 13px Rubik") + 20; h.rr(Rect2(h.W / 2 - w / 2, h.H * .70, w, 24), 10, "rgba(12,14,18,.72)"); h.t(s, h.W / 2, h.H * .70 + 12, "800 13px Rubik", "#fff4dc", 1, 1)
	if K.fase == "via":
		h.t(str(ceili(K.conta)), h.W / 2, h.H * .30, "400 64px Bungee", h.SUN, 1, 1); h.t(G.ARENE[K.arena][0], h.W / 2, h.H * .30 + 44, "800 16px Rubik", "#fff4dc", 1, 1)
	if K.vista != null and K.schermo == "":
		var s: String = "Guardi " + Y.n; h.t(s, h.W / 2, h.H - h.ins.w - 74, "800 15px Rubik", "#fff4dc", 1, 1); h.bottone(Rect2(h.W / 2 - 70, h.H - h.ins.w - 60, 140, 46), "Esci", func(_p) -> void: G.torneo_chiudi())
	match K.schermo:
		"fuori": _fuori(K, X)
		"fine": _fine(K, X)

func _fondo(w: float, hh: float) -> Rect2:
	h.blocco(Rect2(0, 0, h.W, h.H)); h.x.fill_style = "rgba(6,8,12,.45)"; h.x.fill_rect(0, 0, h.W, h.H); w = minf(w, h.W - 24); hh = minf(hh, h.H - 16)
	var r := Rect2(h.W / 2 - w / 2, h.H / 2 - hh / 2, w, hh); h.pannello(r, 16); return r
func _fuori(K: Dictionary, X: Dictionary) -> void:
	var r := _fondo(330, 214); var c: float = h.W / 2; var p: int = G.torneo_premio(int(X.pos))
	h.t("FUORI!", c, r.position.y + 38, "400 30px Bungee", h.SUN, 1, 1); h.t("%d° posto su 12 · %d fuori" % [X.pos, X.fuori], c, r.position.y + 72, "800 15px Rubik", h.FG, 1, 1)
	if p > 0: h.t("Premio %d €" % p, c, r.position.y + 96, "800 15px Rubik", h.OK, 1, 1)
	elif X.ultimo != null: h.t("Ti ha colpito " + X.ultimo.x_.g.n, c, r.position.y + 96, "600 13px Rubik", h.MUTED, 1, 1)
	h.bottone(Rect2(r.position.x + 20, r.end.y - 96, r.size.x - 40, 38), "Guarda la fine", func(_p) -> void: G.sfx("tick"); G.guarda_fine(), true); h.bottone(Rect2(r.position.x + 20, r.end.y - 50, r.size.x - 40, 38), "Esci", func(_p) -> void: G.torneo_chiudi())
func _fine(K: Dictionary, X: Dictionary) -> void:
	var r := _fondo(380, 330 if h.H < h.W else 372); var y := r.position.y + 30; var c: float = h.W / 2; var n := 5 if h.H < h.W else 7; var passo := 27.0
	h.t("HAI VINTO!" if X.pos == 1 else "CLASSIFICA", c, y, "400 24px Bungee", h.SUN, 1, 1); y += 30
	var L: Array = K.classifica.slice(0, n); if int(X.pos) > n: L[n - 1] = G.player
	for o in L:
		var g: Dictionary = o.x_.g; var io: bool = o == G.player
		if io: h.rr(Rect2(r.position.x + 12, y - 12, r.size.x - 24, 25), 8, "rgba(242,182,50,.20)")
		h.x.fill_style = g.col; h.x.circle(r.position.x + 64, y, 6); var f := "800 14px Rubik" if io else "600 14px Rubik"
		h.t("%d°" % g.pos, r.position.x + 46, y, f, h.FG, 2, 1); h.t(g.n, r.position.x + 80, y, f, h.FG, 0, 1); h.t("%d fuori" % g.fuori, r.end.x - 24, y, f, h.MUTED, 2, 1); y += passo
	var p: int = G.torneo_premio(int(X.pos)); h.t("Premio: %d €" % p if p else "Niente premio stavolta", c, y + 8, "800 15px Rubik", h.OK if p else h.MUTED, 1, 1)
	h.bottone(Rect2(r.position.x + 20, r.end.y - 56, r.size.x - 40, 42), "Torna in paese", func(_p) -> void: G.torneo_chiudi(), true)
func iscrizione() -> void:
	var r := _fondo(360, 236); var c: float = h.W / 2; var gratis: bool = G.player.money < G.QUOTA_T and int(G.torneo_st.n) == 0
	h.t("TORNEO DI GRODDE", c, r.position.y + 32, "400 20px Bungee", h.SUN, 1, 1)
	var y := r.position.y + 62
	for s in h.a_capo("Dodici persone, circa cinque minuti. Arena di oggi: %s. Premi: %d, %d e %d €." % [G.ARENE[int(G.torneo_st.n) % 3][0], G.torneo_premio(1), G.torneo_premio(2), G.torneo_premio(3)], "600 14px Rubik", r.size.x - 40): h.t(s, c, y, "600 14px Rubik", h.FG, 1, 1); y += 20
	h.bottone(Rect2(r.position.x + 20, r.end.y - 100, r.size.x - 40, 40), "Gioca gratis, offre Grodde" if gratis else "Iscriviti · %d €" % G.QUOTA_T, func(_p) -> void: G.iscrizione = false; G.torneo_parti(), true)
	h.bottone(Rect2(r.position.x + 20, r.end.y - 50, r.size.x - 40, 38), "Non adesso", func(_p) -> void: G.iscrizione = false; G.sfx("tick"))
