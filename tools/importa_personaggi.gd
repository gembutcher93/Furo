extends SceneTree
## Importatore del Manichino FURO.
## Legge assets/personaggi/FURO-pacchetto (e FURO-disegni, che ha la precedenza file per file),
## rimpicciolisce pezzi e oggetti a PXM pixel per metro e li scrive in assets/personaggi/<nome>/ e assets/oggetti/.
## Il rig si copia così com'è (più "px_per_metro_pezzi"): scheletro e animazioni li monta scripts/Personaggio.gd.
##
## Uso (dalla cartella del progetto):
##   C:\Godot\Godot.exe --headless --path . --script res://tools/importa_personaggi.gd
##   C:\Godot\Godot.exe --headless --path . --import

const PXM := 128.0  # 3,2 volte la scala del gioco: resta nitido anche con lo zoom avanti
const BASE := "res://assets/personaggi/"
const PACCHETTO := BASE + "FURO-pacchetto/"
const DISEGNI := BASE + "FURO-disegni/"

func _init() -> void:
	var n := 0
	for nome in DirAccess.get_directories_at(PACCHETTO + "personaggi"):
		n += _personaggio(nome)
	n += _oggetti()
	print("Importati %d file. Ora lancia: Godot --headless --path . --import" % n)
	quit()

## prima FURO-disegni, poi FURO-pacchetto
func _scegli(rel: String) -> String:
	if FileAccess.file_exists(DISEGNI + rel):
		print("  disegno: ", rel)
		return DISEGNI + rel
	return PACCHETTO + rel if FileAccess.file_exists(PACCHETTO + rel) else ""

func _png(src: String, dst: String, fattore: float) -> bool:
	var img := Image.load_from_file(ProjectSettings.globalize_path(src))
	if img == null:
		push_error("Non riesco a leggere " + src)
		return false
	img.resize(maxi(1, roundi(img.get_width() * fattore)), maxi(1, roundi(img.get_height() * fattore)), Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dst.get_base_dir()))
	img.save_png(dst)
	return true

func _personaggio(nome: String) -> int:
	var rel := "personaggi/%s/%s_rig.json" % [nome, nome]
	var src := _scegli(rel)
	if src.is_empty():
		push_error("Manca " + rel)
		return 0
	var rig: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src))
	var f: float = PXM / float(rig.px_per_metro)
	var out := BASE + nome + "/"
	var n := 0
	for pezzo in rig.pezzi.tele_px:
		var p := _scegli("personaggi/%s/pezzi/%s_%s.png" % [nome, nome, pezzo])
		if p.is_empty():
			push_warning("Manca il pezzo %s di %s" % [pezzo, nome])
		elif _png(p, out + "%s_%s.png" % [nome, pezzo], f):
			n += 1
	rig["px_per_metro_pezzi"] = PXM
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	FileAccess.open(out + nome + "_rig.json", FileAccess.WRITE).store_string(JSON.stringify(rig, " "))
	print("%s: %d pezzi" % [nome, n])
	return n + 1

func _oggetti() -> int:
	var src := _scegli("oggetti/oggetti.json")
	if src.is_empty():
		return 0
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src))
	var f: float = PXM / float(info.px_per_metro)
	var n := 0
	for k in info.oggetti:
		var p := _scegli("oggetti/%s.png" % k)
		if not p.is_empty() and _png(p, "res://assets/oggetti/%s.png" % k, f):
			n += 1
	info.px_per_metro = PXM
	FileAccess.open("res://assets/oggetti/oggetti.json", FileAccess.WRITE).store_string(JSON.stringify(info, " "))
	print("oggetti: %d" % n)
	return n + 1
