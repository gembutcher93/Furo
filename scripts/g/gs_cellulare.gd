extends "res://scripts/g/gr_ritocchi.gd"
## 0.14.0 parte A: il cellulare (la schermata è in scripts/Cellulare.gd, colori, icone e testi in data/cellulare.json).
## Per le missioni: contatto(chi) · messaggio(chi, testo, risposte, id) · notifica(app, nome, testo) · evento({id, t, quando, dove, x}).
## Le risposte scelte e le iscrizioni arrivano a tel_risposta() e evento_iscritto(), da ridefinire nel modulo della missione.

var TEL: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cellulare.json"))
const TEL_VUOTO := {contatti = [], recenti = [], msg = {}, mov = [], eventi = []}
var tel: Dictionary = TEL_VUOTO.duplicate(true)  # sta nel salvataggio, campo "tel"
var tel_open := false
var tel_app := ""    # "" = schermata con le icone
var tel_arg := ""    # chi, in Messaggi
var tel_nota := ""   # avviso dentro il cellulare ("Esci per vedere la mappa")
var sospesa = null   # chiamata di missione rifiutata: {chi, nome, cb}

func ora_txt() -> String:  # l'ora del gioco è quella vera (la stessa regola di notte())
	var d := Time.get_datetime_dict_from_system(); return "%02d:%02d" % [d.hour, d.minute]
func silenzioso() -> bool: return bool(ls_get("furo_silenzioso", false))

# ------------------------------------------------------------------ salvataggio
func salva_extra(d: Dictionary) -> void: super(d); d.tel = tel.duplicate(true)
## solo il cellulare dentro il salvataggio che c'è già (a metà combattimento il resto non si tocca)
func tel_salva() -> void:
	var s = load_save()
	if s and started: s.tel = tel.duplicate(true); _ls_store()
func tel_carica(s: Dictionary) -> void:
	tel = TEL_VUOTO.duplicate(true); var v = s.get("tel")
	if v is Dictionary:
		for k in tel:
			if typeof(v.get(k)) == typeof(tel[k]): tel[k] = v[k].duplicate(true)
	else:  # salvataggio di prima della 0.14: in rubrica chi si è già conosciuto
		if int(s.get("m1", 0)) >= 1: contatto("gem")
		for q in TEL.secondarie: if sq_fatte.has(q.id): contatto(q.chi)
		if sq_fatte.has("vicky_visto"): contatto("vicky")
	sospesa = null; notif = null; notif_q.clear(); tel_open = false
func menu_continua() -> void:
	var s = load_save()
	if s: tel_carica(s)
	super()
func creator_start(nome: String) -> void: tel_carica({m1 = 0, tel = {}}); super(nome)
func esci_al_menu() -> void: tel_open = false; notif = null; notif_q.clear(); sospesa = null; super()

# ------------------------------------------------------------------ rubrica, chiamate
func contatto(chi: String) -> void:
	if TEL.rubrica.has(chi) and not tel.contatti.has(chi): tel.contatti.append(chi)
func say(lines: Array, done = null) -> void:  # chi ti parla finisce in rubrica
	for l in lines: contatto(l[0])
	super(lines, done)
func _recente(chi: String, k: String) -> void:  # k: fatta, ricevuta, persa
	tel.recenti.push_front({chi = chi, k = k, t = ora_txt(), l = 0 if k == "persa" else 1}); tel.recenti.resize(mini(tel.recenti.size(), 20)); tel_salva()
func _chi_e(nome: String) -> String:
	for k in SPEAKERS: if SPEAKERS[k].n == nome: return k
	return ""
func phone_call(who: String, on_answer: Callable) -> void: tel_chiudi(); super(who, on_answer)
func answer_call() -> void:
	if not call_open: return
	contatto(_chi_e(call_who)); _recente(_chi_e(call_who), "ricevuta"); super()
## rifiutata: resta tra le recenti e in Missioni con "Richiama", non si blocca niente
func rifiuta_call() -> void:
	if not call_open: return
	call_open = false; var chi := _chi_e(call_who); sospesa = {chi = chi, nome = call_who, cb = call_cb}; call_cb = null
	contatto(chi); _recente(chi, "persa"); sfx("tick"); notifica("telefono", call_who, "Chiamata persa: richiama quando vuoi")
func tel_chiama(chi: String) -> void:
	tel_chiudi(); _recente(chi, "fatta")
	if sospesa and sospesa.chi == chi: var cb = sospesa.cb; sospesa = null; cb.call(); return
	var R: Dictionary = TEL.rubrica.get(chi, {}); var ob: String = main_obj if main_obj != "" else (SIDE.text if SIDE else "")
	say([[chi, pick(R.obiettivo).replace("{obiettivo}", ob)] if R.has("obiettivo") and ob != "" else [chi, pick(R.get("risponde", ["Ciao {nome}!"]))]])

# ------------------------------------------------------------------ messaggi
## risposte: [{t = "testo del pulsante", id = "si"}]; id: se c'è già un messaggio con lo stesso id non si rimanda
func messaggio(chi: String, testo: String, risposte := [], id := "") -> void:
	var L: Array = tel.msg.get_or_add(chi, [])
	if id != "" and L.any(func(m) -> bool: return m.get("id", "") == id): return
	contatto(chi); var tx := testo.replace("{nome}", player.name)
	L.append({x = tx, t = ora_txt(), io = 0, l = 0, r = risposte.duplicate(true), id = id}); _taglia_msg(chi)
	notifica("messaggi", speaker_name(chi), tx, chi)
	tel_salva()
func _taglia_msg(chi: String) -> void:
	while tel.msg[chi].size() > 30: tel.msg[chi].pop_front()
	# l'ultima persona che ha scritto sta in cima all'elenco (l'ordine delle chiavi si salva col resto)
	var L: Array = tel.msg[chi]; tel.msg.erase(chi); tel.msg[chi] = L
func tel_rispondi(chi: String, m: Dictionary, r: Dictionary) -> void:
	m.r = []; tel.msg[chi].append({x = r.t, t = ora_txt(), io = 1, l = 1, r = [], id = ""}); _taglia_msg(chi); sfx("tick"); tel_salva()
	tel_risposta(chi, m.get("id", ""), r.get("id", ""))
func tel_risposta(_chi: String, _msg: String, _scelta: String) -> void: pass
func tel_letti(chi: String) -> void:
	var n := 0
	for m in tel.msg.get(chi, []): n += 1 - int(m.l); m.l = 1
	if n: tel_salva()
## cose non lette per app (pallini rossi); "" = tutte
func non_letti(app := "") -> int:
	var n := 0
	if app in ["", "messaggi"]:
		for L in tel.msg.values(): for m in L: n += 1 - int(m.l)
	if app in ["", "telefono"]: for r in tel.recenti: n += 1 - int(r.l)
	if app in ["", "eventi"]: for e in tel.eventi: n += 1 - int(e.get("l", 0))
	return n
func go_step(n: int) -> void:
	super(n)
	if n >= 1: sospesa = null
	var tx: String = TEL.messaggi_m1.get(str(n), "")
	if tx != "": messaggio("gem", tx, [], "m1_%d" % n)

# ------------------------------------------------------------------ eventi (tornei e campionati: per ora vuoto)
## e = {id, t, quando, dove, x}; con "iscrizione" = true c'è il pulsante per iscriversi
func evento(e: Dictionary) -> void:
	for i in tel.eventi.size():
		if tel.eventi[i].id == e.id: tel.eventi[i].merge(e, true); tel_salva(); return
	var n := e.duplicate(true); n.l = 0; n.iscritto = 0; tel.eventi.append(n); notifica("eventi", e.t, e.get("quando", "")); tel_salva()
func evento_togli(id: String) -> void: tel.eventi = tel.eventi.filter(func(e) -> bool: return e.id != id); tel_salva()
func evento_iscrivi(e: Dictionary) -> void: e.iscritto = 1 - int(e.iscritto); sfx("pick"); tel_salva(); evento_iscritto(e.id, bool(e.iscritto))
func evento_iscritto(_id: String, _si: bool) -> void: pass

# ------------------------------------------------------------------ soldi: ultimi 20 movimenti
func give_money(n: int, why := "") -> void:
	var prima := player.money; super(n, why); var d := player.money - prima
	if d: tel.mov.push_front({n = d, w = why if why != "" else ("Entrata" if d > 0 else "Spesa"), t = ora_txt()}); tel.mov.resize(mini(tel.mov.size(), 20))

# ------------------------------------------------------------------ missioni
func tel_missioni() -> Dictionary:
	var o := {ora = null, side = SIDE, aperte = [], fatte = []}
	for q in TEL.principale:
		if M1_step >= int(q.da) and M1_step <= int(q.a): o.ora = {t = q.t, x = main_obj}
		elif M1_step > int(q.a): o.fatte.append(q.t)
	for q in TEL.secondarie:
		if sq_fatte.has(q.id): o.fatte.append(q.t)
		elif sq_open() and not (QST and QST.id == q.id) and (not q.has("dopo") or sq_fatte.has(q.dopo)):
			var p = _dove(q); o.aperte.append({t = q.t, chi = q.chi, p = p, zona = district_at(p.x, p.y) if p else ""})
	return o
func _dove(q: Dictionary):
	for n in NPCS: if n.id == q.id: return {x = n.x * PXM, y = n.y * PXM}
	match q.chi:
		"rai": return {x = RAI_POS.x, y = RAI_POS.y}
		"manunta": return OSP_DOOR
		"vicky": return OSC.vicky
		"luciennn": return HANG.door
		"alessia":
			for p in POIS: if p.get("custom") == "pizzeria": return {x = p.x, y = p.y}
	return null
## "Segna sulla mappa": mappa grande centrata lì; se non c'è un obiettivo principale il punto diventa la meta (stella e freccia)
func segna(t: String, d: String, x: float, y: float) -> void:
	if INT: tel_nota = "Esci all'aperto per vedere la mappa"; sfx("hurt"); return
	if MISS.is_empty() or MISS[0].get("segno"): MISS.clear(); MISS.append({t = t, d = d, x = x, y = y, segno = 1})
	tel_chiudi(); toggle_big(); bv_reset = false; bv.cx = x; bv.cy = y; bv.s = bW / 8000; big_clamp(); big_info = t + "\n" + d
func story_update(dt: float) -> void:
	super(dt)
	if MISS.size() and MISS[0].get("segno") and Vector2(MISS[0].x - player.x, MISS[0].y - player.y).length() < 200: MISS.clear()

# ------------------------------------------------------------------ notifiche: una per volta, le altre in coda
var notif = null     # {app, n, x, arg, t}
var notif_q: Array = []
const NOTIF_S := 4.0
func notifica(app: String, nome: String, testo: String, arg := "") -> void:
	if tel_open and tel_app == app and (app != "messaggi" or tel_arg == arg): return  # lo stai già guardando
	notif_q.append({app = app, n = nome, x = testo, arg = arg, t = 0.0})
	if notif_q.size() > 12: notif_q.pop_front()
## dialoghi, inseguimenti, scontri e risse: le notifiche aspettano
func notifica_ferma() -> bool:
	return not started or menu_on() or dlg_open or call_open or msg_text != "" or fade_txt != "" or wanted > 0 or ed_on or big_open or bag_open or has_method("in_modo") and call("in_modo") or foes.any(func(f) -> bool: return f.state == "chase")
func tocca_notifica() -> void:
	var n = notif; notif = null
	if n: tel_apri(n.app, n.arg)
func dopo_render(dt: float) -> void:
	super(dt)
	if notif:
		notif.t += dt
		if notif.t > NOTIF_S: notif = null
		elif notifica_ferma(): notif.t = 0.0; notif_q.push_front(notif); notif = null
	elif notif_q.size() and not notifica_ferma():
		notif = notif_q.pop_front(); Input.vibrate_handheld(40); sfx("notifica")
## le scritte grandi che sono solo un'informazione diventano notifiche (elenco in cellulare.json, "avvisi")
func banner(t: String, sub := "", ms := 3200) -> void:
	var app: String = TEL.avvisi.get(t, TEL.avvisi.get(sub, ""))
	if app == "" or notif or notif_q.size() or notifica_ferma() or paused: super(t, sub, ms)
	else: notifica(app, t, sub)
func sfx(k: String) -> void:
	if k == "notifica":
		if not silenzioso(): tone(1175, .09, "sine", .1); dopo_timer(.1, func() -> void: tone(1568, .14, "sine", .08))
	elif k != "ring" or not silenzioso(): super(k)

# ------------------------------------------------------------------ aprire, tornare indietro, chiudere
func tel_apri(app := "", arg := "") -> void:
	if not started or menu_on() or dlg_open or call_open or big_open or bag_open or wheel_open or pause_open or ed_on or codes_open or bus_open or end_open != "" or msg_text != "" or fade_txt != "" or (paused and not tel_open): return
	tel_open = true; paused = true; tel_app = app; tel_arg = arg; tel_nota = ""; sfx("tick")
func tel_chiudi() -> void:
	if tel_open: tel_open = false; paused = false
func tel_indietro() -> void:
	tel_nota = ""; sfx("tick")
	if tel_arg != "": tel_arg = ""
	elif tel_app != "": tel_app = ""
	else: tel_chiudi()
func bag_apri() -> void:
	super()
	if not bag_open and tel_open: bag_open = true  # dall'app Zaino
func bag_close() -> void: super(); paused = tel_open
func tasto(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and started and not bag_open:
		var k: int = e.physical_keycode
		if tel_open:
			if k == KEY_T: tel_chiudi()
			elif k in [KEY_ESCAPE, KEY_BACKSPACE, KEY_P]: tel_indietro()
			return
		if k == KEY_T: tel_apri(); return
	super(e)
