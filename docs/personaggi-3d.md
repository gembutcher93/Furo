# Personaggi 3D (G0.10)

Corpi **Regular** (uomo e donna) dei *Universal Base Characters* di Quaternius, animazioni delle *Universal Animation Library* 1 e 2 (tutto CC0, vedi `docs/licenze.md`). Vestiti, scarpe, cappelli, occhiali e dilatatori li fa uno script di Blender a partire dal corpo. **Niente Meshy.**

## Come si rifanno

I pacchetti scompattati stanno in `scaricati/estratti/` (fuori da git).

```
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -P tools/genera_vestiti.py   # 1 minuto circa
python tools/texture_personaggi.py                                                              # stampa, tatuaggi, mappe UV
C:\Godot\Godot.exe --headless --path . --import
```

Escono:
- `assets/personaggi/uomo.glb` (1,81 m) e `donna.glb` (1,77 m): scheletro di Quaternius (65 ossa, nomi tipo Unreal: `pelvis`, `spine_01`, `upperarm_l`…), 82 pezzi ciascuno;
- `assets/personaggi/animazioni.glb`: 30 animazioni con i nomi del gioco;
- `assets/personaggi/pezzi.json`: triangoli di ogni pezzo e i pezzi di pelle che ogni vestito nasconde;
- `scaricati/uv_uomo.json` e `uv_donna.json`: servono solo a `texture_personaggi.py`.

## Come sono fatti i vestiti

1. Si copia la superficie del corpo nella zona del vestito: busto tra due altezze, braccia e gambe tra due punti lungo l'osso.
2. Si taglia con piani dritti (orli puliti: maniche, pantaloncini, calzini, scollo a V).
3. Si liscia, così i muscoli dipinti nel corpo non si vedono sotto la stoffa.
4. Si gonfia verso fuori di 1–4 cm (di più dove la stoffa cade: fondo della maglia, gambe larghe dei cargo).

I pesi dello scheletro restano quelli del corpo, quindi il vestito segue ogni movimento senza bucarlo. Niente spessore: il materiale si disegna dai due lati (con il Solidify il contorno da fumetto copriva il vestito). Sotto i vestiti si spengono i pezzi di pelle coperti: la pelle è divisa in 13 pezzi, da `pelle_testa` a `pelle_piedi`.

Fatti a parte:
- gonna e falde del camice: un tubo largo quanto il corpo a ogni altezza;
- grembiule: una tela appoggiata davanti;
- tasche dei cargo, spalline e distintivo della divisa;
- cappuccio della felpa;
- cappelli dalla forma della testa: berretto di lana, con visiera, coppola;
- occhiali a bastoncini: da vista, da sole, a goccia grandi;
- dilatatori neri nei lobi;
- pizzetto: la barba corta tagliata al centro.

Capelli, barba, baffi, basettoni e sopracciglia sono quelli di Quaternius, attaccati all'osso della testa.

## Pezzi

- capelli: `capelli_rasati`, `capelli_riga`, `capelli_indietro`, `capelli_stempiati`, `capelli_cresta`, `capelli_codino`, `capelli_treccine`, `capelli_lunghi`, `capelli_caschetto`, `capelli_chignon`, `capelli_coda`, `capelli_corti`; calvo = nessuno
- barba: `barba_corta`, `baffi`, `basettoni`, `pizzetto`
- testa: `coppola`, `cappello_visiera`, `cappello_lana`, `occhiali_vista`, `occhiali_sole`, `occhiali_goccia`, `dilatatori`
- sopra: `maglietta`, `maglia_calcio` (scollo a V), `felpa` (con cappuccio), `camicia`, `camicia_corta`, `giacca`, `canotta`, `camice` (medico, con le falde), `divisa` (guardia giurata: camicia corta, spalline, distintivo), `grembiule`
- sotto: `pantaloni`, `jeans`, `cargo` (corti, con tasche), `tuta` (con la riga), `gonna`
- piedi: `calzini`, `calzini_alti`, `scarpe_ginnastica`, `scarponcini`, `scarpe_eleganti`

Niente marchi: su scarpe e vestiti non c'è nessun logo. `insieme` in `data/personaggi.json` accende i pezzi che vanno insieme (felpa e cappuccio, divisa e spalline…). I pezzi si cambiano anche mentre il personaggio si muove: `imposta(ricetta)`.

## Colori

Il colore del vertice dice il **posto** nella tavolozza (R = posto/16):

| posto | | posto | |
|---|---|---|---|
| 0 | pelle | 8 | calzini |
| 1 | capelli | 9 | cappello |
| 2 | maglia1 | 10 | occhi |
| 3 | maglia2 | 11 | bianco |
| 4 | pantaloni | 12 | cuciture |
| 5 | scarpe | 13 | lenti |
| 6 | suola | 14 | metallo |
| 7 | accessori | | |

Lo shader `shaders/personaggio.gdshader` (luce a gradini) prende il colore da `tav[16]`:
- la pelle usa la texture di Quaternius tinta col colore della ricetta (tiene faccia, labbra e dettagli);
- i capelli usano la texture dei capelli tinta;
- gli occhi usano la texture degli occhi.

Il canale G = 1 segna dove va la **stampa**.

## Stampa e tatuaggi: le mappe UV

Vestiti e pelle hanno **le UV del corpo**, quindi stampa e tatuaggi si disegnano sulla stessa mappa 2048×2048. Le mappe piatte per disegnare (trasparenti, con contorni e nomi delle zone) sono in `docs/modelli-uv/`:
- `pelle_uomo.png`, `pelle_donna.png`: per i tatuaggi;
- `maglietta.png`, `maglia_a_V.png`, `felpa.png`, `pantaloncini_cargo.png`: per le stampe.

"Sinistro" e "destro" sono del personaggio. Le isole del retro della maglia sono capovolte: va bene così.

- `assets/personaggi/stampa_gem.png`: la maglia di GemButcher ritagliata dal disegno `docs/riferimenti/personaggi/gembutcher-fronte.jpg`, davanti e dietro (il dietro si legge da dietro, non a specchio). Le maniche bordeaux sono il colore `maglia2`.
- `assets/personaggi/tatuaggi_gem.png`: **provvisori**, linee nere pulite:
  - manica intera sull'avambraccio sinistro;
  - motivi sparsi sul braccio destro;
  - un mandala sul ginocchio destro.

### Come rimettere i disegni veri di Gem

1. Apri `docs/modelli-uv/pelle_uomo.png` (o la mappa della maglia) come livello sotto, in un programma con i livelli (Procreate, Photoshop, Krita…), a 2048×2048.
2. Disegna i tatuaggi in nero (o a colori) su un livello trasparente sopra le zone giuste. Il livello della mappa poi va nascosto.
3. Esporta solo il tuo livello come PNG trasparente 2048×2048 e salvalo **con lo stesso nome**: `assets/personaggi/tatuaggi_gem.png` (o `stampa_gem.png`).
4. Riapri il gioco: Godot lo reimporta da solo. Non serve toccare il codice.

Attenzione: se rigiri `python tools/texture_personaggi.py`, i due PNG vengono riscritti con quelli provvisori. Dopo aver messo i tuoi, quello script non va più girato (oppure togli le due righe che li scrivono).

## Animazioni (`scripts/Personaggio3D.gd`)

AnimationTree con passaggi morbidi:
- fermo / cammina / corre in un BlendSpace1D sincronizzato. La velocità dei piedi è uguale a quella vera: passo 0,97 m/s e corsa 5,36 m/s, misurati dal root motion delle versioni `_RM`.
- pose ferme (`posa(nome)`): parla, braccia conserte, telefono, seduto, seduto che parla, guida, accovacciato, ripara, spinge, balla, no.
- pugni in combinazione jab → diretto → gancio, se arrivano entro 0,9 s;
- colpito (petto o testa);
- a terra (morte) e rialzati;
- gesti una volta (`azione(nome)`): tocca, prende, sì, beve…

Nel pacchetto non c'è "salire in auto": il personaggio allunga la mano alla portiera e la città 3D fa la dissolvenza.

Solo rotazioni, più la posizione del bacino: le stesse animazioni vanno bene su uomo e donna.

## Distanza (LOD)

Godot fa da solo i livelli di dettaglio all'importazione.
- Vicino (un personaggio alto 70 pixel): circa 5,3 mila triangoli.
- Oltre 28 m dal giocatore (`lontano()`):
  - niente contorno;
  - animazione a 10 Hz;
  - `lod_bias` 0,1;
  - spenti occhi, sopracciglia e accessori piccoli.

  Risultato: circa 2,3 mila triangoli. Sotto non scende, perché i bordi tra i pezzi di pelle bloccano la semplificazione.
- Al massimo 12 passanti in 3D (i personaggi fissi e quelli delle missioni non contano).

## Vetrina

```
C:\Godot\Godot.exe --path . --resolution 1600x900 --script res://scripts/Vetrina3D.gd -- --vetrina=fronte|nudo|pezzi|passanti|anim --foto=C:/.../x.png [--senza-contorno] [--cam=x,y,z,tx,ty,tz] [--fov=40]
```

## Prova con gli abiti Fantasy (parte 4)

Gli abiti di *Modular Character Outfits – Fantasy* di Quaternius usano lo stesso scheletro dei Regular. Si appendono allo `Skeleton3D` del personaggio e seguono tutte le animazioni senza ritocchi; la pelle sotto si nasconde come per i nostri vestiti. Foto: `docs/prova10/abito-fantasy.png`.

Per rifarla, copia `Male_Peasant.*`, `Female_Ranger.*` e le texture `T_Peasant_*`/`T_Ranger_*` da `scaricati/estratti/…/glTF (Godot-Unreal)/Outfits/` in `scripts/_tmp/fantasy/` (fuori da git), importa e lancia `--vetrina=fantasy`. Nel gioco non ci sono: sono un altro stile (PBR con normal map) ma la licenza è CC0 come gli altri, quindi si possono usare se servono (versione Standard: solo Peasant e Ranger).

## G0.13

- **Contorno**: lo spessore del guscio si divide per la scala del modello (prima veniva 1,8 volte il voluto) e non supera 6 mm; sul telefono, a zoom normale, le mani diventavano due palle nere. Sui capelli (posto 1 della tavolozza) niente contorno: le lamine sottili mostravano il retro come fili neri ("doppia parrucca", si vedeva coi capelli chiari).
- **Canotta** (`canotta()` in `genera_vestiti.py`): spalline larghe 5 cm dal bordo del collo, giromanica dritta fino a 3,5 cm sotto l'ascella con l'angolo arrotondato, scollo a U (più basso davanti), lunga fino ai fianchi.
- **Sdraiati** (clienti dello studio, pazienti): stato `lettino` = primo fotogramma di `rialzati` fermo (`sdraiato()`), braccia lungo i fianchi; in `Citta3D._fissi` girati come il 2D e appoggiati sul piano a 0,64 m.
- Tavola dei tagli e della canotta: `--vetrina=capelli [--teste=x] [--colore=#d8c890]`.
- DebugShot: `--look=shirt:2,pants:0,style:1`, `--arma=1`, `--lod=x` (livelli bassi anche a camera vicina), `--separati` (pezzi non uniti), `--vicino=BAGNO`.
