extends Control
## HUD, pannelli e menu della web app (head.html + tail.html + le parti di storia che toccano il DOM), disegnati a mano
## con le misure CSS: la finestra base è alta 412 come il telefono, quindi 1 unità = 1 px CSS.
## Ogni fotogramma si ridisegna tutto (come hud() e storyDrawScreen) e si registrano le zone toccabili.

# G0.13: colori dal tema scelto (scripts/Tema.gd); quelli della web app sono lo stile "Classica"
var PANEL := "rgba(16,19,24,.74)"
var LINE := "rgba(255,255,255,.16)"
var SUN := "#f2b632"
var FG := "#f6f1e4"
var MUTED := "#b9b2a2"
var OK := "#7be38f"
var TENUE := "rgba(255,255,255,.65)"
var CARTA := "#16181b"
var CELLA := "#22252a"
var CELLA2 := "#0e0f11"
var SU_ACC := "#111"   # testo sopra il colore d'accento
var TITOLO := "Bungee"
var RAGGIO := 1.0
const Tema := preload("res://scripts/Tema.gd")
var tema := {}         # configurazione (Tema.pulisci)
func applica_tema(c = null) -> void:
	tema = Tema.pulisci(c if c != null else G.ls_get("furo_tema", null))
	var k := Tema.colori(tema)
	PANEL = k.PANEL; LINE = k.LINE; SUN = k.SUN; FG = k.FG; MUTED = k.MUTED; OK = k.OK; TENUE = k.TENUE
	CARTA = k.CARTA; CELLA = k.CELLA; CELLA2 = k.CELLA2; SU_ACC = k.TESTO_SU_ACC; TITOLO = k.TITOLO; RAGGIO = k.RAGGIO
	_tema_n += 1
	var cm = get_node_or_null("../Comandi")
	if cm: cm.tema = tema; cm.SUN = SUN
func salva_tema() -> void: G.ls_set("furo_tema", tema.duplicate()); applica_tema(tema)
func nuova_disp() -> bool: return int(tema.get("disp", 0)) == 1
const DANGER := "#ff4a3d"

var x: Ctx
var _it: RID
var hits: Array = []   # [Rect2, Callable], l'ultimo sta sopra
var ins := Vector4.ZERO
var touch := false
var W := 915.0
var H := 412.0
var tl_open := false
var nome_edit: LineEdit
var scroll := {}       # chiave del pannello -> scorrimento
var _drag_from = null
var _drag_key := ""
var _drag_start := 0.0
var _press_pos := Vector2.ZERO
var _moved := 0.0
# 0.13.1: scorrimento che parte anche da un pulsante, inerzia, fine corsa
const SUBITO := "!subito"
const BLOCCO := "!blocco"   # terzo elemento di una voce di hits: parte al tocco anche sopra una scheda (giro dell'anteprima 3D, slider)
var _scroll_max := {}     # chiave -> scorrimento massimo dell'ultimo disegno
var _premuto_r := Rect2() # pulsante premuto in attesa del rilascio (si illumina)
var _traccia: Array = [] # [usec, y] degli ultimi 100 ms del trascinamento
var _iner_key := ""
var _iner_v := 0.0        # px/s
var _ferma := false       # il tocco ha fermato l'inerzia: al rilascio non preme niente
var _clip_ultimo := Rect2()  # parte visibile dell'ultima scheda (prove)
var tap_n := 0            # pulsanti eseguiti dal tocco (prova automatica)
var big_ptr := {}
var big_last = null
var slider_drag := false
var _t := 0.0
var stemma: Texture2D
var _solo3d := "--solo3d" in OS.get_cmdline_user_args()

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_it_mini = Ctx.nuovo_item()
	RenderingServer.canvas_item_set_parent(_it_mini, get_canvas_item())
	xm = Ctx.new(_it_mini)
	_it = Ctx.nuovo_item()
	RenderingServer.canvas_item_set_parent(_it, get_canvas_item())
	x = Ctx.new(_it); _x0 = x; xs = _nuovo_strato()
	RenderingServer.canvas_item_set_draw_index(_it_mini, 0); RenderingServer.canvas_item_set_draw_index(_it, 2); RenderingServer.canvas_item_set_draw_index(xs.item, 1000)
	touch = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	nome_edit = LineEdit.new(); nome_edit.max_length = 18; nome_edit.placeholder_text = "Il tuo nome"; nome_edit.visible = false
	nome_edit.add_theme_font_override("font", Furo.font_rubik(600)); nome_edit.add_theme_font_size_override("font_size", 17)
	var sb := StyleBoxFlat.new(); sb.bg_color = Ctx.col("#0e0f11"); sb.border_color = Ctx.col(LINE); sb.set_border_width_all(1); sb.set_corner_radius_all(10); sb.content_margin_left = 12; sb.content_margin_right = 12
	nome_edit.add_theme_stylebox_override("normal", sb); nome_edit.add_theme_stylebox_override("focus", sb)
	nome_edit.virtual_keyboard_enabled = true; nome_edit.virtual_keyboard_show_on_focus = true
	nome_edit.text_submitted.connect(func(tx: String) -> void:
		nome_edit.release_focus()
		if campo_scopo == "codice":
			if G.cv_submit(tx): nome_edit.text = ""
		else: G.creator_start(tx))
	nome_edit.focus_exited.connect(func() -> void: DisplayServer.virtual_keyboard_hide())
	nome_edit.z_index = 1; add_child(nome_edit)  # sopra i pannelli (xs)
	ed = load("res://scripts/Editor.gd").new(); ed.hud = self; ed.name = "Editor"; add_child(ed); G.ed = ed  # G0.12
	stemma = load("res://assets/logo/furo-stemma-menu.png")  # già senza fondo grigio (tools: preparato con PIL)

## i PNG del logo hanno lo sfondo grigio: si toglie al caricamento come keyOut della web app
static func _senza_grigio(t: Texture2D) -> Texture2D:
	if t == null: return null
	var img := t.get_image()
	if img.is_compressed(): img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var c0 := img.get_pixel(2, 2)
	if c0.a < 0.5: return t
	for j in img.get_height():
		for i in img.get_width():
			var c := img.get_pixel(i, j)
			var d := absf(c.r - c0.r) + absf(c.g - c0.g) + absf(c.b - c0.b)
			if d < 0.09: img.set_pixel(i, j, Color(c.r, c.g, c.b, 0))
			elif d < 0.18: img.set_pixel(i, j, Color(c.r, c.g, c.b, (d - 0.09) / 0.09))
	return ImageTexture.create_from_image(img)

func _area() -> void:
	var sa := DisplayServer.get_display_safe_area(); var ws := DisplayServer.window_get_size()
	if ws.x <= 0 or sa.size.x <= 0: ins = Vector4.ZERO; return
	var k := size.x / ws.x
	ins = Vector4(maxf(0, sa.position.x) * k, maxf(0, sa.position.y) * k, maxf(0, ws.x - sa.end.x) * k, maxf(0, ws.y - sa.end.y) * k)
	if not DisplayServer.is_touchscreen_available(): ins = Vector4.ZERO

## L'HUD di gioco si ridisegna a 30 Hz: un fotogramma il resto dell'HUD, quello dopo la minimappa (su un suo elemento sotto).
## Menu, intro e schermata iniziale restano a 60. Toccare funziona sempre: le zone restano quelle dell'ultimo disegno.
var hud_us := 0
## 0.13.4: quando finiscono caricamento, viaggio o risveglio il mondo nuovo si apre da nero: dietro ci stanno i primi fotogrammi lunghi e
## i blocchi della città che mancano (al massimo 3 s)
var _nero: ColorRect
var _velo_a := 0.0
var _velo_t := 0.0
var _coperto := false
var _int_prima = null
func _dissolvi() -> void:
	var cop: bool = G.fade_txt != "" or G.msg_text != "" or not G.started or G.menu_on()
	if _coperto and not cop: _velo_a = 1.0; _velo_t = 0.0
	if G.INT != _int_prima:  # 0.14.2: entrando in un locale i mobili si preparano dietro il nero
		if G.INT != null and G.c3d and G.c3d.attiva and G.started: _velo_a = 1.0; _velo_t = .1
		_int_prima = G.INT
	_coperto = cop
	if _nero == null:
		_nero = ColorRect.new(); _nero.color = Color.BLACK; _nero.mouse_filter = Control.MOUSE_FILTER_IGNORE; _nero.z_index = 50; add_child(_nero); _nero.set_anchors_preset(Control.PRESET_FULL_RECT)
	_nero.visible = _velo_a > 0; _nero.modulate.a = _velo_a
	if _velo_a <= 0: return
	var dt := minf(.05, get_process_delta_time()); _velo_t += dt
	if _velo_t < .15 or (_velo_t < 1.5 and G.INT != null and G.c3d and G.c3d.attiva and not G.c3d.mobili_pronti()) or (_velo_t < 3.0 and G.c3d and G.c3d.attiva and not G.c3d.blocchi_pronti()): return
	_velo_a -= dt / .35
var _fase := 0
func _process(dt: float) -> void:
	visible = not G.prove.has("hud")
	if not visible: hud_us = 0; return
	var t0 := Time.get_ticks_usec()
	_t += dt
	if G.loaded and G.started and not G.ed_riapri.is_empty(): ed.apri(G.ed_riapri.get("cam")); G.ed_riapri = {}
	var lento: bool = G.loaded and G.started and not G.menu_on() and not G.ed_on
	_fase = (_fase + 1) % 2 if lento else 0
	if _fase == 0: _ridisegna()
	else: _disegna_mini()
	_alza_per_tastiera()
	_inerzia(dt)
	if dbg_on: _campiona()
	_dissolvi()
	hud_us = Time.get_ticks_usec() - t0
	G.pp["hud"] = G.pp.get("hud", 0) + hud_us
func _ridisegna() -> void:
	W = size.x; H = size.y; _area()
	G.bW = W; G.bH = H
	x = _x0
	RenderingServer.canvas_item_clear(_it); x.reset(); hits.clear()
	RenderingServer.canvas_item_clear(xs.item); xs.reset()
	for k in _pz: _pz[k].usato = false
	_nome_vis = false; _mini_on = false
	_disegna()
	if _premuto_r.has_area(): rr(_premuto_r, 12.0 * RAGGIO, "rgba(255,255,255,.18)")
	x.flush(); x = _x0; x.flush()
	for q in _pz.values():
		if q.usato != q.vis: q.vis = q.usato; RenderingServer.canvas_item_set_visible(q.x.item, q.vis)
	if not _mini_on and _mini_k != 0: _mini_k = 0; RenderingServer.canvas_item_clear(_it_mini); RenderingServer.canvas_item_set_visible(xf.item, false)
	# il campo del nome si mostra/nasconde solo quando cambia: nasconderlo toglie il fuoco e Android chiude la tastiera
	if nome_edit.visible != _nome_vis:
		nome_edit.visible = _nome_vis
		if not _nome_vis: nome_edit.release_focus()
## 0.13.3: l'HUD di gioco è a pezzi, ognuno col suo elemento: si ridisegna solo quando cambia la sua chiave (tutto quello che ci si
## legge dentro). Sotto ci sono frecce, notte e scritte 3D (_x0, a ogni giro), sopra pannelli e finestre (xs)
var _pz := {}     # nome -> {x, k, hits, usato, vis}
var _x0: Ctx
var xs: Ctx
var xf: Ctx       # freccia della minimappa
var _mini_k := 0
var _tema_n := 0
func _nuovo_strato() -> Ctx:
	var it := Ctx.nuovo_item(); RenderingServer.canvas_item_set_parent(it, get_canvas_item())
	return Ctx.new(it)
func _pezzo(nome: String, chiave: Array, fn: Callable) -> void:
	if not _pz.has(nome): _pz[nome] = {x = _nuovo_strato(), k = 0, hits = [], usato = false, vis = true}; RenderingServer.canvas_item_set_draw_index(_pz[nome].x.item, 3)
	var q: Dictionary = _pz[nome]; q.usato = true
	var k := hash([chiave, W, H, ins, _tema_n, _x0.oversample])
	if k != q.k:
		q.k = k; var h0 := hits; var x0 := x
		hits = []; x = q.x; x.oversample = _x0.oversample
		RenderingServer.canvas_item_clear(x.item); x.reset(); fn.call(); x.flush()
		q.hits = hits; hits = h0; x = x0
	hits.append_array(q.hits)
func _disegna() -> void:
	if tema.is_empty(): applica_tema()
	if not G.loaded:
		if G.menu_on(): _menu()  # schermata iniziale, intro e menu mentre la mappa si carica
		return
	if G.menu_on(): _menu(); return
	if G.started and G.ed_on:
		ed.disegna()
		if dbg_on: _versione()  # 0.13.7: la versione sta nel menu ⋯ dell'editor
		return
	if G.started:
		_schermo()
		_hud()
		if G.ed_prova and not G.pause_open:  # G0.12: dopo "Prova qui" si torna all'editor da qui
			var r := Rect2(W / 2 - 60, ins.y + 10, 120, 36); rr(r, 12, "rgba(16,19,24,.84)", SUN, 2); t("✎ Editor", r.get_center().x, r.get_center().y, "800 15px Rubik", SUN, 1, 1)
			hit(r, func(_p) -> void: G.ed_prova = false; ed.apri(G.ed_cam))
			var ra := Rect2(r.end.x + 8, r.position.y, 84, 36); rr(ra, 12, "rgba(16,19,24,.84)", "rgba(255,255,255,.3)", 1); t("🚗 Auto", ra.get_center().x, ra.get_center().y, "800 14px Rubik", "#f6f1e4", 1, 1)  # 0.13.6: per provare anche a guidare
			if G.player.in_car == null and not G.INT: hit(ra, func(_p) -> void: var q := G.free_spot_near(G.player.x + 30, G.player.y); G.cars.append(G.make_car(q.x, q.y, 0.0, "", "#e8c13a")))
	x = xs; xs.oversample = _x0.oversample
	if G.iscrizione and G.started and not G.dlg_open and not G.pause_open:
		if _ht == null: _ht = preload("res://scripts/HudTorneo.gd").new(self)
		_ht.iscrizione()
	if G.pv_chiede and G.started and G.pv == null and not G.dlg_open and not G.pause_open and G.fade_txt == "":  # 0.17.0
		if _hv == null: _hv = preload("res://scripts/HudPallavolo.gd").new(self)
		_hv.chiede()
	_sovrapposti()
	_versione()
	if fps_on() and not cr_open: _fps()

var _it_mini: RID
var xm: Ctx
var _mini_on := false
var _mini_r := Rect2()
var _mini_tonda := false
func _disegna_mini() -> void:
	if not _mini_on: return
	var mr := _mini_r
	if xf == null:
		xf = _nuovo_strato(); RenderingServer.canvas_item_set_draw_index(xf.item, 1); G.freccia_mini(xf); xf.flush()
	RenderingServer.canvas_item_set_visible(xf.item, true)
	RenderingServer.canvas_item_set_transform(xf.item, Transform2D(G.player.a, Vector2.ONE * mr.size.x / 236.0, 0, mr.get_center()))
	var k := hash([mr, _mini_tonda, _tema_n, xm.oversample, G.chiave_mini(mr.size.x)])
	if k == _mini_k: return
	var tm := Time.get_ticks_usec(); _mini_k = k; RenderingServer.canvas_item_clear(_it_mini); xm.reset()
	xm.save(); xm.begin_path()
	if _mini_tonda: xm.arc(mr.get_center().x, mr.get_center().y, mr.size.x / 2, 0, TAU)
	else: xm.round_rect(mr.position.x, mr.position.y, mr.size.x, mr.size.y, 14 * RAGGIO)
	xm.clip()
	xm.translate(mr.position.x, mr.position.y); G.draw_mini(xm, mr.size.x); xm.restore()
	xm.flush(); G.ev_t("minimappa", tm, 2.0)

# ------------------------------------------------------------------ pannello di debug: 5 tocchi veloci sulla versione in basso a sinistra
var dbg_on := false
var _tocchi: Array = []
var _campioni: Array = []  # [ms, dt ms, update µs, render µs] degli ultimi 2 s
func _versione() -> void:
	var s := "v" + Furo.VERSIONE
	var r := Rect2(ins.x + 2, H - ins.w - 18, tw(s, "600 10px Rubik") + 14, 18)
	t(s, r.position.x + 7, r.get_center().y, "600 10px Rubik", "rgba(255,255,255,.35)", 0, 1)
	hit(r, func(_p) -> void:
		var ora := Time.get_ticks_msec()
		_tocchi.append(ora); _tocchi = _tocchi.filter(func(v): return ora - v < 1500)
		if _tocchi.size() >= 5:
			_tocchi.clear(); dbg_on = not dbg_on
			RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), dbg_on))
	if not dbg_on: return
	var ora := Time.get_ticks_msec()
	var med := 0.0; var peg := 0.0; var up := 0.0; var re := 0.0; var hu := 0.0
	for c in _campioni: med += c[1]; peg = maxf(peg, c[1]); up += c[2]; re += c[3]; hu += c[4]
	var n := maxf(1, _campioni.size()); med /= n; up /= n * 1000.0; re /= n * 1000.0; hu /= n * 1000.0
	var vp := get_viewport().get_viewport_rid()
	var righe := [
		"%d fps" % Engine.get_frames_per_second(),
		"fotogramma %.1f ms · peggiore %.1f" % [med, peg],
		"logica %.1f · mondo %.1f · HUD %.1f ms" % [up, re, hu],
		"GPU %.1f ms · CPU render %.1f ms" % [RenderingServer.viewport_get_measured_render_time_gpu(vp), RenderingServer.viewport_get_measured_render_time_cpu(vp)],
		"%d draw call · %d triangoli" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)],
		_tri3d(),
		"auto %d · pedoni %d · personaggi 3D %d" % [G.cars.size(), G.peds.size(), G.c3d.n_pers if G.c3d and G.c3d.attiva else 0],
		"%s · %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()]]
	var pr := Rect2(ins.x + 10, H - ins.w - 30 - righe.size() * 15 - 10, 270, righe.size() * 15 + 10)
	rr(pr, 8, "rgba(0,0,0,.7)")
	for i in righe.size(): t(righe[i], pr.position.x + 8, pr.position.y + 5 + i * 15 + 7, "600 11px Rubik", "#7be38f", 0, 1)
	_debug_tasti(Vector2(pr.position.x, pr.position.y - 6))
func _tri3d() -> String:  # G0.11: triangoli della città 3D per tipo (migliaia)
	if not G.c3d or not G.c3d.attiva: return "città 3D spenta"
	var t: Dictionary = G.c3d.triangoli()
	return "k tri: pal %.0f tet %.0f suo %.0f pers %.0f auto %.0f ogg %.0f" % [t.palazzi / 1000.0, t.tetti / 1000.0, t.suolo / 1000.0, t.personaggi / 1000.0, t.auto / 1000.0, t.oggetti / 1000.0]
## 0.14.3: un'insegna è dietro un palazzo? I raggi costavano metà dell'HUD: la risposta vale 0,3 s e se ne rifà una per disegno (le nuove subito)
var _ins := {}; var _ins_fatte := 0
func _coperta(e: Dictionary, su: float) -> bool:
	var k := Vector2(e.x, e.y); var v: Array = _ins.get(k, []); var ora := Time.get_ticks_msec()
	if v.is_empty() or (ora - v[1] > 300 and _ins_fatte < 1) or ora - v[1] > 1500:
		if _ins.size() > 200: _ins.clear()
		_ins_fatte += 1; v = [G.c3d.coperto(G.c3d._pp(e.x, e.y, su)), ora]; _ins[k] = v
	return v[0]
## G0.11: fumetti e nomi della città 3D, sopra la testa giusta (G.testo3d li raccoglie mentre si disegna il mondo)
func _scritte3d() -> void:
	_ins_fatte = 0
	var L: Array = G.scritte3d
	if L.is_empty(): return
	var ultimo := 0
	for e in L: ultimo = maxi(ultimo, e.f)
	L = L.filter(func(e): return e.f == ultimo); G.scritte3d = L.duplicate()  # restano quelle dell'ultimo disegno del mondo
	if not G.c3d or not G.c3d.attiva: G.scritte3d.clear(); return
	x.text_align = 1; x.text_baseline = 1
	for e in L:
		var su: float = e.su if e.get("su", -1.0) >= 0.0 else {fumetto = 3.75, nome = 3.5, testo = 3.3, excl = 4.0, mobile = 1.0}[e.tipo]
		var p: Vector2 = G.c3d.a_schermo(e.x, e.y, su, Vector2(W, H))
		if p.x < -80 or p.y < -40 or p.x > W + 80 or p.y > H + 40: continue
		if e.tipo == "insegna" and (Vector2(e.x - G.player.x, e.y - G.player.y).length() > 300 or _coperta(e, su)): continue
		match e.tipo:
			"fumetto":
				x.font("600 13px Rubik"); var L2 := a_capo(e.t, "600 13px Rubik", minf(240.0, W - 40)); var bw := 0.0
				for l in L2: bw = maxf(bw, tw(l, "600 13px Rubik"))
				bw += 18; var bh := L2.size() * 17 + 10.0
				var bx := clampf(p.x, bw / 2 + 6, W - bw / 2 - 6); var by := clampf(p.y - bh / 2 - 24, bh / 2 + 4, H - bh / 2 - 4)
				rr(Rect2(bx - bw / 2, by - bh / 2, bw, bh), 9, "rgba(250,247,240,.96)")
				x.fill_style = "rgba(250,247,240,.96)"; x.begin_path(); x.move_to(p.x - 6, by + bh / 2 - 1); x.line_to(p.x + 6, by + bh / 2 - 1); x.line_to(p.x, by + bh / 2 + 9); x.fill()
				for i in L2.size(): t(L2[i], bx, by - bh / 2 + 13 + i * 17, "600 13px Rubik", "#1b1b1e", 1, 1)
			"excl":
				var py := p.y + sin(G.time * 4) * 3
				x.fill_style = "#f2b632"; x.circle(p.x, py, 11); x.stroke_style = "#111"; x.line_width = 1.5; x.begin_path(); x.arc(p.x, py, 11, 0, TAU); x.stroke()
				t("!", p.x, py + 1, "900 16px Rubik", "#111", 1, 1)
			"insegna":  # 0.13.1: nomi dei locali sopra la porta, sempre dritti verso lo schermo
				x.font("800 11px Rubik"); x.line_width = 3.5; x.stroke_style = "rgba(0,0,0,.8)"; x.stroke_text(e.t, p.x, p.y)
				t(e.t, p.x, p.y, "800 11px Rubik", e.col if e.col != "" else "#fff6dc", 1, 1)
			"mobile":  # G0.13: nomi dei mobili e scritte degli interni, piccoli e chiari sopra il mobile
				x.font("700 11px Rubik"); x.line_width = 3; x.stroke_style = "rgba(0,0,0,.75)"; x.stroke_text(e.t, p.x, p.y)
				t(e.t, p.x, p.y, "700 11px Rubik", e.col if e.col != "" else "rgba(255,255,255,.92)", 1, 1)
			_:
				var f := "800 13px Rubik" if e.tipo == "nome" else "800 12px Rubik"
				x.font(f); x.line_width = 4; x.stroke_style = "rgba(0,0,0,.8)"; x.stroke_text(e.t, p.x, p.y)
				t(e.t, p.x, p.y, f, e.col if e.col != "" else "#fff", 1, 1)
## il rapporto dell'ultima prova, in alto a destra
func _rapporto(pv: Node) -> void:
	# 0.13.3: tutto dentro lo schermo: righe a capo, e il carattere si rimpicciolisce finché ci sta in altezza
	var w := minf(W - 20 - ins.x - ins.z, 560.0); var hm := H - 20 - ins.y - ins.w
	var fs := 9.0; var righe: Array = a_capo(pv.corto, "500 9px Rubik", w - 16)
	while righe.size() * (fs + 2) + 12 > hm and fs > 6.0: fs -= .5; righe = a_capo(pv.corto, "500 %.1fpx Rubik" % fs, w - 16)
	var lh := fs + 2; var h := minf(hm, righe.size() * lh + 12)
	var r := Rect2(W - w - 10 - ins.z, 10 + ins.y, w, h)
	hit(r, func(_q) -> void: pv.mostra = false)
	rr(r, 8, "rgba(0,0,0,.82)")
	for k in righe.size():
		var y := r.position.y + 8 + k * lh
		if y > r.end.y - 4: break
		t(righe[k], r.position.x + 8, y + 4, "500 %.1fpx Rubik" % fs, "#e8e8e8", 0, 1)
## tasti del pannello di debug (dal basso verso l'alto, sopra il pannello)
var prova: Node  # G0.12: Prova prestazioni (scripts/ProvaPrestazioni.gd)
func prova_prestazioni() -> Node:
	if not prova: prova = preload("res://scripts/ProvaPrestazioni.gd").new(); add_child(prova)
	return prova
var _ultima: Node
var auto_p: Node  # 0.13.4: Prova automatica (scripts/ProvaAutomatica.gd)
func prova_automatica() -> Node:
	if not auto_p: auto_p = preload("res://scripts/ProvaAutomatica.gd").new(); add_child(auto_p)
	return auto_p
func _debug_tasti(p: Vector2) -> void:
	var pv := prova_prestazioni(); var pa := prova_automatica()
	if pa.attiva: t("Prova automatica: %s · un tocco la ferma" % pa.fase, p.x, p.y - 14, "700 12px Rubik", "#7be38f", 0, 1); return
	if pv.attiva:
		t("Prova prestazioni: tappa %d di %d · %s" % [pv.i + 1, pv.TAPPE.size(), pv.TAPPE[mini(pv.i, pv.TAPPE.size() - 1)].n], p.x, p.y - 14, "700 12px Rubik", "#7be38f", 0, 1)
		var fe: Rect2 = pv.r_ferma(); rr(fe, 23, "#e8463c", "rgba(255,255,255,.6)", 2); t("Ferma la prova", fe.get_center().x, fe.get_center().y, "700 15px Rubik", "#fff", 1, 1); return
	var ult: Node = pa if pa.rapporto != "" and _ultima == pa else pv  # il rapporto dell'ultima prova fatta
	if ult.rapporto != "" and ult.mostra: _rapporto(ult)
	var L0 := [["Prova automatica (3 min)", func(_q) -> void: _ultima = pa; pa.avvia()], ["Prova prestazioni (%d s)" % pv.durata(), func(_q) -> void: _ultima = pv; pv.avvia()]]
	if ult.rapporto != "": L0.append(["Condividi rapporto", func(_q) -> void: ult.condividi()])
	for i in L0.size():
		var stretto := p.x + 440 > W - ins.z - 6  # 0.13.3: in verticale non ci stanno di fianco, vanno sopra
		var r := Rect2(p.x + (0 if stretto else 240), p.y - (i + 1 + (5 if stretto and G.c3d else 0)) * 30, 200, 26)
		rr(r, 8, "rgba(0,0,0,.7)", SUN); t(L0[i][0], r.get_center().x, r.get_center().y, "700 11px Rubik", SUN, 1, 1); hit(r, L0[i][1])
	if not G.c3d: return
	var L := [["Manichino 3D: " + ("sì" if G.c3d.dbg_manichino else "no"), func(_q) -> void: G.c3d.dbg_manichino = not G.c3d.dbg_manichino],
		["GemButcher a caso", func(_q) -> void: G.c3d.gem_casuale()], ["GemButcher vero", func(_q) -> void: G.c3d.gem_vero()],
		["Fumo subito", func(_q) -> void: G.fumo_start()], ["Alcol subito", func(_q) -> void: G.NT.alc = .95],
		["Battuta di caccia", func(_q) -> void: G.caccia_prova()],
		["Torneo", func(_q) -> void: G.torneo_parti()], ["Pallavolo", func(_q) -> void: G.pv_chiede = true]]
	for i in L.size():
		var r := Rect2(p.x, p.y - (i + 1) * 30, 230, 26)
		rr(r, 8, "rgba(0,0,0,.7)", "#7be38f"); t(L[i][0], r.get_center().x, r.get_center().y, "700 11px Rubik", "#7be38f", 1, 1); hit(r, L[i][1])

func _campiona() -> void:
	var ora := Time.get_ticks_msec()
	_campioni.append([ora, get_process_delta_time() * 1000.0, G.ultimo_us.x, G.ultimo_us.y, hud_us])
	while _campioni.size() and ora - _campioni[0][0] > 2000: _campioni.pop_front()

var _nome_vis := false
var _nome_rect := Rect2()
## l'unico campo di testo serve al nome (creatore) e ai codici dal vero: cambiando scopo si svuota
var campo_scopo := "nome"
func _campo(r: Rect2, scopo: String, ph: String, maxl: int) -> void:
	if campo_scopo != scopo: campo_scopo = scopo; nome_edit.text = ""; nome_edit.placeholder_text = ph; nome_edit.max_length = maxl
	_nome_vis = true; _nome_rect = r; nome_edit.position = r.position; nome_edit.size = r.size
	# fuori dalla parte visibile: trasparente e intoccabile (nasconderlo chiuderebbe la tastiera)
	var dentro := _clip.has_area() and _clip.grow(2).encloses(r)
	nome_edit.modulate.a = 1.0 if dentro or not _clip.has_area() else 0.0
	nome_edit.mouse_filter = Control.MOUSE_FILTER_STOP if nome_edit.modulate.a > 0 else Control.MOUSE_FILTER_IGNORE
## true mentre si scrive: joystick, pulsanti e tasti del gioco stanno fermi
func scrive() -> bool: return nome_edit.visible and nome_edit.has_focus()
## con la tastiera aperta la scheda scorre finché il campo resta sopra la tastiera
func _alza_per_tastiera() -> void:
	if not scrive(): return
	var kh := tastiera_h()
	if kh <= 0: return
	var serve := _nome_rect.end.y + 8 - minf(H - kh, _clip.end.y if _clip.has_area() else H)
	var k := "creatore" if campo_scopo == "nome" else "codici"
	if serve > 0.5: scroll[k] = scroll.get(k, 0.0) + serve

# ------------------------------------------------------------------ disegno di base
func hit(r: Rect2, fn: Callable) -> void: hits.append([r, fn])
## 0.13.2: fondo di una finestra (ferma il tocco; non è un pulsante dentro la scheda sotto, quindi non la fa scorrere)
func blocco(r: Rect2) -> void: hits.append([r, func(_p) -> void: pass, BLOCCO])
func rr(r: Rect2, rad: float, bg, border = null, bw := 1.0) -> void:
	if bg != null: x.fill_style = bg; x.begin_path(); x.round_rect(r.position.x, r.position.y, r.size.x, r.size.y, rad); x.fill()
	if border != null: x.stroke_style = border; x.line_width = bw; x.join("round"); x.begin_path(); x.round_rect(r.position.x + bw / 2, r.position.y + bw / 2, r.size.x - bw, r.size.y - bw, maxf(0, rad - bw / 2)); x.stroke()
func t(s: String, px: float, py: float, spec: String, col, al := 0, base := 0) -> void:
	if _clip.has_area() and (py < _clip.position.y or py > _clip.end.y): return  # il testo non passa dal ritaglio di Ctx: fuori dalla scheda che scorre non si scrive
	x.font(spec); x.fill_style = col; x.text_align = al; x.text_baseline = base; x.fill_text(s, px, py)
func tw(s: String, spec: String) -> float: x.font(spec); return x.measure_text(s)
func a_capo(s: String, spec: String, w: float) -> Array:
	x.font(spec); var out: Array = []
	for par in s.split("\n"):
		var line := ""
		for word in par.split(" "):
			var cand := word if line == "" else line + " " + word
			if x.measure_text(cand) > w and line != "": out.append(line); line = word
			else: line = cand
		out.append(line)
	return out
func ombra_testo(s: String, px: float, py: float, spec: String, col, ox: float, oy: float, al := 1) -> void:
	t(s, px + ox, py + oy, spec, "#000", al, 1); t(s, px - 1, py - 1, spec, "#000", al, 1); t(s, px, py, spec, col, al, 1)
## pannello dell'HUD (stato, obiettivo, icone) nello stile scelto
func pannello(r: Rect2, rad := 12.0, bg = null) -> void:
	rad *= RAGGIO
	var f = bg if bg != null else PANEL
	match int(tema.get("stile", 0)):
		1: rr(r.grow(1), rad + 1, "#000"); rr(r, rad, f, LINE, 2)
		2: rr(Rect2(r.position + Vector2(3, 4), r.size), rad, "rgba(43,29,18,.8)"); rr(r, rad, f, LINE, 2.5)
		3: rr(r, rad, f, LINE, 1)
		_: rr(r, rad, f, LINE)
## pulsante come .card button / #menu button
func bottone(r: Rect2, label: String, fn: Callable, primario := false, spec := "800 17px Rubik") -> void:
	var st := int(tema.get("stile", 0)); var rad := 12.0 * RAGGIO
	if primario:
		if st != 3: rr(Rect2(r.position + Vector2(0, 4 if st != 2 else 3), r.size), rad, "#000" if st != 2 else "rgba(43,29,18,.8)")
		rr(r, rad, SUN, null if st == 3 else ("#000" if st != 2 else LINE), 2); t(label, r.get_center().x, r.get_center().y, spec, SU_ACC, 1, 1)
	else:
		match st:
			1: rr(r, rad, CELLA, "#5b4b39", 1.5)
			2: rr(Rect2(r.position + Vector2(2, 3), r.size), rad, "rgba(43,29,18,.6)"); rr(r, rad, CELLA, LINE, 2)
			3: rr(r, rad, CELLA)
			_: rr(r, rad, "rgba(16,14,12,.78)", "rgba(255,255,255,.18)", 2)
		t(label, r.get_center().x, r.get_center().y, spec, FG, 1, 1)
	hit(r, fn)

# ------------------------------------------------------------------ input
func _input(e: InputEvent) -> void:
	var pos: Vector2; var premuto := false; var rilascio := false; var trascina := false; var idx := 0
	if e is InputEventScreenTouch:
		pos = get_global_transform_with_canvas().affine_inverse() * e.position; premuto = e.pressed; rilascio = not e.pressed; idx = e.index
	elif e is InputEventScreenDrag:
		pos = get_global_transform_with_canvas().affine_inverse() * e.position; trascina = true; idx = e.index
	elif e is InputEventMouseButton and not touch:
		pos = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if e.pressed and G.ed_on: ed.rotella(pos, -1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0); return
			if e.pressed: _rotella(pos, -1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0)
			return
		if e.button_index != MOUSE_BUTTON_LEFT: return
		premuto = e.pressed; rilascio = not e.pressed
	elif e is InputEventMouseMotion and not touch and G.ed_on and (e.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE)):
		ed.trascina_destro(e.relative / get_global_transform_with_canvas().get_scale()); return
	elif e is InputEventMouseMotion and not touch and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		pos = get_global_transform_with_canvas().affine_inverse() * e.position; trascina = true
	else: return
	if _nome_vis and _nome_rect.has_point(pos): return  # il tocco va al campo del nome (LineEdit)
	if premuto and scrive(): nome_edit.release_focus()   # toccare fuori chiude la tastiera
	if G.big_open: _big_input(pos, premuto, rilascio, trascina, idx); get_viewport().set_input_as_handled(); return
	if G.ed_on and not (premuto and _su_pulsante(pos)) and _drag_from == null:
		if ed.campo.visible and ed.campo.get_rect().has_point(pos): return
		if premuto and ed.campo.has_focus(): ed.campo.release_focus()
		ed.tocco(pos, premuto, rilascio, trascina, idx); get_viewport().set_input_as_handled(); return
	if premuto:
		_press_pos = pos; _moved = 0
		var era := _iner_v != 0.0; _iner_v = 0.0; _ferma = false  # un nuovo tocco sulla scheda che corre la ferma senza premere niente
		if slider_drag: return
		for i in range(hits.size() - 1, -1, -1):
			var h: Array = hits[i]
			if (h[0] as Rect2).has_point(pos):
				# sopra una scheda che scorre il pulsante aspetta il rilascio: se il dito si muove, scorre la scheda
				var sch = h if _e_scheda(h) else (null if h.size() > 2 else _scheda_sotto(i, pos))
				if sch != null:
					_ferma = era and sch[2] == _iner_key
					_drag_key = sch[2]; _drag_from = pos.y; _drag_start = scroll.get(_drag_key, 0.0); _traccia = [[Time.get_ticks_usec(), pos.y]]
					if sch != h and not _ferma: _premuto_r = h[0]
				else: _esegui(h, pos)
				get_viewport().set_input_as_handled(); return
	elif trascina and _drag_from != null:
		_moved = maxf(_moved, pos.distance_to(_press_pos))
		if _moved >= 8: _premuto_r = Rect2()
		scroll[_drag_key] = clampf(_drag_start - (pos.y - _drag_from), 0.0, _scroll_max.get(_drag_key, INF))
		var ora := Time.get_ticks_usec(); _traccia.append([ora, pos.y])
		while _traccia.size() > 2 and ora - _traccia[0][0] > 100000: _traccia.pop_front()
		get_viewport().set_input_as_handled()
	elif trascina and slider_drag: _trascina.call(pos); get_viewport().set_input_as_handled()
	elif rilascio:
		if _drag_from != null:
			_drag_from = null; _premuto_r = Rect2()
			if _moved < 8 and not _ferma:
				for i in range(hits.size() - 1, -1, -1):
					var h: Array = hits[i]
					if h.size() == 2 and (h[0] as Rect2).has_point(pos): _esegui(h, pos); break
			elif _moved >= 8 and _traccia.size() > 1 and Time.get_ticks_usec() - _traccia[-1][0] < 60000:
				var a: Array = _traccia[0]; var b: Array = _traccia[-1]
				var dt := float(b[0] - a[0]) / 1e6
				if dt > 0.005: _iner_v = clampf(-(b[1] - a[1]) / dt, -3000.0, 3000.0); _iner_key = _drag_key
			_drag_key = ""
			get_viewport().set_input_as_handled()
		slider_drag = false; _ferma = false
func _esegui(h: Array, pos: Vector2) -> void: tap_n += 1; h[1].call(pos)
func _e_scheda(h: Array) -> bool: return h.size() > 2 and h[2] != SUBITO and h[2] != BLOCCO
## la scheda che scorre sotto il pulsante i; una finestra aperta sopra (un altro riquadro sotto il dito) la blocca
func _scheda_sotto(i: int, pos: Vector2):
	for j in range(i - 1, -1, -1):
		var h: Array = hits[j]
		if not (h[0] as Rect2).has_point(pos): continue
		return h if _e_scheda(h) else null
	return null
## al rilascio la scheda continua e rallenta: stessa strada a 30 e a 60 fps (decadimento esponenziale nel tempo)
func _inerzia(dt: float) -> void:
	if _iner_v == 0.0: return
	var k := 5.0; var f := exp(-k * dt)
	var s0: float = scroll.get(_iner_key, 0.0)
	var s1 := s0 + _iner_v * (1.0 - f) / k   # integrale esatto di v·e^(-kt) nel fotogramma
	_iner_v *= f
	var mx: float = _scroll_max.get(_iner_key, INF)
	if s1 <= 0.0 or s1 >= mx: s1 = clampf(s1, 0.0, mx); _iner_v = 0.0
	scroll[_iner_key] = s1
	if absf(_iner_v) < 20.0: _iner_v = 0.0
func _su_pulsante(pos: Vector2) -> bool:
	for h in hits:
		if (h[0] as Rect2).has_point(pos): return true
	return false
var ed: Node  # scripts/Editor.gd (G0.12)
func _rotella(pos: Vector2, d: float) -> void:
	if G.big_open: G.zoom_at(pos.x, pos.y, exp(-d * 120 * 0.0015)); return
	if G.started and not G.menu_on(): G.set_zoom(G.user_zoom * exp(-d * 120 * 0.0012))
func _big_input(pos: Vector2, premuto: bool, rilascio: bool, trascina: bool, idx: int) -> void:
	if premuto:
		for i in range(hits.size() - 1, -1, -1):
			var h: Array = hits[i]
			# G0.13: il riquadro che copre tutto lo schermo (ferma i tocchi verso il gioco) non conta: lì si sposta e si zooma la mappa
			if h.size() == 2 and (h[0] as Rect2).size.x < W - 1 and (h[0] as Rect2).has_point(pos): h[1].call(pos); return
		big_ptr[idx] = pos; _moved = 0; big_last = null
	elif trascina and big_ptr.has(idx):
		var old: Vector2 = big_ptr[idx]; big_ptr[idx] = pos
		if big_ptr.size() == 1:
			G.bv.cx -= (pos.x - old.x) / G.bv.s; G.bv.cy -= (pos.y - old.y) / G.bv.s; _moved += absf(pos.x - old.x) + absf(pos.y - old.y); G.big_clamp()
		elif big_ptr.size() == 2:
			var v: Array = big_ptr.values(); var a: Vector2 = v[0]; var b: Vector2 = v[1]; var d := a.distance_to(b); var m := (a + b) / 2
			if big_last: G.zoom_at(m.x, m.y, d / big_last.d); G.bv.cx -= (m.x - big_last.m.x) / G.bv.s; G.bv.cy -= (m.y - big_last.m.y) / G.bv.s; G.big_clamp()
			big_last = {d = d, m = m}; _moved += 99
	elif rilascio and big_ptr.has(idx):
		big_ptr.erase(idx); big_last = null
		if big_ptr.is_empty() and _moved < 8: G.big_tap(pos.x, pos.y)

# ------------------------------------------------------------------ storyDrawScreen, notte, freccia
func _schermo() -> void:
	if G.INT: pass
	else:
		_notte()
		var m = G.MISS[0] if G.MISS.size() else null
		if m and not G.dlg_open: _freccia(m, "#ff4a3d", 46, 14, -8, -3, 10)
		if G.SIDE and not G.dlg_open: _freccia(G.SIDE.target, "#7be38f", 60, 12, -7, -2, 9)
	G.osp_draw_screen(x, W, H)
	_scritte3d()
	if G.hurt_t > 0: x.fill_style = Color(200 / 255.0, 0, 0, G.hurt_t * 1.2); x.fill_rect(0, 0, W, H)
	if G.money_pop:
		var mp: Dictionary = G.money_pop
		x.global_alpha = minf(1, mp.t); x.font("800 18px Rubik, sans-serif"); x.text_align = 1; x.text_baseline = 0; x.line_width = 4; x.stroke_style = "rgba(0,0,0,.8)"
		var y: float = H * 0.3 - (2.2 - mp.t) * 14; x.stroke_text(mp.txt, W / 2, y); x.fill_style = "#ff6a5d" if mp.txt.begins_with("-") else "#7be38f"; x.fill_text(mp.txt, W / 2, y); x.global_alpha = 1
## a schermo: col 3D acceso il punto vero (camera girata, prospettiva), sennò la formula del 2D
func _sch(px: float, py: float) -> Vector2:
	if G.c3d and G.c3d.attiva and G.vista3d.has_area(): return G.c3d.a_schermo(px, py, 0.0, Vector2(W, H))
	return Vector2((px - G.cam_x) * G.cam_z + W / 2, (py - G.cam_y) * G.cam_z + H / 2)
func _freccia(m, col: String, marg: float, a1: float, a2: float, a3: float, a4: float) -> void:
	var s := _sch(m.x, m.y)
	if s.x >= 20 and s.y >= 20 and s.x <= W - 20 and s.y <= H - 20: return
	var c := _sch(G.player.x, G.player.y) if G.c3d and G.c3d.attiva else Vector2(W / 2, H / 2)
	var dv := Vector2(m.x - G.player.x, m.y - G.player.y).rotated(G.giro_cam)  # direzione sullo schermo (0.13.1: la camera può girare)
	if not (G.c3d and G.c3d.attiva): dv = s - c
	var a := dv.angle(); var r := minf(W, H) / 2 - marg
	x.save(); x.translate(clampf(c.x + cos(a) * r, 24, W - 24), clampf(c.y + sin(a) * r, 24, H - 24)); x.rotate(a); x.fill_style = col; x.stroke_style = "#fff"; x.line_width = 2; x.join("miter")
	x.begin_path(); x.move_to(a1, 0); x.line_to(a2, -a4); x.line_to(a3, 0); x.line_to(a2, a4); x.close_path(); x.fill(); x.stroke(); x.restore()
func _notte() -> void:
	var nv: float = G.NIGHT.v
	if nv < .02: return
	var z: float = G.cam_z; var pg := _sch(G.player.x, G.player.y); var px := pg.x; var py := pg.y; var R := minf(W, H) * .5
	x.global_alpha = nv
	var gr := Ctx.radial(px, py, 0, px, py, R); gr.add_color_stop(0, "rgba(4,8,24,0)"); gr.add_color_stop(.35, "rgba(4,8,24,.25)"); gr.add_color_stop(1, "rgba(4,8,24,.86)")
	x.fill_style = gr; x.fill_rect(px - R, py - R, 2 * R, 2 * R)
	x.fill_style = "rgba(4,8,24,.86)"; x.fill_rect(0, 0, W, maxf(0, py - R)); x.fill_rect(0, py + R, W, H); x.fill_rect(0, py - R, maxf(0, px - R), 2 * R); x.fill_rect(px + R, py - R, W, 2 * R)
	x.composite("lighter")
	for g in G.GUARDS:
		var gs := _sch(g.x, g.y); var gx := gs.x; var gy := gs.y
		if gx < -200 or gy < -200 or gx > W + 200 or gy > H + 200: continue
		var r := 150 * z; var ga: float = g.a + G.giro_cam
		x.fill_style = "rgba(255,90,60,.2)" if g.state == "caccia" else "rgba(255,214,140,.16)"; x.begin_path(); x.move_to(gx, gy); x.arc(gx, gy, r, ga - .62, ga + .62); x.close_path(); x.fill()
	x.composite("source-over"); x.global_alpha = 1

# ------------------------------------------------------------------ HUD di gioco
var _ht
var _hv
func _hud() -> void:
	if G.pv != null:  # 0.17.0
		if _hv == null: _hv = preload("res://scripts/HudPallavolo.gd").new(self)
		_hv.disegna(); return
	if G.torneo != null:  # 0.16.0
		if _ht == null: _ht = preload("res://scripts/HudTorneo.gd").new(self)
		_ht.disegna(); return
	var inside: bool = G.INT != null
	var dlg: bool = G.dlg_open
	# riquadro in alto a sinistra
	var px := 10 + ins.x; var py := 10 + ins.y
	var hpan := 7 + 20 + 7 + 7
	var show_money := not inside or tl_open
	if show_money: hpan += 5 + 15
	if tl_open: hpan += 6 + 2 + 20 + 18 + 18
	hpan += 7
	var lampeggio: bool = G.wanted > 0 and G.time - G.last_crime < 16 and int(_t * 4) % 2 == 1
	var auto = G.player.in_car
	var k := [inside, tl_open, G.wanted, lampeggio, ceili(clampf(G.player.hp, 0, 100) * 3), G.player.money]
	if tl_open: k.append_array([roundi(absf(auto.sp) * 0.36) if auto else -1, G.cur_street, G.cur_district, G.cur_alt, G.weapon_label()])
	var be: Array = G.benzina_hud(); k.append(be)  # 0.16.2
	_pezzo("stato", k, _stato.bind(Rect2(px, py, 150, hpan), show_money))
	# obiettivo (G0.13: con la disposizione nuova, in orizzontale sta in alto al centro)
	var oriz := W > H
	var side = G.SIDE; var m = G.MISS[0] if G.MISS.size() else null
	if G.main_obj != "" or side:
		_pezzo("obiettivo", [inside, tl_open, G.main_obj, G.obj_min, _dist(m), side.text if side else "", side.t if side else "", ceili(side.timer) if side and side.has("timer") else 0, _dist(side.target) if side else ""], func() -> void:
			if nuova_disp() and oriz: _obiettivo(W / 2, 10 + ins.y, true)
			else: _obiettivo(px, py + (150.0 if tl_open else 84.0) - 10 + 10))
	# minimappa
	var md := 118.0 if not nuova_disp() else (112.0 if oriz else 96.0)
	var mr := Rect2(W - ins.z - (10.0 if not nuova_disp() else 12.0) - md, (10.0 if not nuova_disp() else 12.0) + ins.y, md, md)
	if not inside: _mini_on = true; _mini_r = mr; _mini_tonda = int(tema.get("mappa", 0)) == 1  # si disegna nel fotogramma dopo, sul suo elemento
	_pezzo("icone", [inside, dlg, G.non_letti(), G.c3d.vista_i if G.c3d and G.c3d.attiva else -1, touch], _icone.bind(inside, dlg, mr))
	_zona(inside)
	if G.pieno:  # 0.16.2: litri ed euro che scorrono
		_pezzo("benzina", [roundi(G.pieno.euro * 10), G.pieno.tieni], func() -> void:
			var s := "%.1f litri  ·  %.2f €" % [G.pieno.euro / G.LITRO_EURO, G.pieno.euro]; var bw := 210.0; var r := Rect2(W / 2 - bw / 2, H * .62, bw, 46); pannello(r)
			t(s.replace(".", ","), W / 2, r.position.y + 17, "800 15px Rubik", FG, 1, 1); t("Lascia per fermarti" if G.pieno.tieni else "Pieno in corso: tocca per fermarti", W / 2, r.position.y + 34, "11px Rubik", MUTED, 1, 1))
func _dist(m) -> String: return " · " + _fmt_d(Vector2(m.x - G.player.x, m.y - G.player.y).length() / G.PXM) if m and not G.INT else ""
func _stato(r: Rect2, show_money: bool) -> void:
	var px := r.position.x; var py := r.position.y
	pannello(r)
	var carta := int(tema.get("stile", 0)) == 2
	var spento := "rgba(43,29,18,.22)" if carta else "rgba(255,255,255,.18)"
	for i in 5:
		var on: bool = i < G.wanted
		var lamp: bool = G.wanted > 0 and G.time - G.last_crime < 16 and int(_t * 4) % 2 == 1
		var col := (("#4aa3ff" if lamp else SUN) if on else spento)
		t("★", px + 9 + i * 22, py + 7 + 10, "20px Rubik", col, 0, 1)
	var ic := Vector2(px + 150 - 9 - 10, py + 7 + 10)
	x.fill_style = SUN if tl_open else Color(0, 0, 0, 0); x.circle(ic.x, ic.y, 10)
	x.stroke_style = SUN if tl_open else MUTED; x.line_width = 1.5; x.begin_path(); x.arc(ic.x, ic.y, 9.25, 0, TAU); x.stroke()
	t("i", ic.x, ic.y, "800 12px Georgia, serif", "#111" if tl_open else MUTED, 1, 1)
	var hy := py + 7 + 20 + 7
	rr(Rect2(px + 9, hy, 132, 7), 4, "rgba(43,29,18,.18)" if carta else "rgba(255,255,255,.12)")
	var hw := clampf(G.player.hp, 0, 100) / 100.0 * 132
	if hw > 0:
		var g := Ctx.linear(px + 9, 0, px + 141, 0); g.add_color_stop(0, "#e8473b"); g.add_color_stop(1, SUN)
		x.save(); x.begin_path(); x.round_rect(px + 9, hy, 132, 7, 4); x.clip(); x.fill_style = g; x.fill_rect(px + 9, hy, hw, 7); x.restore()
	var yy := hy + 7
	if show_money:
		yy += 5; t(_euro(G.player.money) + " €", px + 9, yy + 12, "800 12px Rubik", OK, 0, 0)
		var be: Array = G.benzina_hud()  # 0.16.2: pompa e barretta, solo in auto; in riserva arancione coi km rimasti
		if be.size():
			var ris: bool = be[1] >= 0; var bw := 26.0 if ris else 44.0; var cb := "#ff8a1f" if ris else ("#2b1d12" if carta else "#ffffff"); var bx := px + 141 - bw
			if ris: t(("%.1f km" % (be[1] / 10.0)).replace(".", ","), px + 141, yy + 11, "800 11px Rubik", cb, 2, 0); bx -= 42
			G.pompa_icona(x, bx - 9, yy + 7, 5.5, cb); rr(Rect2(bx, yy + 4, bw, 7), 3, "rgba(43,29,18,.18)" if carta else "rgba(255,255,255,.18)")
			if be[0] > 0: rr(Rect2(bx, yy + 4, maxf(3, bw * be[0] / 44.0), 7), 3, cb)
		yy += 15
	if tl_open:
		yy += 6; x.fill_style = LINE; x.fill_rect(px + 9, yy, 132, 1); yy += 2
		if G.player.in_car:
			var kmh := roundi(absf(G.player.in_car.sp) * 0.36)
			t(str(kmh), px + 9, yy + 18, "800 17px Rubik", FG, 0, 0); t(" km/h", px + 9 + tw(str(kmh), "800 17px Rubik"), yy + 18, "800 13px Rubik", MUTED, 0, 0)
		else: t("a piedi", px + 9, yy + 17, "800 13px Rubik", MUTED, 0, 0)
		yy += 20
		var st: String = (G.cur_street if G.cur_street != "" else G.cur_district) + " · " + str(G.cur_alt) + " m"
		t(_taglia(st, "12px Rubik", 132), px + 9, yy + 14, "12px Rubik", FG, 0, 0); yy += 18
		t(G.weapon_label(), px + 9, yy + 14, "700 12px Rubik", SUN, 0, 0)
	hit(r, func(_p) -> void: tl_open = not tl_open; G.sfx("tick"))
func _icone(inside: bool, dlg: bool, mr: Rect2) -> void:
	var oriz := W > H; var tonda := int(tema.get("mappa", 0)) == 1; var md := mr.size.x
	if not inside:
		var cm := mr.get_center()
		match int(tema.get("stile", 0)):
			1:
				if tonda: x.stroke_style = "#000"; x.line_width = 5; x.begin_path(); x.arc(cm.x, cm.y, md / 2 + 2, 0, TAU); x.stroke(); x.stroke_style = SUN; x.line_width = 2.5; x.begin_path(); x.arc(cm.x, cm.y, md / 2, 0, TAU); x.stroke()
				else: rr(mr.grow(1), 15, null, "#000", 3); rr(mr, 14 * RAGGIO, null, SUN, 2.5)
			2:
				if tonda: x.stroke_style = "#2b1d12"; x.line_width = 3; x.begin_path(); x.arc(cm.x, cm.y, md / 2, 0, TAU); x.stroke()
				else: rr(mr, 14 * RAGGIO, null, "#2b1d12", 3)
			_:
				if tonda: x.stroke_style = "rgba(255,255,255,.35)"; x.line_width = 2; x.begin_path(); x.arc(cm.x, cm.y, md / 2 - 1, 0, TAU); x.stroke()
				else: rr(mr, 14 * RAGGIO, null, "rgba(255,255,255,.35)", 2)
		hit(mr, func(_p) -> void: G.toggle_big())
	# zaino, pausa, zoom: posti [x, y] in unità dell'HUD
	var bx := W - ins.z - 10 - 40
	var p_zaino: Vector2; var p_pausa: Vector2; var p_zoom: Vector2
	if not nuova_disp():
		var top_b := (10.0 if inside else 136.0) + ins.y
		p_zaino = Vector2(W - ins.z - 58 - 40, top_b); p_pausa = Vector2(bx, top_b); p_zoom = Vector2(bx, (58.0 if inside else 184.0) + ins.y)
		if oriz and not inside:  # 0.13.1: sotto la minimappa ci sono arma e COLPISCI: zaino, pausa e zoom a sinistra della minimappa
			p_pausa = Vector2(mr.position.x - 50, 10 + ins.y); p_zaino = Vector2(mr.position.x - 50, 56 + ins.y); p_zoom = Vector2(mr.position.x - 98, 10 + ins.y)
	else:
		bx = W - ins.z - 12 - 40
		if inside: p_pausa = Vector2(bx, 12 + ins.y); p_zaino = Vector2(bx, 58 + ins.y); p_zoom = Vector2(bx, 116 + ins.y)
		elif oriz: p_zaino = Vector2(mr.position.x - 52, 14 + ins.y); p_pausa = Vector2(mr.position.x - 52, 62 + ins.y); p_zoom = Vector2(mr.position.x - 100, 14 + ins.y)
		else: p_pausa = Vector2(bx, mr.end.y + 16); p_zaino = Vector2(bx, mr.end.y + 62); p_zoom = Vector2(bx, mr.end.y + 120)
	var tondi := nuova_disp() and int(tema.get("stile", 0)) != 2
	var icona := func(r2: Rect2) -> void:
		if tondi:
			var c2 := r2.get_center()
			if int(tema.get("stile", 0)) == 1: x.fill_style = "#000"; x.circle(c2.x, c2.y, 21.5)
			x.fill_style = PANEL; x.circle(c2.x, c2.y, 20); x.stroke_style = LINE; x.line_width = 2.0 if int(tema.get("stile", 0)) == 1 else 1.0; x.begin_path(); x.arc(c2.x, c2.y, 19, 0, TAU); x.stroke()
		else: pannello(r2)
	if not dlg:
		var br := Rect2(p_zaino, Vector2(40, 40))
		icona.call(br); cel().iconcina(br.get_center(), FG)  # 0.14.0: il cellulare (lo zaino è una sua app)
		var n: int = G.non_letti()
		if n > 0: cel().pallino(Vector2(br.end.x - 2, br.position.y + 3), n)
		hit(br, func(_p) -> void: G.tel_apri())
	var pr := Rect2(p_pausa, Vector2(40, 40))
	icona.call(pr); t("II", pr.get_center().x, pr.get_center().y, "800 14px Rubik", FG, 1, 1); hit(pr, func(_p) -> void: G.set_pause(true))
	for k in 2:
		var zr := Rect2(p_zoom + Vector2(0, k * 46), Vector2(40, 40))
		icona.call(zr); t("+" if k == 0 else "−", zr.get_center().x, zr.get_center().y, "800 20px Rubik", FG, 1, 1)
		hit(zr, func(_p) -> void: G.set_zoom(G.user_zoom * 1.2 if k == 0 else G.user_zoom / 1.2))
	if G.c3d and G.c3d.attiva and not dlg:  # G0.13: vista della città 3D (dall'alto, media, inclinata)
		var pv := p_zoom + Vector2(0, 92)  # in verticale sotto lo zoom; in orizzontale lì c'è COLPISCI
		if oriz and not inside: pv = p_pausa + Vector2(0, 92 if not nuova_disp() else 96)  # 0.13.1: sotto zaino e pausa, a sinistra della minimappa
		elif oriz: pv = p_zoom - Vector2(48, 0)
		var vr := Rect2(pv, Vector2(40, 40))
		icona.call(vr); _icona_vista(vr.get_center(), G.c3d.vista_i)
		hit(vr, func(_p) -> void: G.c3d.cambia_vista(); G.sfx("tick"))
	if not touch:
		var hint := "WASD muovi · E sali/entra · F colpisci · Q arma · B zaino · T cellulare · Spazio freno · M mappa" + (" · V vista" if G.c3d and G.c3d.attiva else "")
		var hw2 := tw(hint, "12px Rubik") + 20
		rr(Rect2(12, H - ins.w - 12 - 26, hw2, 26), 8, PANEL); t(hint, 22, H - ins.w - 12 - 13, "12px Rubik", MUTED, 0, 1)
func _zona(inside: bool) -> void:
	if G.district_st:
		var ds: Dictionary = G.district_st; var now := Time.get_ticks_msec(); var a := 1.0
		if now > ds.fino: a = clampf(1 - (now - ds.fino) / 350.0, 0, 1)
		var ain := clampf((now - ds.da) / 350.0, 0, 1)
		a = minf(a, ain)
		if a > 0:
			x.global_alpha = a
			if inside: ombra_testo(ds.n, W / 2, H - ins.w - 14 - 12, "20px Bungee", SUN, 3, 3)
			else: ombra_testo(ds.n, W / 2, 140 + ins.y + 24 - 6 * (1 - ain), "%dpx Bungee" % clampi(roundi(W * 0.06), 22, 40), SUN, 3, 3)
			x.global_alpha = 1
		elif now > ds.fino + 400: G.district_st = null

## occhio e raggio inclinato come la vista scelta, col numero dei gradi sotto
func _icona_vista(c: Vector2, vi: int) -> void:
	c.y -= 4  # 0.13.3: tutto dentro anche nei pulsanti tondi (la scritta usciva in basso a destra)
	var g: float = [14.0, 30.0, 45.0][vi]
	var a := deg_to_rad(90.0 - g)  # dalla linea del suolo
	var o := c + Vector2(-9, 3)
	x.stroke_style = FG; x.line_width = 2; x.join("round")
	x.begin_path(); x.move_to(c.x - 12, c.y + 5); x.line_to(c.x + 12, c.y + 5); x.stroke()  # suolo
	var e := o + Vector2(cos(a), -sin(a)) * 15
	x.begin_path(); x.move_to(o.x + 4, o.y + 2); x.line_to(e.x + 4, e.y + 2); x.stroke()
	x.fill_style = SUN; x.circle(e.x + 4, e.y + 2, 3.5)
	t("%d°" % roundi(g), c.x, c.y + 12, "800 8px Rubik", FG, 1, 1)
func _euro(n: int) -> String:
	var s := str(absi(n)); var o := ""
	while s.length() > 3: o = "." + s.substr(s.length() - 3) + o; s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + o
func _taglia(s: String, spec: String, w: float) -> String:
	if tw(s, spec) <= w: return s
	while s.length() > 1 and tw(s + "…", spec) > w: s = s.substr(0, s.length() - 1)
	return s + "…"
func _fmt_d(d: float) -> String: return ("%.1f" % (d / 1000)).replace(".", ",") + " km" if d >= 1000 else str(roundi(d)) + " m"
func _obiettivo(px: float, py: float, centra := false) -> void:
	var side: String = G.SIDE.text if G.SIDE else ""
	if G.main_obj == "" and side == "": return
	var mn: bool = G.obj_min
	var maxw := minf(W * .62, 320.0) if not mn else 150.0
	var padx := 9.0 if mn else 10.0; var pady := 5.0 if mn else 7.0
	var righe: Array = []  # [testo, spec, colore, x]
	var m = G.MISS[0] if G.MISS.size() else null
	var dist := _dist(m)
	var cw := maxw - 2 * padx - 3
	var h := pady
	var lines: Array = []
	if G.main_obj != "":
		lines.append(["OBIETTIVO", "800 10px Rubik", DANGER, dist if dist != "" or not mn else "  ▸"]); h += 13  # G0.13: rimpicciolito senza distanza (interni) sembrava vuoto
		if not mn:
			for l in a_capo(G.main_obj, "600 13px Rubik", cw): lines.append([l, "600 13px Rubik", FG, ""]); h += 17.5
	if side != "":
		if G.main_obj != "": h += 5 + 4
		var sd := ""
		if G.SIDE.has("timer"): sd += " · " + str(ceili(G.SIDE.timer)) + " s"
		sd += _dist(G.SIDE.target)
		lines.append(["💼 " + G.SIDE.t, "600 13px Rubik", OK, sd]); h += 17.5
		if not mn:
			for l in a_capo(side, "600 13px Rubik", cw): lines.append([l, "600 13px Rubik", OK, ""]); h += 17.5
	h += pady
	var wmax := 0.0
	for l in lines: wmax = maxf(wmax, tw(l[0], l[1]) + (tw(l[3], "800 12px Rubik") + 4 if l[3] != "" else 0.0))
	var w := minf(maxw, wmax + 2 * padx + 3)
	if centra: px -= w / 2
	var r := Rect2(px, py, w, h)
	if int(tema.get("stile", 0)) == 0: rr(r, 8, PANEL)
	else: pannello(r, 8)
	x.fill_style = DANGER if int(tema.get("stile", 0)) != 1 else SUN; x.fill_rect(px + (1.0 if int(tema.get("stile", 0)) == 2 else 0.0), py + 3, 3, h - 6)
	var yy := py + pady
	var prima_side := true
	for l in lines:
		if l[2] == OK and prima_side and G.main_obj != "": yy += 5; x.fill_style = LINE; x.fill_rect(px + 3 + padx, yy - 3, w - 3 - 2 * padx, 1); yy += 4
		if l[2] == OK: prima_side = false
		var lh := 13.0 if l[1].begins_with("800 10") else 17.5
		t(l[0], px + 3 + padx, yy + lh / 2, l[1], l[2], 0, 1)
		if l[3] != "": t(l[3], px + 3 + padx + tw(l[0], l[1]) + 4, yy + lh / 2, "800 12px Rubik", SUN, 0, 1)
		yy += lh
	hit(r, func(_p) -> void: G.obj_min = not G.obj_min; G.obj_timer = 0; G.sfx("tick"))

# ------------------------------------------------------------------ pannelli e schermate sopra il gioco
func _sovrapposti() -> void:
	var now := Time.get_ticks_msec()
	if G.code_hud:
		var ch: Dictionary = G.code_hud
		if now < ch.fino + 350:
			var k := clampf((ch.fino - now) / 350.0, 0, 1) if now > ch.fino else 1.0
			var w := tw(ch.testo, "800 15px Rubik") + 28; var r := Rect2(W / 2 - w / 2, 12 + ins.y - (1 - k) * 50, w, 30)
			rr(Rect2(r.position + Vector2(0, 3), r.size), 10, "#000"); rr(r, 10, "#f4f2ec", "#111", 2); t(ch.testo, W / 2, r.get_center().y, "800 15px Rubik", "#111", 1, 1)
	if G.frag and now < G.frag.fino:
		var i: int = G.frag.i; var w := minf(W * .86, 380.0)
		var lines = a_capo("«" + G.CODES[i].f + "»", "italic 600 17px Rubik", w - 32)
		var h = 24 + 14 + lines.size() * 23.0; var r = Rect2(W / 2 - w / 2, H * .44, w, h)
		x.global_alpha = clampf((G.frag.fino - now) / 500.0, 0, 1)
		rr(r, 14, "rgba(12,8,6,.82)", "rgba(255,190,120,.35)")
		t("CODICE #" + str(i + 1), W / 2, r.position.y + 12 + 6, "800 10px Rubik", "#ff5a46", 1, 1)
		for k in lines.size(): t(lines[k], W / 2, r.position.y + 12 + 14 + k * 23 + 11, "600 17px Rubik", "#fff6dc", 1, 1)
		x.global_alpha = 1
	if G.banner_st:
		var b: Dictionary = G.banner_st
		var a := clampf((now - b.da) / 400.0, 0, 1)
		if now > b.fino: a = clampf(1 - (now - b.fino) / 400.0, 0, 1)
		if a <= 0 and now > b.fino: G.banner_st = null
		else:
			x.global_alpha = a
			var sz := clampi(roundi(W * .09), 28, 58); var y := H * .34 + sz * .6
			x.save(); x.translate(W / 2, y); var s := .9 + .1 * a; x.scale(s, s)
			ombra_testo(b.t, 0, 0, "%dpx Bungee" % sz, SUN, 4, 4)
			if b.sub != "":
				var w := tw(b.sub, "700 15px Rubik") + 24
				rr(Rect2(-w / 2, sz * .55 + 6, w, 28), 8, PANEL); t(b.sub, 0, sz * .55 + 6 + 14, "700 15px Rubik", FG, 1, 1)
			x.restore(); x.global_alpha = 1
	if cel().visibile(): cel().disegna()
	if G.call_open: cel().chiamata()
	if G.dlg_open: _dialogo()
	if G.msg_text != "":
		var sz := clampi(roundi(W * .13), 40, 96)
		x.save(); x.translate(W / 2, H / 2); x.rotate(deg_to_rad(-4)); ombra_testo(G.msg_text, 0, 0, "%dpx Bungee" % sz, DANGER, 5, 5); x.restore()
	if G.wheel_open: _ruota()
	if G.armeria_open: _armeria()
	elif G.bag_open: _zaino()
	if G.codes_open: _codici()
	if not G.cv_found.is_empty(): _cv_trovato()
	if G.bus_open: _bus()
	G.osp_overlay(self)
	if G.end_open != "": _fine()
	if G.pause_open: _pausa()
	if G.help_open: _aiuto()
	if impost_open: _impostazioni()
	if scelta_open: _scelta_tema()
	if cr_open: _crediti()
	if G.verbale: _verbale()
	if G.big_open: _mappa_grande()
	cel().notifica()
	if G.fade_txt != "":
		x.fill_style = "#000"; x.fill_rect(0, 0, W, H); t(G.fade_txt, W / 2, H / 2, "700 18px Rubik", "#f1e6d2", 1, 1)
		blocco(Rect2(0, 0, W, H))

func _velo(col := "rgba(8,8,8,.8)") -> void:
	x.fill_style = col; x.fill_rect(0, 0, W, H); blocco(Rect2(0, 0, W, H))
## scheda .card centrata; contenuto: Array di righe {h, draw: Callable(y), tap: Callable}; scorre se è troppo alta
func scheda(key: String, w: float, titolo: String, righe: Array, sotto := "") -> void:
	# G0.10: la scheda sta dentro i bordi sicuri (notch, barra dei gesti) e sopra la tastiera; una riga con "fisso" resta in fondo, fuori dallo scorrimento
	# G0.12: le prime righe con "testa" restano ferme in alto col titolo (scorre solo il resto); una testa con "lato_w" va invece
	# a sinistra, alta quanto la scheda (orizzontale), e la sua draw riceve anche l'altezza
	var piede = righe[-1] if righe.size() and righe[-1].get("fisso", false) else null
	if piede: righe = righe.slice(0, righe.size() - 1)
	var ph: float = piede.h + 8 if piede else 0.0
	var testa: Array = []
	while righe.size() and righe[0].get("testa", false): testa.append(righe[0]); righe = righe.slice(1)
	var lato = testa.pop_front() if testa.size() and testa[0].has("lato_w") else null
	var lw: float = lato.lato_w if lato else 0.0
	var fissa := testa.size() > 0 or lato != null
	var tit := 18.0 + 22 + 12 + (18.0 if sotto != "" else 0.0)
	var th := tit if fissa else 0.0
	for r in testa: th += r.h
	var h := 0.0 if fissa else tit
	for r in righe: h += r.h
	h += 24  # margine sotto l'ultimo elemento
	var top := ins.y + 8; var bot := H - maxf(ins.w, tastiera_h()) - 8
	var hh := minf(th + h + ph, maxf(120.0, bot - top))
	var r0 := Rect2(W / 2 - (w + lw) / 2, clampf(H / 2 - hh / 2, top, maxf(top, bot - hh)), w + lw, hh)
	var cx := r0.position.x + lw  # colonna delle righe
	var vis := maxf(0.0, hh - ph - th)
	_scroll_max[key] = maxf(0, h - vis)
	var sc: float = clampf(scroll.get(key, 0.0), 0, maxf(0, h - vis)); scroll[key] = sc
	match int(tema.get("stile", 0)):
		0: rr(r0, 16, CARTA, LINE)
		_: pannello(r0, 16, CARTA)
	hits.append([r0, func(_p) -> void: pass, key])
	var titolo_fn := func(y: float) -> float:
		var tc := SUN if int(tema.get("stile", 0)) != 2 else "#b5432c"
		if TITOLO == "Bungee": t(titolo, r0.position.x + 18, y + 11, "22px Bungee", tc, 0, 1)
		else: t(titolo, r0.position.x + 18, y + 11, "900 24px Rubik", FG, 0, 1)
		y += 22 + 12
		if sotto != "": t(sotto, r0.position.x + 18, y + 2, "12px Rubik", TENUE, 0, 1); y += 18
		return y
	if fissa:
		var y0: float = titolo_fn.call(r0.position.y + 18)
		if lato: lato.draw.call(r0.position.x + 18, y0, lw - 18, hh - (y0 - r0.position.y) - 14)
		for r in testa: r.draw.call(cx + 18, y0, w - 36); y0 += r.h
	var ay := r0.position.y + th  # inizio della parte che scorre
	x.save(); x.begin_path()
	if fissa: x.rect(cx, ay, w, vis)
	else: x.round_rect(r0.position.x, r0.position.y, w, vis, 16)
	x.clip()
	_clip = Rect2(cx, ay, w, vis)
	var y := ay + 18.0 * (0 if fissa else 1) - sc
	if not fissa: y = titolo_fn.call(y)
	for r in righe:
		if y + r.h > ay and y < ay + vis: r.draw.call(cx + 18, y, w - 36)
		y += r.h
	x.restore(); _clip_ultimo = _clip; _clip = Rect2()
	if h > vis:  # barra di scorrimento: si capisce che sotto c'è altro
		var bh := maxf(24.0, vis * vis / h); var by := ay + 6 + (vis - 12 - bh) * sc / maxf(1.0, h - vis)
		rr(Rect2(r0.end.x - 6, by, 3, bh), 1.5, TENUE)
	if piede:
		x.fill_style = "rgba(255,255,255,.08)"; x.fill_rect(cx + 12, ay + vis, w - 24, 1)
		piede.draw.call(cx + 18, ay + vis + 2, w - 36)
	if fissa and vis > 0:
		x.fill_style = "rgba(255,255,255,.08)"; x.fill_rect(cx + 12, ay, w - 24, 1)
var _clip := Rect2()  # parte visibile della scheda che scorre
## altezza della tastiera del telefono, nelle unità dell'HUD (0 se chiusa)
func tastiera_h() -> float:
	var kh := float(DisplayServer.virtual_keyboard_get_height())
	return kh * size.y / maxf(1.0, float(DisplayServer.window_get_size().y)) if kh > 0 else 0.0

func _pausa() -> void:
	_velo()
	var w := minf(W * .84, 320.0) + 36
	var b := func(lab: String, fn: Callable, prim := false) -> Dictionary:
		return {h = 52.0, draw = func(px: float, py: float, cw: float) -> void: bottone(Rect2(px, py, cw, 43), lab, fn, prim)}
	var righe := [b.call("Riprendi", func(_p) -> void: G.set_pause(false), true), b.call("Codici", func(_p) -> void: G.set_pause(false); G.open_codes()),
		b.call("La demo", func(_p) -> void: G.set_pause(false); G.open_end("balente" if G.code_count() >= 20 else "fine")),
		b.call("Salva partita", func(_p) -> void: G.pause_msg = "Partita salvata." if G.write_save() else "Salvataggio non riuscito."),
		b.call("Comandi", func(_p) -> void: G.help_open = true), b.call("Impostazioni", func(_p) -> void: impost_open = true),
		b.call("Editor della mappa", func(_p) -> void: ed.apri()),
		b.call("Salva ed esci al menu", func(_p) -> void: G.write_save(); G.esci_al_menu())]
	if G.in_modo():  # 0.17.0: torneo, caccia, pallavolo: si lascia senza passare dal menu; a metà non si salva
		righe[3] = b.call("Lascia la partita", func(_p) -> void: G.set_pause(false); G.modo_annulla(); G.banner("Partita lasciata", "Tutto com'era prima", 2200))
	righe.append({h = 22.0, draw = func(px: float, py: float, cw: float) -> void: t(G.pause_msg, px + cw / 2, py + 10, "14px Rubik", SUN, 1, 1)})
	scheda("pausa", w, "Pausa", righe, Furo.GIOCO + " · " + Furo.CAPITOLO + " · " + Furo.VERSIONE)
## Impostazioni: schermo, ombre dei rilievi, audio, e le fonti dei dati (la licenza chiede di citarle)
var impost_open := false
const FONTI := ["Mappa: © OpenStreetMap contributors (ODbL).",
	"Quote del terreno: TINITALY 1.1, INGV – Tarquini S. et al. (2023), DOI 10.13127/tinitaly/1.1, licenza CC BY 4.0."]
func _impostazioni() -> void:
	_velo("rgba(8,8,8,.86)")
	var w := minf(W * .92, 380.0)
	var b := func(lab: String, fn: Callable, prim := false) -> Dictionary:
		return {h = 52.0, draw = func(px: float, py: float, cw: float) -> void: bottone(Rect2(px, py, cw, 43), lab, fn, prim)}
	var righe := [b.call("Schermo: " + G.SCHERMI[G.schermo], func(_p) -> void: G.set_schermo((G.schermo + 1) % 3)),
		b.call("Ombre dei rilievi: " + ("sì" if G.ombre else "no"), func(_p) -> void: G.set_ombre(not G.ombre)),
		b.call("Audio: " + ("no" if G.muted else "sì"), func(_p) -> void: G.set_muto(not G.muted)),
		b.call("Mostra fps: " + ("sì" if fps_on() else "no"), func(_p) -> void: G.sfx("tick"); G.ls_set("furo_mostra_fps", not fps_on())),
		b.call("Crediti", func(_p) -> void: G.sfx("tick"); cr_open = true; cr_t0 = Time.get_ticks_msec(); cr_auto = true; scroll["crediti"] = 0.0)]
	righe.append(b.call("Cellulare silenzioso: " + ("sì" if G.silenzioso() else "no"), func(_p) -> void: G.sfx("tick"); G.ls_set("furo_silenzioso", not G.silenzioso())))
	righe.append(b.call("Benzina: " + ("sì" if G.benzina_on() else "no"), func(_p) -> void: G.sfx("tick"); G.ls_set("furo_benzina", not G.benzina_on())))  # 0.16.2
	righe.append({h = 22.0, draw = func(px: float, py: float, _cw: float) -> void: t("AUDIO", px, py + 12, "800 11px Rubik", SUN, 0, 1)})
	for c in G.CANALI:  # audio.js: un interruttore e il volume per canale
		var k: String = c[0]
		righe.append({h = 52.0, draw = func(px: float, py: float, cw: float) -> void:
			var on: bool = G.AUD[k + "On"]
			bottone(Rect2(px, py, cw - 104, 43), c[1] + ": " + ("sì · %d%%" % roundi(G.AUD[k] * 100) if on else "no"), func(_p) -> void: G.aud_cambia(k, 0))
			bottone(Rect2(px + cw - 96, py, 44, 43), "−", func(_p) -> void: G.aud_cambia(k, -.1))
			bottone(Rect2(px + cw - 44, py, 44, 43), "+", func(_p) -> void: G.aud_cambia(k, .1))})
	_righe_interfaccia(righe, b)
	righe.append({h = 22.0, draw = func(px: float, py: float, _cw: float) -> void: t("GRAFICA", px, py + 12, "800 11px Rubik", SUN, 0, 1)})
	righe.append(b.call("Città 3D (prova): " + G.CITTA3D[G.citta3d], func(_p) -> void: G.set_citta3d((G.citta3d + 1) % 3)))
	var vi := clampi(int(G.ls_get("furo_vista3d", 0)), 0, 2)
	righe.append(b.call("Vista 3D: " + ["Dall'alto", "Media", "Inclinata"][vi], func(_p) -> void:
		G.sfx("tick")
		if G.c3d: G.c3d.cambia_vista((vi + 1) % 3)
		else: G.ls_set("furo_vista3d", (vi + 1) % 3)))
	righe.append(b.call("Camera alle spalle: " + ("sì" if G.ls_get("furo_spalle", true) else "no"), func(_p) -> void:  # 0.13.1: viste Media e Inclinata
		G.sfx("tick"); G.ls_set("furo_spalle", not bool(G.ls_get("furo_spalle", true)))))
	righe.append(b.call("Scossa della camera: " + ("sì" if G.ls_get("furo_scossa", true) else "no"), func(_p) -> void:  # 0.14.0
		G.sfx("tick"); G.ls_set("furo_scossa", not bool(G.ls_get("furo_scossa", true)))))
	var vc := clampi(int(G.ls_get("furo_velcam", 1)), 0, 2)  # 0.13.2
	righe.append(b.call("Velocità della camera: " + ["lenta", "normale", "veloce"][vc], func(_p) -> void:
		G.sfx("tick"); G.ls_set("furo_velcam", (vc + 1) % 3)))
	var ms := clampi(int(G.ls_get("furo_mira", 1)), 0, 2)  # 0.15.1
	righe.append(b.call("Sensibilità della mira: " + ["bassa", "normale", "alta"][ms], func(_p) -> void:
		G.sfx("tick"); G.ls_set("furo_mira", (ms + 1) % 3)))
	righe.append(b.call("Camera automatica nei vicoli: " + ("sì" if G.ls_get("furo_vicoli", true) else "no"), func(_p) -> void:
		G.sfx("tick"); G.ls_set("furo_vicoli", not bool(G.ls_get("furo_vicoli", true)))))
	righe.append(b.call("Qualità 3D: " + ["bassa", "media", "alta"][clampi(int(G.ls_get("furo_qualita3d", 1)), 0, 2)], func(_p) -> void:
		G.ls_set("furo_qualita3d", (clampi(int(G.ls_get("furo_qualita3d", 1)), 0, 2) + 1) % 3)))
	righe.append(b.call("Risoluzione 3D automatica: " + ("sì" if G.ls_get("furo_ris3d", true) else "no"), func(_p) -> void:  # 0.13.3
		G.sfx("tick"); G.ls_set("furo_ris3d", not bool(G.ls_get("furo_ris3d", true)))))
	righe.append(b.call("Fotogrammi al secondo: %d al massimo%s" % [int(G.ls_get("furo_maxfps", 60)), " (lo schermo ne fa %d)" % Engine.max_fps if Engine.max_fps < int(G.ls_get("furo_maxfps", 60)) else ""], func(_p) -> void:
		G.sfx("tick"); G.ls_set("furo_maxfps", {30: 60, 60: 90, 90: 120}.get(int(G.ls_get("furo_maxfps", 60)), 30)); G.limite_fps()))
	if G.PRES.disponibili(): righe.append(b.call("Prestazioni costanti: " + ("sì" if G.ls_get("furo_costanti", false) else "no"), func(_p) -> void:  # 0.14.3
		G.sfx("tick"); G.ls_set("furo_costanti", not bool(G.ls_get("furo_costanti", false))); G.limite_fps()))
	righe.append(b.call("Contorno fumetto: " + ("sì" if G.ls_get("furo_contorno", true) else "no"), func(_p) -> void:
		var on := not bool(G.ls_get("furo_contorno", true)); G.ls_set("furo_contorno", on)
		if G.c3d: G.c3d.contorno(on)))
	righe.append({h = 22.0, draw = func(px: float, py: float, _cw: float) -> void: t("FONTI DEI DATI", px, py + 12, "800 11px Rubik", SUN, 0, 1)})
	for f in FONTI:
		var ll := a_capo(f, "12px Rubik", w - 36)
		righe.append({h = ll.size() * 16.0 + 6, draw = func(px: float, py: float, _cw: float) -> void:
			for k in ll.size(): t(ll[k], px, py + 8 + k * 16, "12px Rubik", TENUE, 0, 1)})
	if G.started: righe.append(b.call("Editor della mappa", func(_p) -> void: ed.apri()))
	righe.append(b.call("Chiudi", func(_p) -> void: impost_open = false, true))
	scheda("impost", w, "Impostazioni", righe)
# ------------------------------------------------------------------ G0.13: interfaccia personalizzabile (scripts/Tema.gd)
func _cambia(k: String, v) -> void: G.sfx("tick"); tema[k] = v; salva_tema()
func _righe_interfaccia(righe: Array, b: Callable) -> void:
	righe.append({h = 22.0, draw = func(px: float, py: float, _cw: float) -> void: t("INTERFACCIA", px, py + 12, "800 11px Rubik", SUN, 0, 1)})
	righe.append(b.call("Stile: " + Tema.STILI[tema.stile], func(_p) -> void: G.sfx("tick"); applica_tema(Tema.base((int(tema.stile) + 1) % Tema.STILI.size())); salva_tema()))
	righe.append({h = 52.0, draw = func(px: float, py: float, cw: float) -> void:
		var a: Array = Tema.ACCENTI[tema.accento]
		bottone(Rect2(px, py, cw - 52, 43), "Colore: " + a[0], func(_p) -> void: _cambia("accento", (int(tema.accento) + 1) % Tema.ACCENTI.size()))
		x.fill_style = a[1]; x.circle(px + cw - 22, py + 21, 16); x.stroke_style = FG; x.line_width = 2; x.begin_path(); x.arc(px + cw - 22, py + 21, 16, 0, TAU); x.stroke()})
	righe.append({h = 52.0, draw = func(px: float, py: float, cw: float) -> void:
		bottone(Rect2(px, py, cw - 104, 43), "Pannelli: %d%%" % roundi(float(tema.opac) * 100), func(_p) -> void: pass)
		bottone(Rect2(px + cw - 96, py, 44, 43), "−", func(_p) -> void: _cambia("opac", clampf(float(tema.opac) - 0.1, 0.35, 1.0)))
		bottone(Rect2(px + cw - 44, py, 44, 43), "+", func(_p) -> void: _cambia("opac", clampf(float(tema.opac) + 0.1, 0.35, 1.0)))})
	righe.append(b.call("Angoli: " + ("tondi" if tema.angoli == 0 else "squadrati"), func(_p) -> void: _cambia("angoli", 1 - int(tema.angoli))))
	righe.append(b.call("Pulsanti: " + ("con icone" if tema.icone else "con scritte"), func(_p) -> void: _cambia("icone", not tema.icone)))
	righe.append(b.call("Grandezza pulsanti: " + Tema.DIM[tema.dim][0], func(_p) -> void: _cambia("dim", (int(tema.dim) + 1) % Tema.DIM.size())))
	righe.append(b.call("Minimappa: " + ("tonda" if tema.mappa == 1 else "quadrata"), func(_p) -> void: _cambia("mappa", 1 - int(tema.mappa))))
	righe.append(b.call("Disposizione: " + ("nuova" if tema.disp == 1 else "classica (web)"), func(_p) -> void: _cambia("disp", 1 - int(tema.disp))))
	righe.append(b.call("Scegli fra gli stili di base", func(_p) -> void: G.sfx("tick"); scelta_open = true))

## scelta fra i tre stili di base: al primo avvio (dopo "Tocca per iniziare", mentre la mappa carica) e dalle Impostazioni
var scelta_open := false
var _anteprime: Array = []
func _scelta_tema(prima := false) -> void:
	if _anteprime.is_empty():
		for i in 3: _anteprime.append(load("res://assets/interfaccia/stile_%d.jpg" % (i + 1)))
	if prima:
		var g := Ctx.radial(W / 2, H * .38, 0, W / 2, H * .38, maxf(W, H) * .62)
		g.add_color_stop(0, "#5a2410"); g.add_color_stop(.45, "#2a0f08"); g.add_color_stop(1, "#0b0606")
		x.fill_style = g; x.fill_rect(0, 0, W, H); blocco(Rect2(0, 0, W, H))
	else: _velo("rgba(8,8,8,.9)")
	var oriz := W > H
	var top := ins.y + (14.0 if oriz else 40.0)
	t("Scegli l'interfaccia", W / 2, top + 14, ("24px Bungee" if TITOLO == "Bungee" else "900 26px Rubik"), SUN, 1, 1)
	var sott := a_capo("Colori, pulsanti e minimappa si cambiano quando vuoi in Impostazioni → Interfaccia.", "13px Rubik", W - ins.x - ins.z - 30)
	for i in sott.size(): t(sott[i], W / 2, top + 40 + i * 17, "13px Rubik", "#e8dcc4", 1, 1)
	top += (sott.size() - 1) * 17
	var n := 3; var gap := 14.0
	var cw := minf((W - ins.x - ins.z - 40 - gap * 2) / 3.0, 290.0) if oriz else minf(W - 40, 360.0)
	var ih := cw * 0.45
	var ch := ih + 48
	var y0 := top + 62
	var sel := int(tema.get("stile", 0))
	for i in n:
		var r := Rect2(W / 2 - (cw * 3 + gap * 2) / 2 + i * (cw + gap), y0, cw, ch) if oriz else Rect2(W / 2 - cw / 2, y0 + i * (ch + 12), cw, ch)
		var on := sel == i + 1
		rr(r.grow(3), 14, SUN if on else "rgba(255,255,255,.12)")
		rr(r, 12, "#141319")
		x.save(); x.begin_path(); x.round_rect(r.position.x, r.position.y, cw, ih, 12); x.clip()
		x.draw_image(_anteprime[i], r.position.x, r.position.y, cw, ih); x.restore()
		t(Tema.STILI[i + 1], r.position.x + 12, r.position.y + ih + 16, "800 15px Rubik", "#f6f1e4", 0, 1)
		t(Tema.DESCR[i + 1], r.position.x + 12, r.position.y + ih + 35, "12px Rubik", "#b9b2a2", 0, 1)
		if on: x.fill_style = SUN; x.circle(r.end.x - 18, r.position.y + ih + 24, 10); t("✓", r.end.x - 18, r.position.y + ih + 24, "900 13px Rubik", SU_ACC, 1, 1)
		hit(r, func(_p) -> void: G.sfx("tick"); applica_tema(Tema.base(i + 1)))
	var yb := (y0 + ch + 16) if oriz else (y0 + 3 * (ch + 12) + 6)
	var bw := minf(W - 40, 330.0)
	bottone(Rect2(W / 2 - bw / 2, yb, bw, 44), "Va bene questa" if sel > 0 else "Scegli uno stile", func(_p) -> void:
		if int(tema.get("stile", 0)) == 0: return
		salva_tema(); scelta_open = false
		if prima: G.tema_scelto(), sel > 0)
	var cl := "Tieni la classica (come la web app)"
	var cr := Rect2(W / 2 - tw(cl, "600 13px Rubik") / 2 - 10, yb + 50, tw(cl, "600 13px Rubik") + 20, 30)
	t(cl, W / 2, cr.get_center().y, "600 13px Rubik", "#e8dcc4", 1, 1); x.fill_style = "rgba(232,220,196,.5)"; x.fill_rect(cr.position.x + 10, cr.end.y - 6, cr.size.x - 20, 1)
	hit(cr, func(_p) -> void:
		G.sfx("tick"); applica_tema(Tema.base(0)); salva_tema(); scelta_open = false
		if prima: G.tema_scelto())

# ------------------------------------------------------------------ impostazioni.js (0.24): fps e crediti
func fps_on() -> bool: return bool(G.ls_get("furo_mostra_fps", false))
var _fps_txt := "… fps"; var _fps_t := 0; var _fps_acc := 0.0; var _fps_n := 0
func _fps() -> void:
	_fps_acc += get_process_delta_time() * 1000.0; _fps_n += 1
	var ora := Time.get_ticks_msec()
	if ora - _fps_t > 500 and _fps_n:
		var ms := _fps_acc / _fps_n; _fps_txt = "%d fps · %.1f ms" % [roundi(1000 / ms), ms]; _fps_acc = 0; _fps_n = 0; _fps_t = ora
	var w := tw(_fps_txt, "600 10px Rubik") + 12; var r := Rect2(W / 2 - w / 2, ins.y + 2, w, 14)
	rr(r, 6, "rgba(0,0,0,.45)"); t(_fps_txt, W / 2, r.get_center().y, "600 10px Rubik", "#cfe8b0", 1, 1)
## crediti: stemma in alto, testo da data/crediti.json, scorrimento lento che si ferma se tocchi
var cr_open := false; var cr_auto := false; var cr_t0 := 0
var CREDITI := {}
const FONTE_QUOTE := {cosa = "Quote del terreno (versione Godot)", dicitura = "TINITALY 1.1, INGV – Tarquini S. et al. (2023), DOI 10.13127/tinitaly/1.1", licenza = "CC BY 4.0"}
func _crediti() -> void:
	if CREDITI.is_empty(): CREDITI = JSON.parse_string(FileAccess.get_file_as_string("res://data/crediti.json"))
	var C := CREDITI
	var g := Ctx.radial(W / 2, H * .18, 0, W / 2, H * .18, maxf(W, H) * .9)
	g.add_color_stop(0, "rgba(168,80,28,.6)"); g.add_color_stop(.45, "rgba(42,15,8,.94)"); g.add_color_stop(.8, "rgba(8,4,4,.98)"); g.add_color_stop(1, "rgba(8,4,4,.98)")
	x.fill_style = "#080404"; x.fill_rect(0, 0, W, H); x.fill_style = g; x.fill_rect(0, 0, W, H)
	var tw_ := minf(430.0, W - 32); var cx := W / 2
	var L: Array = []  # [testo, font, colore, spazio prima]
	var chiaro := Color(241 / 255.0, 230 / 255.0, 210 / 255.0)
	var h4 := func(s: String) -> void: L.append([s.to_upper(), "800 13px Rubik", SUN, 30.0])
	var p := func(s: String, f: String, col: Variant, sp: float) -> void:
		var ll := a_capo(s, f, tw_)
		for i in ll.size(): L.append([ll[i], f, col, sp if i == 0 else 0.0])
	L.append([C.titolo, "34px Bungee", SUN, 10.0]); p.call(C.sottotitolo, "italic 15px Rubik", Color(chiaro, .85), 4.0)
	h4.call("Gioco"); p.call(C.autore, "700 15px Rubik", chiaro, 4.0)
	h4.call("Ringraziamenti")
	for n in C.ringraziamenti: p.call(n, "15px Rubik", chiaro, 4.0)
	h4.call("Dati e fonti")
	for f in C.fonti + [FONTE_QUOTE]:
		p.call(f.cosa, "700 15px Rubik", chiaro, 4.0); p.call(f.dicitura, "15px Rubik", chiaro, 4.0)
		if f.get("licenza", "") != "": p.call(f.licenza, "12px Rubik", Color(chiaro, .6), 0.0)
	h4.call(C.collaborato_titolo)
	for n in C.collaborato: p.call(n, "15px Rubik", chiaro, 4.0)
	p.call(C.collaborato_nota, "italic 15px Rubik", chiaro, 4.0)
	h4.call("Risorse")
	for f in C.get("risorse", []):
		p.call(f.cosa, "700 15px Rubik", chiaro, 4.0); p.call(f.dicitura, "15px Rubik", chiaro, 4.0)
		if f.get("licenza", "") != "": p.call(f.licenza, "12px Rubik", Color(chiaro, .6), 0.0)
	h4.call("Musica")
	for n in (C.musica if C.musica.size() else [C.musica_vuota]): p.call(n, "15px Rubik", chiaro, 4.0)
	h4.call("Gioca e fai giocare"); p.call(C.link, "700 15px Rubik", chiaro, 4.0)
	p.call(Furo.GIOCO + " · Othieri · versione " + Furo.VERSIONE, "12px Rubik", Color(chiaro, .55), 34.0)
	var sw := minf(W * .7, 300.0); var sh: float = sw * stemma.get_height() / stemma.get_width() if stemma else 0.0
	var top := ins.y + 24.0; var area := Rect2(0, 0, W, H - ins.w - 70)
	var tot := sh + 10
	for l in L: tot += l[3] + 22
	tot += area.size.y * .4
	if cr_auto and Time.get_ticks_msec() - cr_t0 > 1500: scroll["crediti"] = scroll.get("crediti", 0.0) + get_process_delta_time() * 30
	_scroll_max["crediti"] = maxf(0, top + tot - area.size.y)
	var sc: float = clampf(scroll.get("crediti", 0.0), 0, maxf(0, top + tot - area.size.y)); scroll["crediti"] = sc
	x.save(); x.begin_path(); x.rect(0, 0, W, area.size.y); x.clip()
	var y := top - sc
	if stemma: x.draw_image(stemma, cx - sw / 2, y, sw, sh)
	y += sh + 10
	for l in L:
		y += l[3]; t(l[0], cx, y + 11, l[1], l[2], 1, 1); y += 22
	x.restore()
	hits.append([area, func(_p) -> void: cr_auto = false, "crediti"])
	blocco(Rect2(0, area.size.y, W, H - area.size.y))
	bottone(Rect2(cx - 90, H - ins.w - 14 - 44, 180, 44), "Chiudi", func(_p) -> void: cr_open = false; cr_auto = false, true)
func _aiuto() -> void:
	_velo("rgba(8,8,8,.86)")
	var w := minf(W * .92, 420.0)
	var testo := ["Telefono: joystick con il pollice sinistro, a destra SALI/SCENDI, COLPISCI (a piedi) e FRENO (in auto). Tocca la minimappa per la mappa grande. Tocca il riquadro dei dialoghi per andare avanti.",
		"Tastiera: WASD o frecce per muoverti, E per salire e scendere, F per colpire, Spazio per il freno a mano e i dialoghi, M per la mappa."]
	if G.citta3d > 0: testo = testo + ["Città 3D: V (o il pulsante con l'angolo sotto lo zoom) cambia la vista: dall'alto, media, inclinata.",
		"Mira (viste media e inclinata): tieni premuto SPARA e sposta il pollice di lato, la camera resta alle spalle; lascia per sparare, lascia sulla ✕ per annullare. Dall'alto trascini verso dove vuoi tirare. Col mouse: tasto destro per mirare, sinistro per sparare.",
		"Doppio tocco a destra, dove non ci sono pulsanti: la camera torna alle spalle."]
	var righe: Array = []
	for p in testo:
		var ls = a_capo(p, "14px Rubik", w - 36)
		righe.append({h = ls.size() * 21.0 + 14, draw = func(px: float, py: float, _cw: float) -> void:
			for i in ls.size(): t(ls[i], px, py + 10 + i * 21, "14px Rubik", MUTED, 0, 1)})
	righe.append({h = 52.0, draw = func(px: float, py: float, cw: float) -> void: bottone(Rect2(px, py, cw, 43), "Ho capito", func(_p) -> void: G.help_open = false, true)})
	scheda("aiuto", w, "Comandi", righe)
func _zaino() -> void:
	_velo()
	var w := minf(W * .92, 360.0)
	var righe: Array = [{h = 52.0, draw = func(px: float, py: float, cw: float) -> void:
		rr(Rect2(px, py, cw, 44), 10, CELLA2, LINE); t("💶", px + 25, py + 22, "24px Rubik", FG, 1, 1)
		t(_euro(G.player.money) + " €", px + 50, py + 15, "800 13px Rubik", FG, 0, 1); t("Contanti", px + 50, py + 31, "11px Rubik", MUTED, 0, 1)}]
	if G.player.inv.is_empty():
		righe.append({h = 24.0, draw = func(px: float, py: float, _cw: float) -> void: t("Lo zaino è vuoto.", px, py + 10, "13px Rubik", MUTED, 0, 1)})
	for k in G.player.inv:
		var it: Dictionary = G.ITEMS.get(k, {n = k, ic = "❔", d = ""})
		var nn: int = G.player.inv[k]
		var dl = a_capo(it.d, "11px Rubik", w - 36 - 60 - (60 if it.get("use") else 0))
		var hh := maxf(44, 20 + dl.size() * 14 + 10)
		righe.append({h = hh + 8, draw = func(px: float, py: float, cw: float) -> void:
			rr(Rect2(px, py, cw, hh), 10, CELLA2, LINE); _icona(it.ic, px + 25, py + hh / 2, 24)
			t(it.n + (" ×" + str(nn) if nn > 1 else ""), px + 50, py + 15, "800 13px Rubik", FG, 0, 1)
			for i in dl.size(): t(dl[i], px + 50, py + 31 + i * 14, "11px Rubik", MUTED, 0, 1)
			if it.get("use"): bottone(Rect2(px + cw - 64, py + hh / 2 - 15, 54, 30), "Usa", func(_p) -> void: G.use_item(k), false, "800 12px Rubik")})
	righe.append({h = 52.0, draw = func(px: float, py: float, cw: float) -> void: bottone(Rect2(px, py + 6, cw, 43), "Chiudi", func(_p) -> void: G.bag_close())})
	scheda("zaino", w, "Zaino", righe)
	hits.insert(0, [Rect2(0, 0, W, H), func(_p) -> void: G.bag_close()])
## 0.15.0: il banco dell'armeria
func _armeria() -> void:
	_velo(); var w := minf(W * .92, 380.0)
	var righe: Array = [{h = 30.0, draw = func(px: float, py: float, _cw: float) -> void: t("Hai " + _euro(G.player.money) + " €", px, py + 10, "800 14px Rubik", SUN, 0, 1)}]
	for i in G.ARMERIA.size():
		var v: Array = G.ARMERIA[i]; var it: Dictionary = G.ITEMS[v[0]]; var ce: bool = G.arma_i(v[0]) > 0 and G.has_item(v[0]); var hai: int = int(G.player.inv.get(v[0], 0))
		var dl = a_capo(it.d + (" Ne hai %d." % hai if v[1] > 1 and hai else ""), "11px Rubik", w - 36 - 50 - 86); var hh := maxf(50, 24 + dl.size() * 14 + 8)
		righe.append({h = hh + 8, draw = func(px: float, py: float, cw: float) -> void:
			rr(Rect2(px, py, cw, hh), 10, CELLA2, LINE); _icona(it.ic, px + 25, py + hh / 2, 24)
			t(("%d " % v[1] if v[1] > 1 else "") + it.n, px + 50, py + 15, "800 13px Rubik", FG, 0, 1)
			for j in dl.size(): t(dl[j], px + 50, py + 31 + j * 14, "11px Rubik", MUTED, 0, 1)
			if ce: t("Ce l'hai", px + cw - 42, py + hh / 2, "700 12px Rubik", MUTED, 1, 1)
			else: bottone(Rect2(px + cw - 82, py + hh / 2 - 20, 74, 40), "%d €" % v[2], func(_p) -> void: G.compra_arma(i), false, "800 14px Rubik")})
	righe.append({h = 52.0, fisso = true, draw = func(px: float, py: float, cw: float) -> void: bottone(Rect2(px, py + 6, cw, 43), "Chiudi", func(_p) -> void: G.bag_close())})
	scheda("armeria", w, "Armeria", righe)
	hits.insert(0, [Rect2(0, 0, W, H), func(_p) -> void: G.bag_close()])
func _icona(ic: String, cx: float, cy: float, sz: float, col := "") -> void:
	if ic in G.DISEGNATE:
		x.save(); x.translate(cx, cy); x.rotate(-PI / 4); x.scale(sz / 22.0 * 1.6, sz / 22.0 * 1.6); x.translate(-1.6 if ic == "leppa" else -.4, 0); G.paint_knife(x, ic); x.restore()
	else: t(ic, cx, cy, "%dpx Rubik" % int(sz), col if col != "" else FG, 1, 1)
## 0.15.0: un anello di spicchi, solo le armi che si hanno, tutto dentro lo schermo e attorno al pulsante dell'arma
func _ruota() -> void:
	x.fill_style = "rgba(0,0,0,.45)"; x.fill_rect(0, 0, W, H)
	hit(Rect2(0, 0, W, H), func(_p) -> void: G.wheel_close())
	var L := range(G.WEAPONS.size()).filter(func(i) -> bool: return G.owned(i)); var n := L.size(); var R := 124.0 if n > 4 else 108.0; var R0 := 42.0
	var b: Vector2 = get_node("../Comandi")._centro("wpn"); var c := Vector2(clampf(b.x, ins.x + R + 8, W - ins.z - R - 8), clampf(b.y, ins.y + R + 8, H - ins.w - R - 8))
	var passo := TAU / n
	for k in n:
		var i: int = L[k]; var w: Dictionary = G.WEAPONS[i]; var on: bool = i == G.player.weapon; var a := -PI / 2 + k * passo
		x.fill_style = SUN if on else "rgba(20,18,15,.94)"; x.stroke_style = "rgba(246,241,228,.35)"; x.line_width = 1.5
		x.begin_path(); x.arc(c.x, c.y, R, a - passo / 2 + .02, a + passo / 2 - .02)
		var q := 12; for j in q + 1: var v := c + Vector2.from_angle(a + passo / 2 - .05 - (passo - .1) * j / q) * R0; x.line_to(v.x, v.y)
		x.close_path(); x.fill(); x.stroke()
		var p := c + Vector2.from_angle(a) * (R + R0) * .5 if n > 1 else c - Vector2(0, 82); var col := "#1a1408" if on else "#f6f1e4"
		if w.has("fuoco"): p.y -= 9
		_icona(w.ic, p.x, p.y - 7, 30, col); t(w.n.split(" ")[0], p.x, p.y + 17, "800 11px Rubik", col, 1, 1)
		if w.has("fuoco"): t("%d · %d" % [int(G.player.x_.get("carico", {}).get(w.k, 0)), int(G.player.inv.get(w.fuoco.mun, 0))], p.x, p.y + 30, "700 10px Rubik", col, 1, 1)
	x.fill_style = "rgba(20,18,15,.96)"; x.circle(c.x, c.y, R0 - 4); t("Chiudi", c.x, c.y, "700 11px Rubik", "#f6f1e4", 1, 1)
	hit(Rect2(c - Vector2(R, R), Vector2(R, R) * 2), func(pp) -> void:
		var v: Vector2 = pp - c
		if v.length() < R0 - 4 or v.length() > R + 10: G.wheel_close(); return
		if G.set_weapon(L[posmod(roundi((v.angle() + PI / 2) / passo), n)]): G.wheel_close())
var cod_tab := 0
func _codici() -> void:
	_velo("rgba(8,8,8,.86)")
	var w := minf(W * .92, 420.0); var cw := (w - 36 - 7) / 2
	var righe: Array = []
	righe.append({h = 46.0, draw = func(px: float, py: float, cw2: float) -> void:
		var bw := (cw2 - 8) / 2
		for k in 2:
			var r := Rect2(px + k * (bw + 8), py, bw, 36); var on := cod_tab == k
			rr(r, 10, SUN if on else CELLA, null if on else LINE); t(["In gioco · " + str(G.code_count()) + "/20", "Dal vero · " + str(G.cv_trovati.size()) + "/" + str(G.CV.size())][k], r.get_center().x, r.get_center().y, "700 14px Rubik", "#111" if on else FG, 1, 1)
			hit(r, func(_p) -> void: G.sfx("tick"); cod_tab = k; G.cv_msg = "")})
	if cod_tab == 1: _codici_vero(righe, w, cw); return
	for row in 10:
		var hh := 0.0; var celle: Array = []
		for col in 2:
			var i := row * 2 + col; var c: Dictionary = G.CODES[i]; var on: bool = G.cod_trovati.has(i)
			var fl = a_capo("«" + c.f + "»" if on else "???", "italic 11px Rubik", cw - 16)
			var zl = a_capo(c.z, "11px Rubik", cw - 16)
			var ch = 14 + 16 + zl.size() * 14 + fl.size() * 14
			hh = maxf(hh, ch); celle.append([i, c, on, fl, zl])
		righe.append({h = hh + 7, draw = func(px: float, py: float, _cw: float) -> void:
			for k in 2:
				var ce: Array = celle[k]; var on: bool = ce[2]; var cx := px + k * (cw + 7)
				rr(Rect2(cx, py, cw, hh), 10, "#f4f2ec" if on else CELLA, "#111" if on else LINE)
				t("#" + str(ce[0] + 1), cx + 8, py + 7 + 8, "800 12px Rubik", "#c0392b" if on else MUTED, 0, 1)
				var yy := py + 7 + 18
				for l in ce[4]: t(l, cx + 8, yy + 6, "11px Rubik", "#555" if on else MUTED, 0, 1); yy += 14
				for l in ce[3]: t(l, cx + 8, yy + 6, "italic 11px Rubik", "#111" if on else "#8d8a82", 0, 1); yy += 14})
	righe.append({h = 56.0, draw = func(px: float, py: float, cw2: float) -> void: bottone(Rect2(px, py + 8, cw2, 43), "Chiudi", func(_p) -> void: G.close_codes())})
	scheda("codici", w, "Codici", righe)
## Dal vero: il campo per scrivere il codice, poi le 10 caselle e il premio
func _codici_vero(righe: Array, w: float, cw: float) -> void:
	righe.append({h = 40.0, draw = func(px: float, py: float, cw2: float) -> void:
		for i in a_capo("Hai trovato un QR di FURO per Ozieri? Scrivi qui il codice di 8 lettere.", "12px Rubik", cw2).size(): t(a_capo("Hai trovato un QR di FURO per Ozieri? Scrivi qui il codice di 8 lettere.", "12px Rubik", cw2)[i], px, py + 6 + i * 15, "12px Rubik", MUTED, 0, 1)})
	righe.append({h = 54.0, draw = func(px: float, py: float, cw2: float) -> void:
		var bw := 110.0
		if G.cv_found.is_empty() and py + 4 > H * .04 + 40: _campo(Rect2(px, py + 4, cw2 - bw - 8, 42), "codice", "Codice", 12)
		else: rr(Rect2(px, py + 4, cw2 - bw - 8, 42), 10, CELLA2, LINE)
		bottone(Rect2(px + cw2 - bw, py + 4, bw, 42), "Sblocca", func(_p) -> void:
			if G.cv_submit(nome_edit.text): nome_edit.text = "", true, "800 15px Rubik")})
	if G.cv_msg != "":
		righe.append({h = 24.0, draw = func(px: float, py: float, _cw: float) -> void: t(G.cv_msg, px, py + 8, "600 13px Rubik", OK if G.cv_msg_ok else DANGER, 0, 1)})
	var sel = G.ls_get(G.LS_CVPANDA, null)
	var celle: Array = []
	for i in G.CV.size(): celle.append(i)
	celle.append(-1)  # il premio
	for row in range(0, celle.size(), 2):
		var cc: Array = celle.slice(row, row + 2); var hh := 0.0; var info: Array = []
		for i: int in cc:
			var on: bool = G.cv_all() if i < 0 else G.cv_trovati.has(i)
			var c: Dictionary = G.CODVERO.premio if i < 0 else G.CV[i]
			var tit: String = ("🏆 " + str(c.nome) if on else "🏆 Tutti e 10") if i < 0 else ("#" + str(i + 1) + (" · " + str(c.n) if on else ""))
			var fl: Array = a_capo("«" + str(c.f) + "»" if on else ("Premio speciale: ???" if i < 0 else "Dal vero · ???"), "italic 11px Rubik", cw - 16)
			var tl: Array = a_capo(tit, "800 12px Rubik", cw - 16)
			var rw: Array = a_capo("🎁 " + str(c.r.nome), "11px Rubik", cw - 16) if on and i >= 0 else []
			var bt := ""
			if on and (i < 0 or c.r.tipo == "panda"): bt = "Sulla Panda" if ((sel is String and sel == "furo") if i < 0 else (sel != null and not sel is String and int(sel) == i)) else "Usa"
			elif on and c.r.tipo == "coppola": bt = "Indossata" if G.player.look.get("cap") else "Indossa"
			var ch := 14.0 + (tl.size() + fl.size() + rw.size()) * 14 + (34 if bt != "" else 0)
			hh = maxf(hh, ch); info.append([i, on, tl, fl, rw, bt, c])
		righe.append({h = hh + 7, draw = func(px: float, py: float, _cw: float) -> void:
			for k in info.size():
				var ce: Array = info[k]; var on: bool = ce[1]; var cx := px + k * (cw + 7)
				rr(Rect2(cx, py, cw, hh), 10, "#f4f2ec" if on else CELLA, SUN if ce[0] < 0 else ("#111" if on else LINE))
				var yy := py + 7
				for l in ce[2]: t(l, cx + 8, yy + 7, "800 12px Rubik", "#c0392b" if on else MUTED, 0, 1); yy += 14
				for l in ce[3]: t(l, cx + 8, yy + 7, "italic 11px Rubik", "#111" if on else "#8d8a82", 0, 1); yy += 14
				for l in ce[4]: t(l, cx + 8, yy + 7, "11px Rubik", "#555", 0, 1); yy += 14
				if ce[5] != "":
					var att: bool = ce[5] == "Sulla Panda" or ce[5] == "Indossata"; var br := Rect2(cx + 8, py + hh - 36, cw - 16, 28)
					rr(br, 8, SUN if att else CELLA, null if att else LINE); t(ce[5], br.get_center().x, br.get_center().y, "700 12px Rubik", "#111" if att else FG, 1, 1)
					var i: int = ce[0]
					hit(br, func(_p) -> void:
						if i >= 0 and ce[6].r.tipo == "coppola": G.cv_coppola()
						else: G.cv_usa_panda("furo" if i < 0 else i))})
	righe.append({h = 56.0, draw = func(px: float, py: float, cw2: float) -> void: bottone(Rect2(px, py + 8, cw2, 43), "Chiudi", func(_p) -> void: G.close_codes())})
	scheda("codici", w, "Codici", righe)
func _cv_trovato() -> void:
	_velo("rgba(8,8,8,.86)")
	var r: Dictionary = G.cv_found; var w := minf(W * .9, 380.0); var righe: Array = []
	var tit := "Codice non valido"; var lines: Array = []
	if r.get("ok"):
		var c: Dictionary = G.CV[r.i]; tit = "Codice già trovato" if r.get("old") else "Hai trovato un codice dal vero!"
		lines = [["«" + str(c.f) + "»", "italic 14px Rubik", FG], ["🎁 " + str(c.r.nome), "700 14px Rubik", SUN], ["Codici dal vero: " + str(G.cv_trovati.size()) + " / " + str(G.CV.size()), "13px Rubik", MUTED]]
		if G.cv_all() and not r.get("old"): lines.append(["🏆 Li hai trovati tutti: " + str(G.CODVERO.premio.nome) + "!", "700 14px Rubik", SUN])
	else: lines = [[str(r.get("msg", "")), "13px Rubik", MUTED]]
	for l in lines:
		var ll: Array = a_capo(l[0], l[1], w - 36)
		righe.append({h = ll.size() * 19.0 + 6, draw = func(px: float, py: float, _cw: float) -> void:
			for k in ll.size(): t(ll[k], px, py + 9 + k * 19, l[1], l[2], 0, 1)})
	righe.append({h = 56.0, draw = func(px: float, py: float, cw2: float) -> void: bottone(Rect2(px, py + 8, cw2, 43), "OK", func(_p) -> void: G.cv_close(), true)})
	scheda("cvfound", w, "Codice", righe, tit)
func _bus() -> void:
	_velo("rgba(8,8,8,.86)")
	var s: Dictionary = G.bus_open; var w := minf(W * .92, 420.0)
	var treno: bool = s.get("treno", false)
	var lst: Array = G.STAZ.filter(func(o) -> bool: return o.n != s.n) if treno else G.bus_list(s)
	var sub := "Treno della linea Chilivani – Olbia: scegli dove scendere." if treno else "Bus: scegli dove scendere."
	var righe: Array = [{h = 22.0, draw = func(px: float, py: float, _cw: float) -> void: t(sub, px, py + 6, "12px Rubik", MUTED, 0, 1)}]
	if lst.is_empty(): righe.append({h = 30.0, draw = func(px: float, py: float, _cw: float) -> void: t("Da qui non parte nessuna linea.", px, py + 12, "14px Rubik", MUTED, 0, 1)})
	for o in lst:
		righe.append({h = 46.0, draw = func(px: float, py: float, cw: float) -> void:
			var r := Rect2(px, py, cw, 40); rr(r, 10, CELLA, LINE)
			t(o.n, px + 12, py + 20, "600 14px Rubik", FG, 0, 1); t(_fmt_d(Vector2(o.x - s.x, o.y - s.y).length() / G.PXM), px + cw - 12, py + 20, "14px Rubik", MUTED, 2, 1)
			hit(r, func(_p) -> void: G.bus_go(o, "Chilivani – Olbia" if treno else G.bus_linea(o), treno))})
	righe.append({h = 52.0, draw = func(px: float, py: float, cw: float) -> void: bottone(Rect2(px, py + 6, cw, 43), "Resto qui", func(_p) -> void: G.close_bus())})
	scheda("bus", w, s.n if treno else "Fermata " + s.n, righe)
func _fine() -> void:
	var g := Ctx.radial(W / 2, H * .18, 0, W / 2, H * .18, maxf(W, H) * .9)
	g.add_color_stop(0, "rgba(168,80,28,.6)"); g.add_color_stop(.45, "rgba(42,15,8,.94)"); g.add_color_stop(.8, "rgba(8,4,4,.98)"); g.add_color_stop(1, "rgba(8,4,4,.98)")
	x.fill_style = g; x.fill_rect(0, 0, W, H); hit(Rect2(0, 0, W, H), func(_p) -> void: pass, )
	var bal: bool = G.end_open == "balente"
	var w := minf(W * .92, 430.0)
	var ps: Array = []
	if bal: ps = [["«" + G.CODES[19].f + "»", "italic 600 18px Rubik", "#fff6dc"], ["Hai trovato tutti e 20 i codici nascosti di Othieri.", "500 15px Rubik", "#f1e6d2"], ["Ci vediamo nel gioco completo.", "700 15px Rubik", "#fff"]]
	else: ps = [["Hai chiuso la prima missione. Othieri è ancora tua: girala, esplorala, cerca quello che è nascosto.", "500 15px Rubik", "#f1e6d2"],
		["Questa è la versione di prova di FURO. La grafica che vedi è quella dei primi test, fatta per mettere in piedi la città e la storia.", "500 15px Rubik", "#f1e6d2"],
		["Il gioco vero lo stiamo ridisegnando da zero: personaggi disegnati a mano, animazioni vere, macchine, scontri, nuraghi. Sarà molto più esplosivo.", "500 15px Rubik", "#f1e6d2"],
		["Capitolo I · Othieri — in arrivo.", "700 16px Rubik", SUN], ["Codici trovati: " + str(G.code_count()) + " / 20", "700 15px Rubik", "#111"], ["Gioca e fai giocare: furo.gembutcher.com", "700 15px Rubik", "#111"]]
	var righe: Array = []
	righe.append({h = 160.0, draw = func(px: float, py: float, cw: float) -> void:
		if stemma: var sw := minf(W * .78, 340.0) * .62; var sh := sw * stemma.get_height() / stemma.get_width(); x.draw_image(stemma, px + cw / 2 - sw / 2, py, sw, minf(sh, 150))})
	righe.append({h = 50.0, draw = func(px: float, py: float, cw: float) -> void: ombra_testo("SEI UN VERO BALENTE" if bal else "FINE DELLA PROVA", px + cw / 2, py + 25, "%dpx Bungee" % clampi(roundi(W * .09), 28, 42), SUN, 3, 3)})
	for p in ps:
		var ls = a_capo(p[0], p[1], w - 36)
		righe.append({h = ls.size() * 22.0 + 10, draw = func(px: float, py: float, cw: float) -> void:
			if p[2] == "#111": var tw_ := tw(p[0], p[1]) + 24; rr(Rect2(px + cw / 2 - tw_ / 2, py - 2, tw_, 26), 8, "#f4f2ec")
			for i in ls.size(): t(ls[i], px + cw / 2, py + 11 + i * 22, p[1], p[2], 1, 1)})
	for b in [["Continua a esplorare", func(_p) -> void: G.sfx("tick"); G.close_end(), true], ["Condividi", func(_p) -> void: DisplayServer.clipboard_set("https://furo.gembutcher.com/"); G.banner("Link copiato", "https://resolza.pages.dev/", 1800), false], ["Menu", func(_p) -> void: G.write_save(); G.close_end(); G.esci_al_menu(), false]]:
		righe.append({h = 52.0, draw = func(px: float, py: float, cw: float) -> void: var bw := minf(W * .8, 300.0); bottone(Rect2(px + cw / 2 - bw / 2, py, bw, 44), b[0], b[1], b[2], "800 16px Rubik")})
	scheda("fine", w, "", righe)

# ------------------------------------------------------------------ dialoghi e telefonate
func _dialogo() -> void:
	var w := minf(W * .94, 560.0)
	var por: bool = G.por_on()
	var padl := 104.0 if por else 16.0
	var lines = a_capo(G.dlg_full.substr(0, G.dlg_typing), "500 16px Rubik", w - padl - 16)
	var full_lines = a_capo(G.dlg_full, "500 16px Rubik", w - padl - 16)
	var con_nome: bool = G.dlg_name != "" and not por
	var h := 14 + (21.0 if con_nome else 0.0) + maxf(46, full_lines.size() * 23.2) + 16
	if por: h = maxf(h, 122)
	var r := Rect2(W / 2 - w / 2, H - ins.w - 16 - h, w, h)
	rr(r, 14, "rgba(14,12,10,.94)", "rgba(255,255,255,.14)", 2)
	var y := r.position.y + 14
	if con_nome: t(G.dlg_name, r.position.x + padl, y + 9, "15px Bungee", G.dlg_col, 0, 1); y += 21
	for i in lines.size(): t(lines[i], r.position.x + padl, y + 11 + i * 23.2, "500 16px Rubik", FG, 0, 1)
	if int(_t * 2) % 2 == 0:
		var ax := r.end.x - 14 - 11; var ay := r.end.y - 8 - 15
		x.fill_style = SUN; x.begin_path(); x.move_to(ax, ay); x.line_to(ax + 11, ay + 6.5); x.line_to(ax, ay + 13); x.close_path(); x.fill()
	if por: G.draw_portraits(x, r, self)
	hit(r, func(_p) -> void: G.sfx("tick"); G.next_line())
## 0.14.0: cellulare, notifiche e chiamate (scripts/Cellulare.gd)
var _cel: RefCounted
func _verbale() -> void:
	_velo("rgba(8,8,8,.86)"); var V: Dictionary = G.verbale; var w := minf(W * .92, 400.0); var righe: Array = []
	var riga := func(a: String, b: String, col) -> Dictionary: return {h = 30.0, draw = func(px: float, py: float, cw: float) -> void: t(a, px, py + 12, "600 15px Rubik", TENUE, 0, 1); t(b, px + cw, py + 12, "800 16px Rubik", col, 2, 1)}
	var testo := func(s: String, col) -> Dictionary: var L := a_capo(s, "600 15px Rubik", w - 36); return {h = L.size() * 19.0 + 10, draw = func(px: float, py: float, _cw: float) -> void: for i in L.size(): t(L[i], px, py + 10 + i * 19, "600 15px Rubik", col, 0, 1)}
	righe.append(riga.call("Soldi trattenuti", _euro(V.soldi) + " €", DANGER if V.soldi else FG))
	righe.append(riga.call("Armi sequestrate", "nessuna" if V.armi.is_empty() else str(V.armi.size()), DANGER if V.armi.size() else FG))
	for a in V.armi: righe.append(testo.call("· " + a, FG))
	if V.uniche.size(): righe.append(testo.call("Per riprendere %s: sportello del commissariato, %d € l'una." % [" e ".join(V.uniche), G.RISCATTO] if V.uniche.size() > 1 else "Per riprendere %s: sportello del commissariato, %d €." % [V.uniche[0], G.RISCATTO], SUN))
	righe.append({h = 56.0, fisso = true, draw = func(px: float, py: float, cw: float) -> void: bottone(Rect2(px, py + 4, cw, 46), "Ho capito", func(_p) -> void: G.verbale_chiudi(), true)})
	scheda("verbale", w, "Verbale", righe, "Commissariato di Ozieri · ore " + G.ora_txt())
func cel() -> RefCounted:
	if not _cel: _cel = preload("res://scripts/Cellulare.gd").new(self)
	return _cel

# ------------------------------------------------------------------ mappa grande
func _mappa_grande() -> void:
	x.save(); G.draw_big(x); x.restore()
	blocco(Rect2(0, 0, W, H))
	var bx := W - ins.z - 10; var by := 10 + ins.y
	for b in [["Chiudi", func(_p) -> void: G.toggle_big(), true], ["Dove sono", func(_p) -> void: G.big_dove(), false], ["Missione", func(_p) -> void: G.big_missione(), false]]:
		var bw := tw(b[0], "700 13px Rubik") + 28; bx -= bw
		var r := Rect2(bx, by, bw, 36)
		rr(r, 18, SUN if b[2] else PANEL, LINE); t(b[0], r.get_center().x, r.get_center().y, "700 13px Rubik", "#111" if b[2] else FG, 1, 1)
		hit(r, b[1]); bx -= 8
	var lx := 10 + ins.x; var ly := H - ins.w - 10 - 28
	for i in G.PLBL.size():
		var lab: String = G.PLBL[i]; var bw := tw(lab, "700 12px Rubik") + 20 + 16
		if lx + bw > W - 10: lx = 10 + ins.x; ly -= 34
		var r := Rect2(lx, ly, bw, 28); var off: bool = G.p_hide.has(i)
		x.global_alpha = .4 if off else 1.0
		rr(r, 14, PANEL, LINE); x.fill_style = G.PCOL[i]; x.circle(lx + 15, ly + 14, 5); x.stroke_style = "#111"; x.line_width = 1; x.begin_path(); x.arc(lx + 15, ly + 14, 5, 0, TAU); x.stroke()
		t(lab, lx + 26, ly + 14, "700 12px Rubik", FG, 0, 1); x.global_alpha = 1
		hit(r, func(_p) -> void:
			if G.p_hide.has(i): G.p_hide.erase(i)
			else: G.p_hide[i] = true)
		lx += bw + 6
	if G.big_info != "":
		var ls: Array = G.big_info.split("\n"); var w := 0.0
		for l in ls: w = maxf(w, tw(l, "700 14px Rubik"))
		w = minf(w + 28, minf(W * .86, 360)); var r := Rect2(W / 2 - w / 2, 62 + ins.y, w, 18 + ls.size() * 20)
		rr(r, 12, PANEL, LINE)
		for i in ls.size(): t(ls[i], W / 2, r.position.y + 19 + i * 20, ("700 14px Rubik" if i == 0 else "14px Rubik"), FG, 1, 1)

# ------------------------------------------------------------------ menu, creazione del personaggio
func _menu() -> void:
	if G.intro_on():
		G.intro_draw_screen(x, W, H, self)
		if not (G.intro_attiva and G.menu_aperto): return  # alla fine dell'intro il menu compare sopra l'alba
	elif G.creator_open: _creatore(); return
	else: G.menu_bg(x, W, H)
	if _solo3d: return  # DebugShot --solo3d: lo sfondo del menu senza pulsanti
	var g := Ctx.linear(0, 0, 0, H); g.add_color_stop(0, "rgba(8,4,4,.35)"); g.add_color_stop(.3, "rgba(8,4,4,0)"); g.add_color_stop(.55, "rgba(8,4,4,0)"); g.add_color_stop(1, "rgba(8,4,4,.55)")
	x.fill_style = g; x.fill_rect(0, 0, W, H)
	var dw := tw("DEMO · " + Furo.VERSIONE, "800 11px Rubik") + 18
	rr(Rect2(W - 12 - dw, 10 + ins.y + 2, dw, 22), 6, "#000"); rr(Rect2(W - 12 - dw, 10 + ins.y, dw, 22), 6, SUN); t("DEMO · " + Furo.VERSIONE, W - 12 - dw / 2, 10 + ins.y + 11, "800 11px Rubik", SU_ACC, 1, 1)
	var bw := minf(W * .84, 330.0)
	var labels: Array = [["Nuova partita", func(_p) -> void: G.menu_nuova(), true]]
	if G.load_save(): labels.append(["Continua", func(_p) -> void: G.menu_continua(), false])
	if not G.loaded: labels = [["Caricamento della mappa…", func(_p) -> void: pass, true]]  # si gioca appena la mappa è pronta
	labels.append(["Rivedi l'intro", func(_p) -> void: G.rivedi_intro(), false])
	labels.append(["Comandi", func(_p) -> void: G.help_open = true, false])
	labels.append(["Impostazioni", func(_p) -> void: impost_open = true, false])
	var bh := 14 * 2 + labels.size() * 47 + (labels.size() - 1) * 10.0
	var sp := 2.0 * H / 100
	var stem_h := clampf(H - bh - 26 - sp * 3 - 20, 60, 400)
	if stemma:
		var sw := minf(minf(W * .96, 640.0), stem_h * stemma.get_width() / stemma.get_height())
		var shh := sw * stemma.get_height() / stemma.get_width()
		x.draw_image(stemma, W / 2 - sw / 2, sp + ins.y, sw, shh)
	var pr := Rect2(W / 2 - bw / 2, H - ins.w - 26 - bh, bw, bh)
	rr(pr, 18, "rgba(12,7,5,.62)", "rgba(255,190,120,.12)")
	for i in labels.size():
		var l: Array = labels[i]
		bottone(Rect2(pr.position.x + 14, pr.position.y + 14 + i * 57, bw - 28, 47), l[0], l[1], l[2])
	t((Furo.GIOCO + " · " + Furo.CAPITOLO + " · versione " + Furo.VERSIONE).to_upper(), W / 2, H - ins.w - 7 - 6, "600 11px Rubik", "rgba(242,197,138,.6)", 1, 1)
	if G.help_open: _aiuto()
	if impost_open: _impostazioni()
	if scelta_open: _scelta_tema()
	if cr_open: _crediti()

func _creatore() -> void:
	x.fill_style = "rgba(8,8,8,.86)"; x.fill_rect(0, 0, W, H)
	var L: Dictionary = G.player.look
	var in3d: bool = G.citta3d > 0
	var land := in3d and W > H * 1.15  # G0.12: in orizzontale anteprima a sinistra e scelte a destra
	var lato_w := minf(W * .36, 330.0) if land else 0.0
	var w := minf(W * .92 - lato_w, 420.0)
	var righe: Array = []
	if land:
		righe.append({testa = true, lato_w = lato_w, h = 0.0, draw = func(px: float, py: float, cw: float, ch: float) -> void: _anteprima3d(Rect2(px, py, cw, ch))})
	elif in3d:  # G0.12: anteprima ferma in alto, più bassa se lo spazio è poco (tastiera aperta)
		var hp := clampf((H - maxf(ins.w, tastiera_h()) - ins.y - 16 - 52 - 66 - 70) * .5, 100.0, 258.0)
		righe.append({testa = true, h = hp + 10, draw = func(px: float, py: float, cw: float) -> void: _anteprima3d(Rect2(px, py, cw, hp))})
	else:
		righe.append({h = 20.0, draw = func(px: float, py: float, _cw: float) -> void: t("Nel gioco lo vedi dall'alto, come qui sotto.", px, py + 4, "12px Rubik", MUTED, 0, 1)})
		righe.append({h = 162.0, draw = func(px: float, py: float, cw: float) -> void: _anteprima(px + cw / 2, py + 75)})
	righe.append({h = 70.0, draw = func(px: float, py: float, cw: float) -> void:
		t("Nome", px, py + 8, "700 13px Rubik", MUTED, 0, 1)
		var r := Rect2(px, py + 22, cw, 42)
		_campo(r, "nome", "Il tuo nome", 18)})
	var riga_chips := func(lab: String, opts: Array, get_: Callable, set_: Callable) -> Dictionary:
		var lines: Array = [[]]; var lw := 0.0; var maxw := w - 36 - 100
		for o in opts:
			var ow := tw(o[0], "700 12px Rubik") + 20
			if lw + ow > maxw and lines[-1].size(): lines.append([]); lw = 0
			lines[-1].append([o, ow]); lw += ow + 6
		return {h = lines.size() * 34.0 + 6, draw = func(px: float, py: float, _cw: float) -> void:
			t(lab, px, py + 15, "700 13px Rubik", MUTED, 0, 1)
			for li in lines.size():
				var cx := px + 100
				for it in lines[li]:
					var o: Array = it[0]; var r := Rect2(cx, py + li * 34, it[1], 30); var on: bool = str(get_.call()) == str(o[1])
					rr(r, 15, SUN if on else CELLA2, LINE); t(o[0], r.get_center().x, r.get_center().y, "700 12px Rubik", "#111" if on else FG, 1, 1)
					hit(r, func(_p) -> void: set_.call(o[1]); G.look_changed(G.player.look); G.sfx("tick"))
					cx += it[1] + 6}
	var riga_sw := func(lab: String, cols: Array, key: String) -> Dictionary:
		var per := floori((w - 36 - 100) / 36.0); var nl := ceili(float(cols.size()) / per)
		return {h = nl * 36.0 + 4, draw = func(px: float, py: float, _cw: float) -> void:
			t(lab, px, py + 16, "700 13px Rubik", MUTED, 0, 1)
			for i in cols.size():
				var c := Vector2(px + 100 + (i % per) * 36 + 15, py + (i / per) * 36 + 16); var on: bool = int(L.get(key, -1)) == i and not L.has(key + "Hex")
				x.fill_style = cols[i]; x.circle(c.x, c.y, 15)
				x.stroke_style = SUN if on else "rgba(255,255,255,.25)"; x.line_width = 2; x.begin_path(); x.arc(c.x, c.y, 14, 0, TAU); x.stroke()
				if on: x.line_width = 2; x.begin_path(); x.arc(c.x, c.y, 17, 0, TAU); x.stroke()
				hit(Rect2(c - Vector2(15, 15), Vector2(30, 30)), func(_p) -> void: L[key] = i; G.look_changed(L); G.sfx("tick"))}
	righe.append(riga_chips.call("Sesso", [["Uomo", "m"], ["Donna", "f"]], func(): return L.get("sex", "m"), func(v) -> void:
		L.sex = v
		if v == "f": L.beard = 0))
	righe.append(riga_sw.call("Pelle", G.SKINS, "skin"))
	righe.append(riga_chips.call("Altezza", [["1,60", 1.6], ["1,70", 1.7], ["1,80", 1.8], ["1,90", 1.9]], func(): return snappedf(float(L.get("h", 1.0)) * 1.72, .1),
		func(v) -> void: L.h = v / 1.72))
	righe.append(riga_chips.call("Corporatura", [["Magra", "magra"], ["Normale", "normale"], ["Robusta", "robusta"], ["Con pancia", "pancia"]], func(): return L.get("build", "normale"),
		func(v) -> void: L.build = v; L.width = {magra = .92, normale = 1.0, robusta = 1.08, pancia = 1.12}[v]))
	righe.append(riga_sw.call("Capelli", G.HAIRCOLS, "hair"))
	var stili: Array = []
	for i in G.HAIRSTYLES.size(): stili.append([G.HS_NOME[G.HAIRSTYLES[i]], i])
	righe.append(riga_chips.call("Taglio", stili, func(): return G.HAIRSTYLES.find(L.hs) if L.has("hs") else int(L.get("style", 1)), func(v) -> void: L.style = v; L.erase("hs")))
	righe.append(riga_chips.call("Barba", [["No", 0], ["Corta", "corta"], ["Curata", "curata"]], func(): return L.get("beard", 0) if L.get("beard") else 0, func(v) -> void: L.beard = v))
	righe.append(riga_chips.call("Occhiali", [["No", 0], ["Da vista", 1], ["Da sole", "sole"]], func(): return L.get("glasses", 0) if L.get("glasses") else 0, func(v) -> void: L.glasses = v))
	righe.append(riga_chips.call("Cappello", [["No", 0], ["Visiera", "visiera"], ["Lana", "lana"], ["Coppola", "coppola"]], func(): return L.get("cap", 0) if L.get("cap") else 0, func(v) -> void: L.cap = v))
	righe.append(riga_chips.call("Piercing", [["No", 0], ["Naso", "naso"], ["Setto", "setto"], ["Labbro", "labbro"]],
		func(): return "setto" if L.get("septum") else ("labbro" if L.get("lip") else ("naso" if L.get("nose") else 0)),
		func(v) -> void: L.nose = 1 if v is String and v == "naso" else 0; L.septum = 1 if v is String and v == "setto" else 0; L.lip = 1 if v is String and v == "labbro" else 0))
	righe.append(riga_chips.call("Sopra", [["Maglietta", "maglietta"], ["Canotta", "canotta"], ["Felpa", "felpa"], ["Giubbotto", "giubbotto"], ["Cappotto", "cappotto"]], func(): return L.get("top", "maglietta"), func(v) -> void: L.top = v))
	righe.append(riga_sw.call("Colore", G.CLOTHES, "shirt"))
	righe.append(riga_chips.call("Sotto", [["Jeans", "jeans"], ["Pantaloni", "pantaloni"], ["Cargo", "cargo"], ["Tuta", "tuta"], ["Gonna", "gonna"]],
		func(): return "gonna" if L.get("bottom") else L.get("sotto3d", "jeans"), func(v) -> void: L.bottom = "gonna" if v == "gonna" else 0; if v != "gonna": L.sotto3d = v))
	righe.append(riga_sw.call("Colore", G.PANTS, "pants"))
	righe.append(riga_chips.call("Scarpe", [["Ginnastica", "scarpe_ginnastica"], ["Eleganti", "scarpe_eleganti"], ["Scarponcini", "scarponcini"]], func(): return L.get("shoes", "scarpe_ginnastica"), func(v) -> void: L.shoes = v))
	if in3d: righe.append(riga_chips.call("Tatuaggi", [["No", 0], ["Manica", "manica"], ["Sparsi", "sparsi"], ["Tanti", "tanti"]], func(): return L.get("tat", 0) if L.get("tat") else 0, func(v) -> void: L.tat = v))
	righe.append({h = 58.0, fisso = true, draw = func(px: float, py: float, cw: float) -> void:  # sempre in fondo, fuori dallo scorrimento (G0.10)
		var bw := (cw - 10) / 2
		rr(Rect2(px, py + 8, bw, 43), 12, null, "rgba(255,255,255,.18)", 2); t("Casuale", px + bw / 2, py + 29, "800 17px Rubik", FG, 1, 1)
		hit(Rect2(px, py + 8, bw, 43), func(_p) -> void: G.creator_casuale(); G.sfx("tick"))
		bottone(Rect2(px + bw + 10, py + 8, bw, 43), "Inizia", func(_p) -> void: G.creator_start(nome_edit.text), true)})
	scheda("creatore", w, "Crea il personaggio", righe)
var _slider_rect := Rect2()
var _trascina: Callable = _slider  # cosa muove il dito dopo il tocco (slider o giro dell'anteprima 3D)
var ant3d: SubViewport
var _giro_x := 0.0
func _anteprima3d(r: Rect2) -> void:
	if not ant3d: ant3d = preload("res://scripts/Anteprima3D.gd").new(); add_child(ant3d)
	var sc := float(get_viewport().get_visible_rect().size.y) / H  # pixel veri per unità dell'HUD
	ant3d.size = Vector2i(int(r.size.x * sc), int(r.size.y * sc)); ant3d.usata = true
	rr(r, 14, CELLA, LINE)
	var d := r.grow(-2); var v := d.intersection(_clip) if _clip.has_area() else d  # l'immagine non passa dal ritaglio: si taglia a mano
	if v.has_area():
		var ts := Vector2(ant3d.size)
		x.draw_image_region(ant3d.get_texture(), (v.position.x - d.position.x) / d.size.x * ts.x, (v.position.y - d.position.y) / d.size.y * ts.y,
			v.size.x / d.size.x * ts.x, v.size.y / d.size.y * ts.y, v.position.x, v.position.y, v.size.x, v.size.y)
	t("trascina per girare", r.get_center().x, r.position.y + 13, "11px Rubik", "rgba(255,255,255,.8)", 1, 1)  # in alto: sotto lo coprivano i piedi
	hits.append([r, func(p) -> void: _giro_x = p.x; slider_drag = true; _trascina = func(q: Vector2) -> void: ant3d.giro += (q.x - _giro_x) * .02; _giro_x = q.x, SUBITO])
func _slider(p: Vector2) -> void:
	var v := clampf((p.x - _slider_rect.position.x) / maxf(1, _slider_rect.size.x), 0, 1)
	G.player.look.width = roundf(88 + v * 26) / 100.0; G.look_changed(G.player.look)
var pv_a := 0.0
func _anteprima(cx: float, cy: float) -> void:
	pv_a += get_process_delta_time() * 0.8
	var g := Ctx.radial(cx, cy, 10 / 2.0, cx, cy, 150 * .6 / 2 * 2)
	g.add_color_stop(0, "#3a3d33"); g.add_color_stop(1, "#1b1d17")
	x.fill_style = g; x.circle(cx, cy, 75); x.stroke_style = LINE; x.line_width = 2; x.begin_path(); x.arc(cx, cy, 74, 0, TAU); x.stroke()
	var pa := -PI / 2 + sin(pv_a) * 0.5
	x.save(); x.translate(cx, cy); x.scale(150 / 34.0, 150 / 34.0); x.rotate(pa)
	G.p_budget = maxi(G.p_budget, 2)
	G.draw_person(x, G.player.look, {walk = pv_a * 5, a = pa}); x.restore()
