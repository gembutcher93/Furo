extends Node
## Costanti del progetto e font (Rubik e Bungee come nella web app).

const VERSIONE := "0.13.3 prova 1"
const GIOCO := "FURO"
const CAPITOLO := "Othieri"
## Il rig a pezzi del Manichino (G0) resta nel progetto ma spento: si riaccende quando ci sono i disegni di Gem.
const USA_RIG_MANICHINO := false
## ombreggiatura dei rilievi (G0.7): 1 = come esce da tools/quote.py, 0 = niente. Si spegne anche nelle Impostazioni.
const OMBRE_INTENSITA := 1.0
const OMBRE_MAPPA := 0.55  # minimappa e mappa grande: più tenue
## città 3D di prova (G0.8): inclinazione della camera dalla verticale e campo visivo sul lato corto dello schermo, in gradi
const C3D_INCL := 14.0
const C3D_FOV := 30.0

## G0.12: partita da riprendere dopo Main.ricarica() (resta qui: Furo non si azzera)
var ripresa := {}
var _rubik: FontFile
var _bungee: FontFile
var _var := {}

func _ensure() -> void:
	if _rubik: return
	_rubik = load("res://assets/fonts/Rubik.ttf")
	_bungee = load("res://assets/fonts/Bungee.ttf")
	# emoji e simboli (🎒 ✊ 📦 ★): font di sistema come fa il browser
	var emo := SystemFont.new()
	emo.font_names = PackedStringArray(["Noto Color Emoji", "Segoe UI Emoji", "Apple Color Emoji", "Segoe UI Symbol", "Noto Sans Symbols 2", "DejaVu Sans"])
	_rubik.fallbacks = [emo]
	_bungee.fallbacks = [_rubik]

func font_rubik(peso := 400) -> Font:
	_ensure()
	var f: FontVariation = _var.get(peso)
	if f == null:
		f = FontVariation.new()
		f.base_font = _rubik
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): peso}
		_var[peso] = f
	return f

func font_bungee() -> Font:
	_ensure()
	return _bungee
