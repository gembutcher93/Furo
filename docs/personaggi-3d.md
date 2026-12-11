# Personaggi 3D (G0.9)

Fatti tutti in Blender 5.2 da uno script, **senza Meshy** e senza modelli scaricati.

## Come si rifanno

```
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -P tools/genera_personaggi.py
python tools/texture_personaggi.py          # stampa della maglia e tatuaggi di GemButcher
C:\Godot\Godot.exe --headless --path . --import
```
Escono `assets/personaggi/uomo.glb` (1,75 m) e `donna.glb` (1,65 m): corpo da 1900–2000 triangoli, scheletro di 23 ossa con i nomi di Mixamo (`mixamorig:Hips`… in Godot `mixamorig_Hips`), quindi le animazioni di Mixamo si possono provare più avanti senza rifare niente.

## Pezzi

Ogni pezzo è una mesh dello stesso scheletro, accesa o spenta dalla ricetta:

- corpo
- capelli: `capelli_rasati` (corti coi lati rasati), `capelli_lunghi`, `capelli_coda`, `capelli_ricci`; calvo = nessuno
- barba: `barba_corta`, `barba_lunga`
- cappello: `cappello_coppola`, `cappello_visiera`, `cappello_lana`
- occhiali: `occhiali_vista`, `occhiali_sole`; `dilatatori`
- sopra: `maglietta`, `maglia_calcio` (scollo a V), `felpa`, `camicia`, `giubbotto`, `canotta`
- sotto: `pantaloni`, `cargo`, `gonna`, `tuta`; `calzini_alti`
- scarpe: `scarpe_ginnastica`, `scarpe_stivali`, `scarpe_eleganti`

Niente marchi: sulle scarpe e sulle maglie non c'è nessun logo.

## Colori, stampa e tatuaggi

Il colore del vertice dice il **posto** nella tavolozza (R = posto/16): pelle, capelli, maglia1, maglia2, pantaloni, scarpe, suola, accessori, calzini, cappello… Lo shader `shaders/personaggio.gdshader` (luce a gradini) prende il colore da `tav[16]`, quindi una ricetta cambia tutti i colori senza nuove texture. Dove G > 0,5 va la **stampa** (texture sul petto), sulla pelle i **tatuaggi** (texture con alfa). Coordinate: u = 0,5 + x, v = altezza/1,8.

`shaders/personaggio_contorno.gdshader`: contorno fumetto (spinge i vertici lungo la normale, spessore costante in pixel). Impostazioni → Grafica → "Contorno fumetto" (`furo_contorno`, acceso).

## Ricette (`data/personaggi.json`)

- `gembutcher`: capelli rasati ai lati, barba corta, occhiali neri grandi, dilatatori neri, maglia da calcio bianca e bordeaux con disegno rosso **inventato** (rombo sardo, coltelli incrociati, "07014"), cargo nero corto, calzini bianchi alti, scarpe scure senza marchio, tatuaggi scuri sulle braccia e una gamba.
- `casuale`: pesi per uomo/donna, colori di pelle, capelli, vestiti; probabilità di cappello e occhiali.
- `da_look`: traduce il `look` dei pedoni del 2D (camicia, capelli, pelle) nei pezzi 3D, così un passante ha in 3D gli stessi colori che ha in 2D.

## Animazioni

Fatte in Blender a 24 fps: `idle`, `cammina`, `corre`, `pugno`, `colpito`, `a_terra`, `sali_auto`, `scendi_auto`.
In Godot (`scripts/Personaggio3D.gd`) un AnimationTree: BlendSpace1D idle/cammina/corre con la velocità vera (1,37 m/s cammina, 3,3 corre: la velocità del giro si adatta, i piedi non scivolano), poi a terra (Transition) e i colpi una volta sola (OneShot con dissolvenza).

## Nel gioco

Con la città 3D accesa (`scripts/Citta3D.gd`, `_personaggi`):
- il giocatore è GemButcher 3D; sale e scende dall'auto con l'animazione;
- i **12 passanti più vicini** in vista sono in 3D (aspetto dal loro look 2D); gli altri restano disegnati in 2D sul suolo;
- quelli oltre 28 m: niente contorno e animazione a 10 Hz;
- le persone in 3D non si disegnano in 2D (`G.nascosti_3d`);
- scala 1,8: le persone del 2D sono larghe 1,5 m, e a misura vera dalla camera alta non si leggevano;
- 2D, collisioni e fisica non cambiano: il 3D legge solo posizione, angolo, attacco, dolore e KO.

Pannello di debug: "personaggi 3D N", "GemButcher a caso" (non si salva), "GemButcher vero".

## Vetrina

```
C:\Godot\Godot.exe --path . --resolution 1600x900 --script res://scripts/Vetrina3D.gd -- --vetrina=fronte|pezzi|passanti|anim --foto=PERCORSO [--senza-contorno]
```
(`--foto`, non `--shot`: quello lo prende DebugShot.) Foto in `docs/prova09/`.

## Misure sul PC (GTX 1060, piazza Garibaldi, 1920×864)

| | fps | update + render | GPU | draw call | triangoli |
|---|---|---|---|---|---|
| 2D | 45 | 6,0 + 8,4 ms | 0,8 ms | 177 | 34 mila |
| 3D a piedi | 40 | 7,8 + 7,5 ms | 1,9 ms | 148 | 173 mila |
| 3D in auto | 34 | 10,4 + 6,0 ms | 1,8 ms | 325 | 155 mila |

Città 3D con i personaggi: 0,5 ms a piedi, 0,8 in auto. Durante le misure sul PC c'erano anche Firefox, VS Code e altro, e i numeri cambiano parecchio da una prova all'altra (il 2D è andato da 32 a 46 fps): pesa il gioco 2D (update e `r_mezzo`), non il 3D. Il sintetizzatore dell'ambiente è passato da 2 a 0,7–1 ms (un campione su quattro).
