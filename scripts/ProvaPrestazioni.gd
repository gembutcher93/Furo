## "Prova prestazioni" dal pannello di debug (G0.12, rifatta nella 0.13.3). Prima piazza Garibaldi in vista Inclinata con un pezzo spento
## alla volta (6 s a caso: dice cosa pesa), poi le tappe di sempre (12 s). Per ogni voce: fps, CPU per sezione, GPU (schermo + suolo),
## triangoli e draw call davvero disegnati (ombre a parte), i 10 fotogrammi peggiori con cosa è successo, e se il limite è la CPU o la GPU.
## Il rapporto intero va in user://prova-prestazioni.txt e negli appunti con "Condividi rapporto"; sullo schermo c'è quello corto.
## Dal PC: DebugShot --prova (tutto) o --prova=breve (sei tappe da 4 s, per le misure prima e dopo: tools/misura.sh).
extends Node

const PIAZZA := [30342, 25262]
const CASI := [["normale", ""], ["senza ombre", "ombre"], ["suolo 2D fermo", "suolo"], ["risoluzione 3D 50%", "scala"], ["senza alberi", "alberi"],
	["senza personaggi 3D", "pers"], ["logica ferma", "logica"], ["HUD spento", "hud"], ["audio spento", "audio"],
	["città 3D nascosta", "citta"], ["solo sfondo vuoto", "vuoto"]]  # 0.13.4: quanto costa la GPU quando non c'è quasi niente da disegnare
const CASI_PC := [["senza bagliore", "bagliore"], ["senza contorno", "contorno"], ["senza nebbia", "nebbia"], ["senza palazzi", "palazzi"]]  # --prova=casi
const GIRO := [
	{n = "Piazza Garibaldi a piedi", at = PIAZZA},
	{n = "Cantaro a piedi", at = [30205, 25300]},
	{n = "San Sebastiano a piedi", at = [30387, 25040]},
	{n = "In auto (centro)", at = [30330, 25260], auto = true},
	{n = "Piazza, Inclinata", at = PIAZZA, vista = 2},
	{n = "In auto, Inclinata", at = [30330, 25260], auto = true, vista = 2},
	{n = "Rissa con 10 persone", at = PIAZZA, rissa = 10},
	{n = "Dentro il bar Taras", poi = "Taras"},
	{n = "Dentro un supermercato", poi = "Mereu"},
	{n = "Dentro l'ospedale", ospedale = true}]
const BREVE := [
	{n = "Piazza, Dall'alto", at = PIAZZA},
	{n = "Piazza, Media", at = PIAZZA, vista = 1},
	{n = "Piazza, Inclinata", at = PIAZZA, vista = 2},
	{n = "Auto, Dall'alto", at = [30330, 25260], auto = true},
	{n = "Auto, Inclinata", at = [30330, 25260], auto = true, vista = 2},
	{n = "Bar Taras", poi = "Taras", vista = 2}]
const COST := "Prestazioni costanti: "
const RIPETE := "Inclinata: normale (ripetuta alla fine)"
const FILE := "user://prova-prestazioni.txt"

var TAPPE: Array = []
var parte := ""  # --parte=k/n (DebugShot): solo una tappa ogni n, per fare più finestre insieme
var solo_casi := false
var attiva := false
var _num := RegEx.create_from_string("[0-9]+([.][0-9]+)?( ms)?")
var rapporto := ""  # intero, per gli appunti
var corto := ""     # una riga per tappa, per lo schermo
var mostra := true
var i := -1
var t := 0.0
var c: Dictionary = {}  # misure della tappa in corso
var _vista0 := -1
var _pp0 := {}
var _peggiori: Array = []  # [ms, tappa, cosa è successo]
var _esiti: Array = []     # [nome, cpu, gpu, fps]
var _rid: Array = []       # viewport misurati: schermo e suolo
var _hud0 := true
var _batt0 := ""
var _cull := 0
var _schermo := 16.7       # ms tra un fotogramma e l'altro se lo schermo (o il limite scelto) sta al passo
var _scatti := 0           # fotogrammi oltre 25 ms
var _cause := {}           # causa -> quanti

func durata() -> int:
	var s := 0.0
	for T in _tappe(false): s += T.s
	return int(s)
func _tappe(breve: bool) -> Array:
	var out: Array = []
	if breve:
		for T in BREVE: out.append(T.merged({s = 4.0, a = 1.2}))
		return out
	for k in CASI + (CASI_PC if solo_casi else []): out.append({n = "Inclinata: " + k[0], at = PIAZZA, vista = 2, senza = k[1], s = 4.0 if solo_casi else 6.0, a = 1.5})
	if solo_casi: return out
	for T in GIRO: out.append(T.merged({s = 12.0, a = 3.0}))
	for k in 4: out.append({n = COST + ("no" if k % 2 == 0 else "sì") + " (%d)" % (k / 2 + 1), at = PIAZZA, vista = 2, costanti = k % 2 == 1, s = 10.0, a = 2.5})  # 0.14.3: con e senza, due volte
	out.append({n = RIPETE, at = PIAZZA, vista = 2, senza = "", s = 6.0, a = 1.5})  # 0.14.2: la prima di nuovo, a telefono caldo
	return out

## 0.13.7: chiude le schermate che coprono o fermano la partita (una volta le tappe si erano misurate con la mappa grande aperta)
func _chiudi_schermate() -> void:
	var h := get_parent()
	if G.ed_on: h.ed.chiudi()
	if G.big_open: G.toggle_big()
	if G.pause_open: G.set_pause(false)
	h.impost_open = false; h.scelta_open = false; h.tl_open = false; G.help_open = false
	if G.bag_open: G.bag_close()
	if G.wheel_open: G.wheel_close()
	if G.codes_open: G.close_codes()
	if G.bus_open != null: G.close_bus()
	if G.lift_open: G.close_lift()
	if G.end_open: G.close_end()
	if G.cv_paused: G.cv_close()
## durante la prova i tocchi e i tasti non arrivano al gioco: funziona solo Ferma
func r_ferma() -> Rect2: var h := get_parent(); return Rect2(h.W / 2 - 75, h.ins.y + 70, 150, 46)
func _input(e: InputEvent) -> void:
	if not attiva: return
	if (e is InputEventScreenTouch or (e is InputEventMouseButton and not get_parent().touch)) and e.pressed and r_ferma().has_point(get_parent().get_global_transform_with_canvas().affine_inverse() * e.position): ferma()
	get_viewport().set_input_as_handled()
func ferma() -> void:
	rapporto += "Prova fermata alla tappa %d di %d (%s)\n" % [i + 1, TAPPE.size(), TAPPE[i].n]; corto += "Prova fermata alla tappa %d di %d\n" % [i + 1, TAPPE.size()]
	TAPPE.resize(i + 1); _prossima()

func avvia(breve := false) -> void:
	if attiva or not G.started: return
	if G.dlg_open or G.call_open: G.banner("Prova prestazioni", "Prima finisci il dialogo o la chiamata", 2500); return
	TAPPE = _tappe(breve)
	if parte != "": var kn := parte.split("/"); var tutte := TAPPE; TAPPE = range(int(kn[0]), tutte.size(), int(kn[1])).map(func(j) -> Dictionary: return tutte[j])
	G.prove.prova = true  # Citta3D: risoluzione 3D ferma a quella della qualità scelta
	attiva = true; mostra = true; rapporto = ""; corto = ""; i = -1; _vista0 = -1; _peggiori = []; _esiti = []
	_rid = [get_viewport().get_viewport_rid()]
	if G.c3d: G.c3d.misura_suolo(true); _cull = G.c3d.cam.cull_mask
	_cause = {}; _scatti = 0; _schermo = 1000.0 / minf(maxf(30.0, DisplayServer.screen_get_refresh_rate()), Engine.max_fps if Engine.max_fps > 0 else 999)
	RenderingServer.viewport_set_measure_render_time(_rid[0], true)
	_batt0 = batteria()
	_prossima()

## spegne (o riaccende) un pezzo del gioco; G.prove lo leggono Main, Hud, Suono e Citta3D
func _senza(k: String, via: bool) -> void:
	if k == "": return
	if via: G.prove[k] = true
	else: G.prove.erase(k)
	if not G.c3d: return
	if TAPPE[i].has("senza"): G.c3d._scala(G.c3d.Q.scala)  # i casi si confrontano a parità di risoluzione
	match k:
		"ombre": G.c3d.sole.shadow_enabled = not via and G.c3d.Q.ombre
		"scala": get_viewport().scaling_3d_scale = 0.5 if via else float(G.c3d.scala3d)
		"citta": G.c3d.cam.cull_mask = 0 if via else _cull; G.c3d.sole.shadow_enabled = not via and G.c3d.Q.ombre
		"vuoto":  # né 3D, né suolo, né HUD, né logica
			get_viewport().disable_3d = via; get_parent().modulate.a = 0.0 if via else 1.0; G.c3d.visible = not via
			for k2 in ["suolo", "hud", "logica"]:
				if via: G.prove[k2] = true
				else: G.prove.erase(k2)
		"bagliore": G.c3d.env.glow_enabled = not via
		"contorno": G.c3d.contorno(not via)
		"nebbia": G.c3d.env.fog_enabled = not via
		"palazzi":
			for b in G.c3d.blocchi.values(): b.n.visible = not via
		"alberi": G.c3d.alb_prova = "nessuno" if via else ""; G.c3d.alberi_visibili()

func _prossima() -> void:
	if i >= 0: _senza(TAPPE[i].get("senza", ""), false)
	i += 1; t = 0.0
	c = {n = 0, dt = 0.0, peg = 0.0, up = 0.0, re = 0.0, hud = 0.0, gpu = 0.0, gpus = 0.0, cpu = 0.0, dc = 0.0, tri = 0.0, dco = 0.0, trio = 0.0, pers = 0.0, tipi = {}, oltre = 0, tardi = 0, ferma = 0}
	_chiudi_schermate()
	G.rissa_fine(); G.tel_chiudi(); G.verbale = {}
	if G.INT: G.exit_interior()
	if G.player.in_car: G.player.in_car = null
	if G.c3d and _vista0 >= 0: G.c3d.vista_i = _vista0  # G0.13: ogni tappa con la sua vista, poi quella scelta
	if i >= TAPPE.size(): _fine(); return
	var T: Dictionary = TAPPE[i]
	if G.c3d:
		if _vista0 < 0: _vista0 = G.c3d.vista_i
		G.c3d.vista_i = int(T.get("vista", 0))
	if T.has("at"):
		var p := Vector2(T.at[0] * G.PXM, T.at[1] * G.PXM)
		if not G.free_circle(p.x, p.y, 7): p = G.debug_libero(p.x, p.y)
		G.player.x = p.x; G.player.y = p.y
		if T.get("auto"):
			var car = G.make_car(p.x, p.y, 0.0, "", "#e8c13a"); G.cars.append(car); G.player.in_car = car
	elif T.has("poi"):
		for q in G.POIS:
			if q.get("n", "") == T.poi:
				q.door = G.door_of(q); G.player.x = q.x; G.player.y = q.y; G.enter_door({kind = "poi", p = q}); break
	elif T.get("ospedale"):
		G.enter_interior(G.H0, {x = G.OSP_DOOR.x, y = G.OSP_DOOR.y + 30})
	G.cam_x = G.player.x; G.cam_y = G.player.y
	if T.has("rissa"): G.rissa_prova(T.rissa)
	G.costanti(T.get("costanti", bool(G.ls_get("furo_costanti", false))))  # le altre tappe con la scelta di Gem
	_senza(T.get("senza", ""), true)

func _process(dt: float) -> void:
	if not attiva: return
	if not G.started: return
	if not G.puo_aggiornare(): _chiudi_schermate()
	t += dt
	var T: Dictionary = TAPPE[i]
	G.player.hp = 100.0; G.wanted = 0
	# a piedi un giro lento in tondo, in auto avanti e ogni 3 s si gira
	var a := t * (0.9 if T.get("auto") else 0.6)
	G.joy_x = cos(a); G.joy_y = sin(a); G.joy_mag = 0.55 if not T.get("auto") else 1.0
	if t > T.a:
		if c.n == 0: _pp0 = G.pp.duplicate()
		var ms := dt * 1000.0
		if not G.puo_aggiornare() and not G.prove.has("logica"): c.ferma += 1
		c.n += 1; c.dt += ms; c.peg = maxf(c.peg, ms)
		if ms > 33.4: c.oltre += 1
		if ms > _schermo * 1.5: c.tardi += 1
		if ms > 25.0 and not (Engine.max_fps > 0 and Engine.max_fps <= 40):
			_scatti += 1
			var visti := {}
			visti[G.colpevole(ms)] = 1
			for e in G.eventi_prima: visti["(" + _num.sub(e, "", true).strip_edges() + ")"] = 1
			for k in visti: _cause[k] = _cause.get(k, 0) + 1
		if _peggiori.size() < 10 or ms > _peggiori[-1][0]:
			_peggiori.append([ms, T.n, G.perche(ms)])
			_peggiori.sort_custom(func(x, y) -> bool: return x[0] > y[0]); _peggiori.resize(mini(10, _peggiori.size()))
		c.up += G.ultimo_us.x / 1000.0; c.re += G.ultimo_us.y / 1000.0; c.hud += get_parent().hud_us / 1000.0
		var g: float = RenderingServer.viewport_get_measured_render_time_gpu(_rid[0])
		c.cpu += RenderingServer.viewport_get_measured_render_time_cpu(_rid[0])
		if G.c3d and G.c3d.attiva and not G.prove.has("suolo"):
			for r: RID in G.c3d.rid_suolo():
				var gs: float = RenderingServer.viewport_get_measured_render_time_gpu(r)
				c.gpus += gs; g += gs; c.cpu += RenderingServer.viewport_get_measured_render_time_cpu(r)
		c.gpu += g
		for k in [[RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, "dc", "tri"], [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, "dco", "trio"]]:
			c[k[1]] += RenderingServer.viewport_get_render_info(_rid[0], k[0], RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			c[k[2]] += RenderingServer.viewport_get_render_info(_rid[0], k[0], RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		if G.c3d and G.c3d.attiva: c.pers += G.c3d.n_pers; c.scala = c.get("scala", 0.0) + get_viewport().scaling_3d_scale
	if t >= T.s:
		if T.get("costanti"): _hint = [G.PRES.hint + (" (%d fotogrammi detti)" % G.PRES.riportati if G.PRES.sessione else ""), G.PRES.sost]
		if G.c3d and G.c3d.attiva: c.tipi = G.c3d.disegnati()  # fuori dalla misura: guarda ogni mesh
		_scrivi_tappa(); _prossima()

func _scrivi_tappa() -> void:
	var n := maxf(1.0, c.n)
	var med: float = c.dt / n
	var sez := {}
	for k in G.pp: sez[k] = (G.pp[k] - _pp0.get(k, 0)) / 1000.0 / n
	var cpu: float = (c.up + c.re + c.hud + c.cpu) / n + sez.get("c3d", 0.0) + sez.get("audio", 0.0)
	_esiti.append([TAPPE[i].n, cpu, c.gpu / n, 1000.0 / maxf(.1, med), TAPPE[i].has("senza"), (c.tri + c.trio) / n / 1000.0, termico()])
	var s := "%s\n  fps %.0f medio, %.0f minimo (fotogramma medio %.1f ms, peggiore %.1f ms, %d oltre 33 ms, %.1f%% in ritardo sullo schermo)\n" % [TAPPE[i].n, 1000.0 / maxf(.1, med), 1000.0 / maxf(.1, c.peg), med, c.peg, c.oltre, 100.0 * c.tardi / n]
	s += "  CPU %.1f ms: logica %.2f, mondo %.2f, HUD %.2f, città 3D %.2f, audio %.2f, motore %.2f · GPU %.1f ms (suolo %.1f)\n" % [cpu, c.up / n, c.re / n, c.hud / n, sez.get("c3d", 0.0), sez.get("audio", 0.0), c.cpu / n, c.gpu / n, c.gpus / n]
	var ks := sez.keys().filter(func(k) -> bool: return not k in ["c3d", "audio", "hud"] and sez[k] >= 0.05)
	ks.sort_custom(func(x, y) -> bool: return sez[x] > sez[y])
	s += "  sezioni: %s\n" % ", ".join(ks.map(func(k) -> String: return "%s %.2f" % [k, sez[k]]))
	s += "  disegnati: %.0f mila triangoli, %.0f draw call · ombre: %.0f mila, %.0f · %.1f personaggi 3D · risoluzione 3D %.0f%%\n" % [c.tri / n / 1000.0, c.dc / n, c.trio / n / 1000.0, c.dco / n, c.pers / n, c.get("scala", 0.0) / n * 100.0]
	if not (c.tipi as Dictionary).is_empty():
		s += "  in vista per tipo (mila triangoli / mesh): %s\n" % ", ".join(c.tipi.keys().map(func(k) -> String: return "%s %.1f / %d" % [k, c.tipi[k][0] / 1000.0, c.tipi[k][1]]))
	if c.ferma > n * .02:  # numeri da non confrontare
		s += "  ATTENZIONE: logica ferma nel %.0f%% dei fotogrammi (%s): la tappa non vale\n" % [100.0 * c.ferma / n, "dialogo" if G.dlg_open else ("chiamata" if G.call_open else "gioco in pausa")]
		corto += "LOGICA FERMA · "
	rapporto += s
	corto += "%s: %.0f fps (min %.0f, %.0f%% in ritardo) · CPU %.1f · GPU %.1f · %.0fk tri\n" % [TAPPE[i].n, 1000.0 / maxf(.1, med), 1000.0 / maxf(.1, c.peg), 100.0 * c.tardi / n, cpu, c.gpu / n, (c.tri + c.trio) / n / 1000.0]

## "limite: CPU" o "limite: GPU", sulla tappa normale in Inclinata (nella prova breve la prima Inclinata)
func limite() -> String:
	for e in _esiti:
		if e[0] == "Inclinata: normale" or e[0] == "Piazza, Inclinata":
			# 0.13.3.1: fermo a 30 con CPU e GPU che starebbero nei 16,7 ms: è Android che tiene il ritmo, non il gioco
			if Engine.max_fps > 30 and absf(1000.0 / e[3] - 33.3) < 1.5 and maxf(e[1], e[2]) < 16.7:
				return "limite: ritmo dei fotogrammi (fermo a 33,3 ms; CPU %.1f ms, GPU %.1f ms su 16,7)" % [e[1], e[2]]
			if maxf(e[1], e[2]) < 14.0: return "limite: nessuno dei due (CPU %.1f ms, GPU %.1f ms su 16,7)" % [e[1], e[2]]
			return "limite: %s (CPU %.1f ms, GPU %.1f ms su 16,7)" % ["CPU" if e[1] > e[2] else "GPU", e[1], e[2]]
	return "limite: non misurato"

## 0.14.2: la stessa tappa all'inizio e alla fine: se CPU e GPU salgono insieme a parità di triangoli, è il telefono che rallenta i processori
func confronto() -> String:
	var a = null; var b = null
	for e in _esiti:
		if e[0] == "Inclinata: normale": a = e
		elif e[0] == RIPETE: b = e
	if a == null or b == null: return ""
	var p := func(k: int) -> String: return "%+.0f%%" % (100.0 * (b[k] - a[k]) / a[k]) if a[k] > .05 else "-"
	return "Inclinata: normale, prima e alla fine: fps %.0f e %.0f · CPU %.1f e %.1f ms (%s) · GPU %.1f e %.1f ms (%s) · %.0f e %.0f mila triangoli · temperatura %s e %s\n" % [a[3], b[3], a[1], b[1], p.call(1), a[2], b[2], p.call(2), a[5], b[5], a[6], b[6]]
## 0.14.3: la stessa scena con e senza Prestazioni costanti (no, sì, no, sì: così il telefono che si scalda pesa su tutte e due)
func costanza() -> String:
	var L := [[], []]
	for e in _esiti: if str(e[0]).begins_with(COST): L[1 if "sì" in e[0] else 0].append(e)
	if L[0].size() < 2 or L[1].size() < 2: return ""
	var m := func(l: Array, k: int) -> float: return l.reduce(func(a: float, e) -> float: return a + e[k], 0.0) / l.size()
	var a: float = m.call(L[0], 3); var b: float = m.call(L[1], 3)
	var s := "Prestazioni costanti, media di due giri: senza %.1f fps (CPU %.1f, GPU %.1f ms) · con %.1f fps (CPU %.1f, GPU %.1f ms)" % [a, m.call(L[0], 1), m.call(L[0], 2), b, m.call(L[1], 1), m.call(L[1], 2)]
	# conta solo se i due giri dicono la stessa cosa e la differenza supera 2 fps
	var su: bool = L[1][0][3] > L[0][0][3] + 2 and L[1][1][3] > L[0][1][3] + 2
	return s + "\n  sessione di Android: %s · modalità sostenuta: %s · %s\n" % [_hint[0], _hint[1], "AIUTA: conviene accenderla" if su else "nessun aiuto chiaro: meglio spenta"]
var _hint := ["-", "-"]
## carica della batteria, senza permessi (BatteryManager)
static func batteria() -> String:
	if not Engine.has_singleton("AndroidRuntime"): return "non disponibile"
	var app = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	var bm = app.getSystemService("batterymanager") if app else null
	if bm == null: return "non disponibile"
	var pc = bm.getIntProperty(4); var ca = bm.isCharging()
	return "%d%%%s" % [int(pc) if pc != null else -1, ", in carica" if ca else ", non in carica"]

## stato termico di Android 10+ (0 normale … 6 spegnimento); altrove non c'è
static func termico() -> String:
	if not Engine.has_singleton("AndroidRuntime"): return "non disponibile"
	var app = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	var pm = app.getSystemService("power") if app else null
	if pm == null: return "non disponibile"
	var st = pm.getCurrentThermalStatus()
	return ["normale", "tiepido", "caldo (limita poco)", "molto caldo (limita)", "critico", "emergenza", "spegnimento"][clampi(int(st), 0, 6)] if st != null else "non disponibile"

## in Godot 4.7.2 i valori 0 e 2 fanno il contrario del nome (vedi CLAUDE.md)
static func swappy() -> String:
	var k := "display/window/frame_pacing/android/"
	if not ProjectSettings.get_setting(k + "enable_frame_pacing", true): return "Swappy spento"
	var m := int(ProjectSettings.get_setting(k + "swappy_mode", 2))
	return "Swappy modalità %d (fps automatici %s)" % [m, "spenti" if m == 2 else "accesi"]

func _fine() -> void:
	attiva = false; G.prove.erase("prova"); G.limite_fps()
	G.joy_x = 0; G.joy_y = 0; G.joy_mag = 0
	for r in _rid: RenderingServer.viewport_set_measure_render_time(r, false)
	if get_parent().dbg_on: RenderingServer.viewport_set_measure_render_time(_rid[0], true)
	var vs := get_viewport().get_visible_rect().size; var ws := DisplayServer.window_get_size()
	var q := ["bassa", "media", "alta"]
	var testa := "FURO %s (%s) · %s\n" % [Furo.VERSIONE, "debug" if OS.is_debug_build() else "release", Time.get_datetime_string_from_system(false, true)]
	testa += "%s · %s · %s\n" % [OS.get_model_name(), RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()]
	testa += "schermo %dx%d a %.0f Hz · città 3D %s · qualità 3D %s · temperatura: %s\n" % [ws.x, ws.y, DisplayServer.screen_get_refresh_rate(), ["spenta", "giorno", "tramonto"][clampi(G.citta3d, 0, 2)],
		q[clampi(G.c3d.qualita, 0, 2)] if G.c3d and G.c3d.attiva else "-", termico()]
	testa += "limite scelto %d fps · %s · risoluzione 3D automatica %s (ferma durante la prova)\n" % [Engine.max_fps, swappy(), "accesa" if G.ls_get("furo_ris3d", true) else "spenta"]
	testa += "risparmio energetico: %s · Prestazioni costanti %s\n" % [G.PRES.risparmio(), "accese" if G.ls_get("furo_costanti", false) else "spente"]
	testa += "batteria: %s all'inizio, %s alla fine\n" % [_batt0, batteria()]
	var conf := confronto()
	conf += costanza()
	var peg := "Fotogrammi peggiori:\n"
	for p in _peggiori: peg += "  %.0f ms · %s · %s\n" % [p[0], p[1], p[2]]
	var ks := _cause.keys(); ks.sort_custom(func(x, y) -> bool: return _cause[x] > _cause[y])
	peg += "Oltre 25 ms: %d fotogrammi (%s)\n" % [_scatti, ", ".join(ks.map(func(k) -> String: return "%s %d" % [k, _cause[k]]))]
	rapporto = testa + "vista %dx%d\n\n" % [vs.x, vs.y] + rapporto + "\n" + conf + peg + limite() + "\n"
	corto = testa + corto + conf + peg + limite()
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f: f.store_string(rapporto)
	print(rapporto)
	G.banner("Prova finita", "Rapporto pronto: tocca Condividi rapporto", 2500)

func condividi() -> void:
	DisplayServer.clipboard_set(rapporto)
	G.banner("Rapporto copiato", "Incollalo in una chat o in una mail", 2500)
