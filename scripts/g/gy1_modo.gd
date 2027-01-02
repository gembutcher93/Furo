extends "res://scripts/g/gy_armi.gd"
## 0.16.0: base comune delle modalità che si giocano "a parte" (caccia, torneo; poi pallavolo e calcetto). Una modalità mette da parte le cose
## del giocatore (modo_mette), sgombra quello che c'è attorno (modo_sgombra), e alla fine o se si interrompe rimette tutto (modo_rimette,
## modo_posto). Finché in_modo() è vero non si scrive il salvataggio: se il gioco si chiude si riparte da prima di cominciare.
## Chi aggiunge una modalità ridefinisce in_modo() e modo_annulla() con super().

func in_modo() -> bool: return false
## interrompe qualunque modalità senza paga né perdite (menu, prove, caricamento)
func modo_annulla() -> void: pass
func modo_mette() -> Dictionary:
	return {I = INT, out = int_return, x = player.x, y = player.y, a = player.a, lv = player.lv, br = player.br, hp = player.hp, money = player.money, weapon = player.weapon, obj = main_obj, miss = MISS.duplicate(),
		inv = player.inv.duplicate(true), carico = (player.x_.get("carico", {}) as Dictionary).duplicate()}
func modo_sgombra() -> void:
	rissa_fine(); _rimetti_int(); INT = null; player.in_car = null; player.salto = null; player.pausa = 0.0; player.z = 0.0; player.lv = -1; player.br = null; player.hp = 100.0; player.x_.erase("sedia"); mira = null
	animals.clear(); cani.clear(); foes.clear(); cc.clear(); spari.clear(); peds.clear()
	for c: E in cars.duplicate(): if c.ai != "": cars.erase(c)  # le parcheggiate restano (ripari), il traffico no
func modo_rimette(T: Dictionary) -> void:
	player.inv = T.inv; player.x_.carico = T.carico; player.x_.ric = 0.0; player.weapon = T.weapon; player.money = T.money; mira = null; main_obj = T.obj; MISS.assign(T.miss)
func modo_posto(T: Dictionary) -> void:
	animals.clear(); cani.clear(); spari.clear(); player.salto = null; player.z = 0.0; player.lv = -1; player.br = null
	if T.I: enter_interior(T.I, T.out)
	player.x = T.x; player.y = T.y; player.a = T.a; player.hp = T.hp; cam_x = player.x; cam_y = player.y
	if not INT: player.lv = T.lv; player.br = T.br
	if c3d: c3d.azzera_camera()
func write_save() -> bool: return true if in_modo() else super()
func crime(n := 1) -> void: if not in_modo(): super(n)
func in_paese(x: float, y: float) -> bool: return not in_modo() and super(x, y)
func esci_al_menu() -> void: modo_annulla(); super()
