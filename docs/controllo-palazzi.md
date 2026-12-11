# Controllo dei palazzi 3D (G0.10)

Fatto da `scripts/ControlloPalazzi.gd` (`C:\Godot\Godot.exe --headless --path . --script res://scripts/ControlloPalazzi.gd`). Misure in metri, punto peggiore del muro a terra.

**Perché alcuni palazzi bloccavano la strada.** Nelle vie strette le case di OpenStreetMap sporgono sulla carreggiata. Dalla web app 0.26 il 2D apre un corridoio lungo la mezzeria delle strade carrabili (1,7 m per parte, 2,8–3,6 m sugli incroci) dove le case non fermano le auto. La città 3D invece alzava i muri sul contorno intero, quindi il palazzo chiudeva una strada che nel 2D era libera. Dalla G0.10 i muri 3D si alzano sul contorno senza quel corridoio, cioè sulla stessa collisione del 2D.

## 1. Corretti in automatico: entravano nel corridoio delle strade (631 palazzi)

| Palazzo o via | Entrava di (m) | Area tolta (m²) | Punto (m, coordinate del gioco) |
|---|---|---|---|
| Via Ugo Foscolo | 1.7 | 4 | 14983, 7311 |
| Via Cairoli | 1.7 | 10 | 39383, 25769 |
| senza nome | 1.7 | 4 | 30934, 24977 |
| Vicolo Secondo di Corso Umberto Primo | 1.7 | 13 | 32014, 28439 |
| Via Quattro Novembre | 1.7 | 11 | 39322, 25701 |
| Via Giovanni Maria Angioy | 1.7 | 12 | 28957, 8809 |
| Via Domenico Millelire | 1.7 | 33 | 39576, 25610 |
| Via Luigi Galvani | 1.7 | 38 | 30658, 25374 |
| Via Sirtica | 1.7 | 44 | 30540, 25545 |
| Via Undici Febbraio | 1.7 | 8 | 28966, 8698 |
| Via Giuseppe Garibaldi | 1.7 | 12 | 32018, 28595 |
| Via Ferdinando Magellano | 1.7 | 31 | 14944, 7235 |
| Via Tirso | 1.6 | 21 | 16230, 29059 |
| Via Luigi Camboni | 1.6 | 13 | 8711, 16473 |
| Via Fratelli Bandiera | 1.6 | 20 | 14817, 7168 |
| Via Redipuglia | 1.6 | 17 | 14858, 7147 |
| Via Don Felis | 1.6 | 47 | 8991, 16360 |
| Via Girolamo Savonarola | 1.6 | 6 | 7218, 26394 |
| Via Dei Poeti Ozieresi | 1.6 | 31 | 30065, 25126 |
| Via Vincenzo Bellini | 1.6 | 9 | 15011, 7253 |
| Via Giovanni Pascoli | 1.6 | 8 | 30432, 24897 |
| Via Pietro Salis | 1.6 | 29 | 9026, 16420 |
| Via Fratelli Cairoli | 1.6 | 28 | 30426, 25646 |
| senza nome | 1.6 | 5 | 30230, 25273 |
| Via Vittorio Veneto | 1.6 | 12 | 38776, 10460 |
| senza nome | 1.6 | 19 | 29587, 22410 |
| Via Indipendenza | 1.6 | 28 | 39478, 25890 |
| Via Iosto | 1.6 | 11 | 8619, 16552 |
| Via Venti Settembre | 1.6 | 72 | 14781, 7160 |
| Via Camillo Benso Conte di Cavour | 1.6 | 15 | 39303, 25841 |
| Corso Umberto Primo | 1.6 | 33 | 39423, 25675 |
| Via San Luigi | 1.6 | 65 | 14759, 7153 |
| Via Silvio Pellico | 1.6 | 4 | 30410, 25517 |
| Via Arborea | 1.6 | 20 | 39515, 25631 |
| Via Armando Diaz | 1.6 | 4 | 38694, 10511 |
| Via Regina Margherita | 1.6 | 19 | 39395, 25816 |
| Via Vittorio Veneto | 1.6 | 13 | 7250, 26302 |
| Via Lachesos | 1.6 | 6 | 16377, 28969 |
| Via Amsicora | 1.5 | 11 | 7404, 28687 |
| Via Giosuè Carducci | 1.5 | 12 | 30465, 25261 |
| senza nome | 1.5 | 2 | 7349, 28977 |
| senza nome | 1.5 | 7 | 39615, 25589 |
| Vicolo Indipendenza | 1.5 | 10 | 32091, 28598 |
| Via Belvedere | 1.5 | 2 | 39204, 25960 |
| Via Goceano | 1.5 | 12 | 30618, 25380 |
| Via Alberto La Marmora | 1.5 | 33 | 30418, 25459 |
| Via Iosto | 1.5 | 7 | 8682, 16515 |
| senza nome | 1.5 | 12 | 30556, 25488 |
| Via Santa Croce | 1.5 | 20 | 39384, 25903 |
| Via Santa Croce | 1.5 | 51 | 39336, 25944 |
| Via Regina Margherita | 1.5 | 10 | 39506, 25617 |
| Via Arborea | 1.5 | 33 | 39416, 25773 |
| Corso Umberto Primo | 1.5 | 16 | 39331, 25741 |
| Vicolo B di Via Camillo Benso Conte di Cavour | 1.5 | 14 | 30415, 25180 |
| Via Piave | 1.5 | 29 | 14922, 7148 |
| Vicolo primo Aspromonte | 1.5 | 41 | 31909, 28556 |
| Via San Timoteo | 1.5 | 5 | 8882, 16457 |
| Via San Luigi | 1.5 | 14 | 14743, 7183 |
| Via Camillo Benso Conte di Cavour | 1.5 | 21 | 28880, 8886 |
| Via Padre Luca | 1.5 | 6 | 39458, 25756 |
| Via Don Felis | 1.5 | 2 | 8937, 16385 |
| Via Cagliari | 1.5 | 14 | 38881, 10362 |
| Vicolo A di Piazza Dante Alighieri | 1.5 | 7 | 38835, 10404 |
| Via Alberto Lamarmora | 1.5 | 43 | 14828, 7222 |
| Via Regina Margherita | 1.5 | 17 | 39518, 25592 |
| Via Giosuè Carducci | 1.5 | 18 | 38442, 10332 |
| Via San Martino | 1.5 | 24 | 39617, 25632 |
| Via Cesare Cantù | 1.5 | 22 | 22151, 29737 |
| Vicolo di Via Tripoli | 1.5 | 9 | 30256, 25322 |
| Via Padre Luca | 1.5 | 35 | 39439, 25858 |
| senza nome | 1.5 | 4 | 31999, 28426 |
| Via Sassari | 1.5 | 3 | 32047, 28331 |
| senza nome | 1.5 | 5 | 31979, 28440 |
| Via Nazionale | 1.5 | 6 | 38744, 10427 |
| senza nome | 1.5 | 5 | 30544, 25614 |
| Via Cristoforo Colombo | 1.5 | 16 | 14990, 7286 |
| Vicolo di Piazza Eleonora d'Arborea | 1.4 | 6 | 38816, 10425 |
| Via Indipendenza | 1.4 | 8 | 32149, 28499 |
| Via Lachesos | 1.4 | 24 | 16359, 28959 |
| Via Quattro Novembre | 1.4 | 5 | 39411, 25618 |
| Via Santa Sabina | 1.4 | 23 | 39451, 25666 |
| Via Domenico Millelire | 1.4 | 2 | 39555, 25619 |
| Via Cesare Battisti | 1.4 | 11 | 14903, 7106 |
| senza nome | 1.4 | 17 | 7691, 16621 |
| Via Quattro Novembre | 1.4 | 8 | 39323, 25680 |
| Via Sebastiano Satta | 1.4 | 9 | 39641, 25579 |
| Via Galileo Galilei | 1.4 | 14 | 8497, 16323 |
| Via Camillo Benso Conte di Cavour | 1.4 | 28 | 30426, 25224 |
| Via Santa Croce | 1.4 | 20 | 39402, 25910 |
| Via Marco Polo | 1.4 | 6 | 14963, 7229 |
| Via Camillo Benso Conte di Cavour | 1.4 | 32 | 14802, 7155 |
| Via Manunta | 1.4 | 15 | 8779, 16428 |
| Via Carlo Goldoni | 1.4 | 44 | 30587, 25360 |
| Via Sassari | 1.4 | 9 | 38898, 10403 |
| senza nome | 1.4 | 21 | 29562, 22396 |
| Via Don Giovanni Minzoni | 1.4 | 9 | 39750, 25813 |
| Via Eritrea | 1.4 | 39 | 30338, 25354 |
| Via San Martino | 1.4 | 10 | 39603, 25642 |
| Piazza Santa Sabina | 1.4 | 10 | 39381, 25868 |
| Via Felice Cavallotti | 1.4 | 28 | 30387, 25246 |
| Via Domenico Alberto Azuni | 1.4 | 2 | 7229, 26240 |
| Via Giuseppe Mazzini | 1.4 | 3 | 39523, 25746 |
| Via Antonio Gramsci | 1.4 | 3 | 7112, 26247 |
| Via Iosto | 1.4 | 5 | 8646, 16534 |
| Via Giovanni Maria Angioy | 1.3 | 29 | 29026, 8796 |
| Via Nuoro | 1.3 | 14 | 16177, 29194 |
| Via San Matteo | 1.3 | 1 | 14883, 7194 |
| Via Santo Spirito | 1.3 | 8 | 39661, 25584 |
| Via Giuseppe Mazzini | 1.3 | 47 | 39539, 25717 |
| Via Filippo Corridoni | 1.3 | 6 | 30085, 25172 |
| Via Lerno | 1.3 | 8 | 39586, 25515 |
| Vicolo A di Piazza Dante Alighieri | 1.3 | 3 | 38825, 10408 |
| Vico di Via Giovanni Siotto Pintor | 1.3 | 18 | 8937, 16261 |
| Via Roma | 1.3 | 6 | 8956, 16319 |
| Piazza Santa Sabina | 1.3 | 4 | 39407, 25885 |
| Via Regina Margherita | 1.3 | 24 | 39444, 25734 |
| Via Maria Ena | 1.3 | 4 | 7223, 26271 |
| Via Tirso | 1.3 | 8 | 16244, 29072 |
| Vicolo C di Via Nazionale | 1.3 | 7 | 38855, 10406 |
| Via Indipendenza | 1.3 | 7 | 39454, 25876 |
| Via Giuseppe Garibaldi | 1.3 | 9 | 14905, 7080 |
| Via Sebastiano Satta | 1.3 | 19 | 39538, 25637 |
| senza nome | 1.3 | 16 | 39346, 25750 |
| Via Vittorio Veneto | 1.3 | 26 | 14900, 7146 |
| Vico Secondo Regina Margherita | 1.3 | 8 | 39354, 25887 |
| Vicolo di Via Niccolò Ferracciu | 1.3 | 13 | 30432, 25614 |
| Via Regina Elena | 1.3 | 21 | 32089, 28544 |
| Via Armando Diaz | 1.3 | 11 | 8762, 16633 |
| Via Solferino | 1.3 | 2 | 37804, 25607 |
| Via Margherita di Savoia | 1.3 | 9 | 32089, 28525 |
| Via Galileo Galilei | 1.3 | 15 | 30491, 25500 |
| Via Mercato | 1.3 | 12 | 30473, 25500 |
| Vicolo A di Via Nazionale | 1.3 | 3 | 38636, 10397 |
| Via Pasquale Tola | 1.3 | 12 | 30521, 25353 |
| Via Vincenzo Sulis | 1.3 | 24 | 30470, 25636 |
| Piazza Vittorio Emanuele Terzo | 1.3 | 12 | 32005, 28512 |
| Via Brigata Sassari | 1.3 | 6 | 38959, 10309 |
| Vicolo B di Via Domenico Alberto Azuni | 1.3 | 16 | 30471, 25188 |
| Via Ospedale Civile | 1.3 | 7 | 30500, 25690 |
| Vicolo di Via San Demetrio | 1.2 | 5 | 38736, 10638 |
| senza nome | 1.2 | 2 | 39836, 25780 |
| Via Iosto | 1.2 | 4 | 30435, 25659 |
| Via Romano Ruiu | 1.2 | 12 | 24494, 22635 |
| Via Cagliari | 1.2 | 4 | 16198, 29026 |
| Via Paolo Sanna | 1.2 | 2 | 38489, 10323 |
| Via Pasquale Tola | 1.2 | 30 | 30551, 25388 |
| Via Vincenzo Bellini | 1.2 | 5 | 30585, 25473 |
| Vico Primo Regina Margherita | 1.2 | 6 | 39349, 25906 |
| Via Sparviero | 1.2 | 10 | 39314, 25883 |
| Via Piave | 1.2 | 11 | 8535, 16586 |
| Vicolo di Via Tripoli | 1.2 | 2 | 30268, 25342 |
| Via Niccolò Ferracciu | 1.2 | 11 | 30417, 25626 |
| senza nome | 1.2 | 8 | 7047, 28928 |
| Via Trieste | 1.2 | 44 | 38857, 10431 |
| Via Quintino Sella | 1.2 | 13 | 30489, 25600 |
| Viale Ennio Porrino | 1.2 | 28 | 14986, 7205 |
| Via Grazia Deledda | 1.2 | 3 | 16227, 29105 |
| Via Lerno | 1.2 | 10 | 39560, 25526 |
| Via Giovanni Maria Angioi | 1.2 | 20 | 31961, 28493 |
| Piazza San Sebastiano | 1.2 | 7 | 38999, 10343 |
| Via Giovanni Maria Angioy | 1.2 | 8 | 28942, 8822 |
| Via Andrea Salis Solinas | 1.2 | 9 | 30453, 25673 |
| Via Alghero | 1.2 | 42 | 30344, 25491 |
| Via Sadde | 1.2 | 8 | 31893, 29087 |
| Via Dante Alighieri | 1.2 | 2 | 39354, 25865 |
| Via Alessandro Volta | 1.2 | 5 | 30582, 25294 |
| Via Isonzo | 1.2 | 14 | 14908, 7116 |
| Via La Pace | 1.2 | 15 | 7345, 28829 |
| Via San Giacomo | 1.2 | 7 | 37736, 25632 |
| Via Roma | 1.2 | 6 | 22256, 29739 |
| Via Pastorino | 1.2 | 11 | 30039, 25508 |
| Via Rosario | 1.2 | 7 | 30443, 25153 |
| Via Coatit | 1.2 | 11 | 30548, 25455 |
| Via Pedru Pisurzi | 1.2 | 59 | 37792, 25634 |
| Via Giorgio Asproni | 1.2 | 3 | 30464, 25599 |
| Via Torquato Tasso | 1.2 | 17 | 30455, 24941 |
| Via Umberto Primo | 1.2 | 8 | 28931, 8785 |
| Via Santo Spirito | 1.2 | 12 | 39639, 25597 |
| Via San Giacomo | 1.2 | 2 | 37720, 25641 |
| Via Giuseppe Verdi | 1.2 | 6 | 38626, 10376 |
| Via Nazario Sauro | 1.2 | 10 | 38838, 10530 |
| Vicolo B di Via Alessandro Manzoni | 1.1 | 3 | 30352, 25618 |
| Via Pastrengo | 1.1 | 8 | 39381, 25801 |
| Via S'Ena | 1.1 | 10 | 39786, 25775 |
| Via Monte Grappa | 1.1 | 22 | 7912, 16737 |
| Via Gaspare Leoni | 1.1 | 11 | 31929, 28522 |
| Via Sassari | 1.1 | 14 | 30641, 25309 |
| Vico Aldo Moro | 1.1 | 4 | 22126, 29696 |
| Via Giuseppe Garibaldi | 1.1 | 6 | 39323, 25807 |
| Via Giuseppe Garibaldi | 1.1 | 11 | 7511, 28742 |
| Via San Timoteo | 1.1 | 6 | 8869, 16420 |
| Via Regina Margherita | 1.1 | 17 | 39480, 25635 |
| Via Domenico Millelire | 1.1 | 1 | 39474, 25711 |
| Via Roma | 1.1 | 12 | 8757, 16500 |
| Via Camillo Benso Conte di Cavour | 1.1 | 3 | 38768, 10349 |
| Via Alberto La Marmora | 1.1 | 20 | 30372, 25410 |
| Vico di Via San Matteo | 1.1 | 5 | 8799, 16373 |
| Via San Timoteo | 1.1 | 1 | 8948, 16457 |
| Via Andrea Salis Solinas | 1.1 | 6 | 30557, 25471 |
| Vicolo Primo di Via Giorgio Asproni | 1.1 | 6 | 31891, 28506 |
| Via Vittorio Emanuele Secondo | 1.1 | 15 | 39470, 25835 |
| Via Sirtica | 1.1 | 4 | 30547, 25549 |
| Via Le Grazie | 1.1 | 19 | 30326, 25606 |
| Via Regina Elena | 1.1 | 3 | 8833, 16481 |
| Via Camillo Benso Conte di Cavour | 1.1 | 9 | 39319, 25837 |
| Via Domenico Alberto Azuni | 1.1 | 12 | 9047, 16227 |
| Via Alessandro Manzoni | 1.1 | 20 | 30400, 25569 |
| Via Enrico Fermi | 1.1 | 6 | 15039, 7261 |
| Via Cairoli | 1.1 | 5 | 39388, 25745 |
| Vicolo di Via Rosario | 1.1 | 5 | 30457, 25207 |
| senza nome | 1.1 | 5 | 31987, 28508 |
| Largo Santa Croce | 1.1 | 7 | 16392, 29027 |
| Via Quattro Novembre | 1.1 | 1 | 39368, 25658 |
| Via Peschiera | 1.1 | 10 | 39543, 25613 |
| senza nome | 1.1 | 3 | 32438, 26488 |
| Via Brigata Sassari | 1.1 | 6 | 8710, 16380 |
| Via Vittorio Veneto | 1.1 | 19 | 14873, 7146 |
| Via Andrea Salis Solinas | 1.1 | 14 | 30524, 25522 |
| Via Santa Sabina | 1.1 | 6 | 39461, 25676 |
| senza nome | 1.1 | 2 | 30972, 23788 |
| Via Ospedale Civile | 1.1 | 12 | 30475, 25675 |
| Via Arborea | 1.1 | 31 | 31891, 28414 |
| Via Giuseppe Garibaldi | 1.1 | 2 | 28866, 8760 |
| Via Francesco Pais Serra | 1.1 | 10 | 30438, 25337 |
| Via Sardegna | 1.1 | 19 | 16391, 28986 |
| Via Giovanni Maria Angioy | 1.1 | 16 | 30487, 25656 |
| Via San Sebastiano | 1.1 | 6 | 28848, 8816 |
| Via Dante Alighieri | 1.1 | 12 | 39379, 25835 |
| Via Piemonte | 1.1 | 6 | 16252, 29049 |
| Via Giuseppe Mazzini | 1.1 | 7 | 14876, 7112 |
| Via Alberto Lamarmora | 1.1 | 5 | 16409, 29045 |
| Vicolo A di Via Alessandro Volta | 1.1 | 18 | 30604, 25304 |
| Via Giovanni Maria Angioy | 1.1 | 5 | 22195, 29677 |
| Vicolo di Via Giuseppe Musio | 1.1 | 12 | 30467, 25707 |
| Via Sebastiano Satta | 1.1 | 12 | 39661, 25576 |
| Via San Martino | 1.1 | 9 | 7454, 28774 |
| Via Felice Cavallotti | 1.1 | 6 | 30409, 25240 |
| Via Vittorio Emanuele Secondo | 1.1 | 17 | 39451, 25832 |
| Via Venti Settembre | 1.1 | 1 | 14753, 7238 |
| Via Monte Zebio | 1.1 | 5 | 39439, 25571 |
| Via Peschiera | 1.1 | 3 | 39526, 25630 |
| Via Cristoforo Colombo | 1.1 | 18 | 14883, 7210 |
| Via Alessandro Volta | 1.0 | 17 | 30640, 25364 |
| Via Goceano | 1.0 | 29 | 30633, 25395 |
| Viale Ennio Porrino | 1.0 | 21 | 15021, 7204 |
| Via Giuseppe Parini | 1.0 | 8 | 30506, 25572 |
| Via Alberto Lamarmora | 1.0 | 4 | 31838, 28387 |
| Via Alberto Lamarmora | 1.0 | 2 | 31846, 28390 |
| Via Giacomo Leopardi | 1.0 | 19 | 14915, 7250 |
| Via Francesco Grixoni | 1.0 | 25 | 30481, 25551 |
| Via Domenico Millelire | 1.0 | 2 | 39492, 25688 |
| senza nome | 1.0 | 5 | 8857, 16546 |
| Via Quattro Novembre | 1.0 | 6 | 39346, 25674 |
| Via Giuseppe Verdi | 1.0 | 4 | 38594, 10412 |
| Via Solferino | 1.0 | 4 | 37761, 25602 |
| Piazza San Martino | 1.0 | 7 | 7407, 28771 |
| Via Tempio | 1.0 | 2 | 30317, 25490 |
| Via Pietro Maroncelli | 1.0 | 5 | 30344, 25399 |
| Viale Ennio Porrino | 1.0 | 6 | 15020, 7219 |
| Via Andrea Cordedda | 1.0 | 13 | 7240, 26402 |
| Via Cesare Battisti | 1.0 | 5 | 28920, 8751 |
| Via Vittorio Veneto | 1.0 | 6 | 14908, 7129 |
| Vico Santa Sabina | 1.0 | 1 | 39455, 25744 |
| Via La Pace | 1.0 | 2 | 7374, 28851 |
| Vicolo Guglielmo Marconi | 1.0 | 5 | 28912, 8786 |
| Vicolo A di Via Eleonora D'Arborea | 1.0 | 3 | 30292, 25302 |
| Via Giosuè Carducci | 1.0 | 2 | 38395, 10307 |
| Via Cristoforo Colombo | 1.0 | 4 | 14948, 7254 |
| Via San Gavino | 1.0 | 15 | 30573, 25273 |
| senza nome | 1.0 | 7 | 32049, 26399 |
| Via Armando Diaz | 1.0 | 3 | 38705, 10495 |
| Vicolo di Piazza Eleonora d'Arborea | 1.0 | 4 | 38817, 10412 |
| senza nome | 1.0 | 6 | 32061, 28515 |
| Via Indipendenza | 1.0 | 7 | 39489, 25854 |
| Via Sarra | 1.0 | 4 | 8574, 16431 |
| Via Vittorio Emanuele Secondo | 1.0 | 8 | 39479, 25763 |
| Via Francesco Petrarca | 1.0 | 15 | 30340, 24706 |
| Vicolo Terzo di Corso Umberto Primo | 1.0 | 25 | 32021, 28426 |
| Via Giuseppe Mazzini | 1.0 | 8 | 16262, 29114 |
| Via Giosuè Carducci | 1.0 | 7 | 30469, 25285 |
| Via Fonte Zaccaria | 1.0 | 13 | 8943, 16403 |
| Via Giosuè Carducci | 1.0 | 11 | 14947, 7289 |
| Via Francesco Usai | 1.0 | 5 | 22226, 29688 |
| Via Generale Sanna | 1.0 | 1 | 28867, 8656 |
| senza nome | 1.0 | 1 | 31986, 28420 |
| Via Sebastiano Satta | 1.0 | 15 | 39573, 25585 |
| Via Goceano | 1.0 | 5 | 22159, 29801 |
| senza nome | 1.0 | 3 | 39678, 25605 |
| senza nome | 1.0 | 113 | 30218, 25314 |
| Via Manunta | 1.0 | 10 | 8813, 16424 |
| Via Cairoli | 1.0 | 1 | 39361, 25764 |
| Via Armando Diaz | 1.0 | 4 | 38689, 10500 |
| Via Galileo Galilei | 1.0 | 5 | 14917, 7164 |
| Via Vincenzo Bellini | 1.0 | 5 | 30565, 25501 |
| Piazza Vittorio Emanuele Terzo | 1.0 | 5 | 32005, 28497 |
| Via Grazia Deledda | 1.0 | 9 | 16219, 29079 |
| Via Coatit | 1.0 | 14 | 30628, 25460 |
| Via Giuseppe Verdi | 1.0 | 9 | 38730, 10360 |
| Via Enrico Fermi | 1.0 | 23 | 15019, 7231 |
| Via Amsicora | 1.0 | 14 | 14789, 7113 |
| Via Goffredo Mameli | 1.0 | 6 | 32042, 28243 |
| Via Agordat | 1.0 | 6 | 30738, 25510 |
| Via Giosuè Carducci | 1.0 | 6 | 30449, 25274 |
| Via Gavino Contini | 1.0 | 1 | 7162, 26153 |
| Via Giuseppe Mannu | 1.0 | 1 | 39506, 25907 |
| Via Felice Cavallotti | 1.0 | 3 | 7307, 26272 |
| Via Santa Croce | 1.0 | 3 | 28926, 8682 |
| senza nome | 1.0 | 1 | 39245, 25914 |
| Vicolo di Piazza Eleonora d'Arborea | 1.0 | 4 | 38818, 10431 |
| Via Piemonte | 1.0 | 7 | 16278, 29026 |
| Via San Timoteo | 1.0 | 1 | 8886, 16405 |
| Via Arborea | 1.0 | 18 | 31938, 28437 |
| Via Mannu | 1.0 | 19 | 8981, 16342 |
| Via Amsicora | 1.0 | 4 | 7420, 28630 |
| Via Padre Luca | 1.0 | 37 | 39378, 25948 |
| Via Giuseppe Garibaldi | 1.0 | 3 | 32000, 28557 |
| Via Santa Vittoria | 1.0 | 4 | 7226, 26376 |
| Via Pasquale Tola | 1.0 | 9 | 16304, 29010 |
| Vicolo di Piazza del Popolo | 1.0 | 5 | 38865, 10377 |
| Via San Timoteo | 1.0 | 3 | 8913, 16397 |
| Via Roma | 1.0 | 2 | 39561, 25558 |
| Piazza Valverde | 1.0 | 3 | 8768, 16569 |
| Via Amsicora | 1.0 | 4 | 7413, 28663 |
| Via Aspromonte | 1.0 | 2 | 31940, 28541 |
| senza nome | 0.9 | 2 | 39406, 25750 |
| Via Antonio Gramsci | 0.9 | 8 | 7094, 26233 |
| Via Alessandro Manzoni | 0.9 | 5 | 16323, 29059 |
| Via Silvio Pellico | 0.9 | 19 | 30396, 25493 |
| Via Ichnusa | 0.9 | 16 | 39383, 25701 |
| Via Trieste | 0.9 | 6 | 28854, 8681 |
| Via Agordat | 0.9 | 7 | 30736, 25469 |
| Via Sant'Elena | 0.9 | 3 | 28952, 8765 |
| Via Giuseppe Garibaldi | 0.9 | 31 | 39345, 25812 |
| Via Roma | 0.9 | 6 | 22195, 29753 |
| Via Aspromonte | 0.9 | 2 | 31954, 28548 |
| Via Trieste | 0.9 | 8 | 16079, 29360 |
| Via Sassari | 0.9 | 2 | 32011, 28210 |
| Vicolo B di Via Francesco Pais Serra | 0.9 | 7 | 30477, 25341 |
| Via Giuseppe Grixoni | 0.9 | 21 | 30578, 25389 |
| Vicolo A Alessandro Volta | 0.9 | 7 | 30652, 25321 |
| Via Luigi Galvani | 0.9 | 4 | 30678, 25393 |
| Via Leonardo Alagon | 0.9 | 2 | 30590, 25561 |
| Via Pasquale Tola | 0.9 | 6 | 14786, 7235 |
| Via Generale Giovanni Grixoni | 0.9 | 5 | 14761, 7214 |
| Via Gorizia | 0.9 | 19 | 38708, 10313 |
| Via Silvio Pellico | 0.9 | 9 | 16255, 29086 |
| Via San Matteo | 0.9 | 27 | 8872, 16378 |
| Via Coatit | 0.9 | 3 | 30598, 25454 |
| Vico di Via Domenico Alberto Azuni | 0.9 | 7 | 9017, 16290 |
| Via Amsicora | 0.9 | 3 | 16368, 29026 |
| Via Amba Alagi | 0.9 | 12 | 31878, 28533 |
| Via Pastorino | 0.9 | 6 | 30048, 25501 |
| Via Luigi Galvani | 0.9 | 12 | 30652, 25351 |
| Piazza Borgo San Nicolò | 0.9 | 10 | 7190, 26233 |
| Via Quattro Novembre | 0.9 | 8 | 38735, 10374 |
| Via Monte Zebio | 0.9 | 5 | 39462, 25576 |
| Via Umberto Primo | 0.9 | 11 | 30402, 25319 |
| senza nome | 0.9 | 4 | 31996, 28454 |
| Via Leonardo Tola | 0.9 | 6 | 30525, 25419 |
| Via Giuseppe Mazzini | 0.9 | 5 | 39579, 25684 |
| Via Andrea Salis Solinas | 0.9 | 16 | 30522, 25590 |
| senza nome | 0.9 | 1 | 31958, 28423 |
| Via Vincenzo Sulis | 0.9 | 21 | 30488, 25643 |
| Via Regina Elena | 0.9 | 4 | 32039, 28610 |
| Via Giorgio Asproni | 0.9 | 5 | 30482, 25606 |
| Via Roma | 0.9 | 3 | 7373, 28811 |
| Vicolo di Via Giuseppe Calvia | 0.9 | 15 | 16190, 29162 |
| Via Giorgio Asproni | 0.9 | 8 | 30477, 25618 |
| senza nome | 0.9 | 8 | 31973, 28536 |
| Via Sassari | 0.9 | 6 | 16178, 29074 |
| Via Leonardo Tola | 0.9 | 11 | 30554, 25425 |
| Via Trieste | 0.9 | 8 | 38874, 10432 |
| Via Roma | 0.9 | 4 | 7396, 28834 |
| Via Umberto | 0.9 | 3 | 7463, 28837 |
| Viale Ennio Porrino | 0.9 | 5 | 14957, 7185 |
| Via Giuseppe Garibaldi | 0.9 | 9 | 38647, 10503 |
| Via Tiberio Gracco | 0.9 | 4 | 39509, 25559 |
| Piazza degli Asfodeli | 0.9 | 5 | 25045, 22662 |
| Via Trento | 0.9 | 1 | 38936, 10262 |
| Via Capitano Salvatore Cossu | 0.9 | 3 | 16190, 7128 |
| Via Andrea Salis Solinas | 0.9 | 1 | 30534, 25650 |
| Via San Gavino | 0.9 | 9 | 30614, 25286 |
| Via Trento | 0.9 | 2 | 14110, 21029 |
| https://www.dhl.com/it-it/home/tracciabilita.html?tracking-id=7551839363&submit=1 | 0.9 | 12 | 39359, 25681 |
| Via Villanova | 0.9 | 12 | 8627, 16561 |
| Via Coatit | 0.9 | 8 | 30536, 25481 |
| Via Alessandro Manzoni | 0.9 | 4 | 14912, 7260 |
| Via Giuseppe Mazzini | 0.9 | 8 | 22181, 29703 |
| Vico di Via Tempio | 0.9 | 7 | 9017, 16159 |
| Via Andrea Salis Solinas | 0.9 | 4 | 30521, 25646 |
| Via Arrigo Goito | 0.9 | 16 | 39417, 25717 |
| Via Cairoli | 0.9 | 1 | 39366, 25797 |
| Via Babai Brianda | 0.9 | 6 | 38957, 26206 |
| Via Giuseppe Garibaldi | 0.9 | 7 | 38636, 10509 |
| Via San Martino | 0.9 | 10 | 7403, 28752 |
| Largo Roma | 0.9 | 4 | 32046, 28538 |
| Via Limbudu | 0.8 | 3 | 39430, 25761 |
| Via Domenico Millelire | 0.8 | 2 | 39505, 25699 |
| Via Nuoro | 0.8 | 23 | 30507, 25372 |
| Via Padre Luca | 0.8 | 5 | 39489, 25727 |
| Via Vittorio Emanuele | 0.8 | 17 | 14830, 7134 |
| Via Europa | 0.8 | 2 | 39028, 10667 |
| Via Brigata Sassari | 0.8 | 1 | 16250, 29188 |
| Via Giuseppe Parini | 0.8 | 19 | 30496, 25560 |
| senza nome | 0.8 | 6 | 39465, 25703 |
| Via Regina Margherita | 0.8 | 4 | 39481, 25674 |
| Via Gorizia | 0.8 | 4 | 38620, 10329 |
| Corso Umberto Primo | 0.8 | 6 | 39301, 25745 |
| Corso Umberto Primo | 0.8 | 4 | 16328, 29027 |
| Vicolo A di Via Eleonora D'Arborea | 0.8 | 7 | 30280, 25327 |
| Via Daniele Manin | 0.8 | 26 | 30350, 25469 |
| Via Santa Croce | 0.8 | 8 | 22291, 29725 |
| Via Pasquale Tola | 0.8 | 11 | 30580, 25400 |
| Via Umberto Primo | 0.8 | 19 | 30432, 25366 |
| Via dei Doria | 0.8 | 3 | 14745, 7146 |
| Via Ospedale Civile | 0.8 | 11 | 30556, 25652 |
| Vicolo di Via Ventiquattro Maggio | 0.8 | 8 | 38934, 10371 |
| Via Alessandro Manzoni | 0.8 | 24 | 30385, 25504 |
| Via Monte Zebio | 0.8 | 8 | 39413, 25646 |
| Via Dante Alighieri | 0.8 | 1 | 30506, 24927 |
| Via Monsignor Giovanni Bua | 0.8 | 5 | 38830, 10535 |
| Via Domenico Alberto Azuni | 0.8 | 8 | 9019, 16254 |
| Via Mercato | 0.8 | 11 | 30460, 25514 |
| Via Roma | 0.8 | 6 | 30249, 25372 |
| Piazza San Martino | 0.8 | 2 | 7427, 28790 |
| Via Alessandro Manzoni | 0.8 | 5 | 30370, 25645 |
| Via Daniele Manin | 0.8 | 20 | 30376, 25535 |
| Via Rosario | 0.8 | 1 | 30439, 25185 |
| Vicolo di Via San Demetrio | 0.8 | 1 | 38747, 10616 |
| Vicolo di Via San Demetrio | 0.8 | 6 | 38761, 10600 |
| Vicolo di Piazza del Popolo | 0.8 | 2 | 38857, 10364 |
| Via Vincenzo Bellini | 0.8 | 6 | 30603, 25483 |
| Via Cesare Battisti | 0.8 | 10 | 28922, 8766 |
| Via Piave | 0.8 | 7 | 8547, 16563 |
| Via Giuseppe Garibaldi | 0.8 | 8 | 28872, 8739 |
| Via Domenico Alberto Azuni | 0.8 | 1 | 30488, 25186 |
| Via Monsignore Agostino Saba | 0.8 | 12 | 30392, 25613 |
| Via Galileo Galilei | 0.8 | 6 | 30493, 25475 |
| Vicolo di Piazza Eleonora d'Arborea | 0.8 | 2 | 38808, 10409 |
| Via Monsignor Giovanni Bua | 0.8 | 2 | 38863, 10511 |
| Via Arborea | 0.8 | 14 | 39496, 25647 |
| Via Venti Settembre | 0.8 | 2 | 32088, 28511 |
| Via Centrale | 0.8 | 15 | 37777, 25617 |
| Vicolo di Via Giuseppe Musio | 0.8 | 10 | 30463, 25695 |
| Via Tiberio Gracco | 0.8 | 22 | 39483, 25581 |
| Vico di Via Pietro Salis | 0.8 | 6 | 8913, 16494 |
| Via Ventiquattro Maggio | 0.8 | 5 | 38888, 10346 |
| Via Galileo Galilei | 0.8 | 2 | 30516, 25479 |
| Via Barone Mannu | 0.8 | 3 | 30437, 25478 |
| Via Risorgimento | 0.8 | 4 | 31989, 28619 |
| Vicolo Margherita di Savoia | 0.8 | 18 | 32098, 28538 |
| Vicolo A di Via Camillo Benso Conte di Cavour | 0.8 | 4 | 38684, 10362 |
| senza nome | 0.8 | 5 | 32012, 28473 |
| Via Luigi Galvani | 0.8 | 3 | 30671, 25380 |
| Via Giuseppe Mazzini | 0.8 | 12 | 39630, 25644 |
| Corso Umberto Primo | 0.8 | 5 | 32026, 28653 |
| Piazza Camillo Benso Conte di Cavour | 0.8 | 2 | 7275, 26328 |
| Via Alberto Lamarmora | 0.8 | 3 | 16439, 29015 |
| Piazza Insorti d'Ungheria | 0.8 | 1 | 14211, 21161 |
| Via Giuseppe Garibaldi | 0.8 | 4 | 39308, 25783 |
| senza nome | 0.7 | 4 | 39332, 25880 |
| Vicolo B di Piazza Dante Alighieri | 0.7 | 4 | 38795, 10401 |
| Via Giuseppe Garibaldi | 0.7 | 3 | 38854, 10482 |
| Via Alberto La Marmora | 0.7 | 9 | 30402, 25474 |
| Via Alessandro Manzoni | 0.7 | 3 | 30378, 25593 |
| Via Domenico Alberto Azuni | 0.7 | 10 | 30480, 25222 |
| Via Giuseppe Verdi | 0.7 | 1 | 7241, 26274 |
| Via Roma | 0.7 | 5 | 7426, 28828 |
| Via Limbudu | 0.7 | 5 | 39440, 25767 |
| Via Giovanni Siotto Pintor | 0.7 | 7 | 8847, 16360 |
| Piazza Regina Elena | 0.7 | 2 | 38869, 10450 |
| Via Giacomo Matteotti | 0.7 | 8 | 7264, 26243 |
| Via Trento | 0.7 | 1 | 38825, 10298 |
| Via Don Giovanni Minzoni | 0.7 | 2 | 39575, 25753 |
| Via Mannu | 0.7 | 5 | 31924, 28477 |
| Via Nazionale | 0.7 | 10 | 38847, 10377 |
| Via Cairoli | 0.7 | 8 | 16276, 29068 |
| Via Margherita di Savoia | 0.7 | 2 | 32118, 28500 |
| Via Piave | 0.7 | 4 | 16138, 29486 |
| Via Armando Diaz | 0.7 | 5 | 38739, 10503 |
| Via Leonardo Tola | 0.7 | 4 | 30479, 25469 |
| Via Giuseppe Garibaldi | 0.7 | 23 | 7491, 28702 |
| Vico di Via Giovanni Siotto Pintor | 0.7 | 12 | 8909, 16268 |
| Via Solferino | 0.7 | 12 | 37795, 25593 |
| Via Armando Diaz | 0.7 | 6 | 8656, 16647 |
| Via Arrigo Goito | 0.7 | 2 | 39427, 25694 |
| Via Cirenaica | 0.7 | 1 | 30309, 25301 |
| Via Alberto La Marmora | 0.7 | 2 | 30431, 25536 |
| senza nome | 0.7 | 3 | 31989, 28577 |
| Via Alberto Lamarmora | 0.7 | 10 | 31950, 28361 |
| Via Arrio | 0.7 | 1 | 8713, 16586 |
| Via Alberto Lamarmora | 0.7 | 11 | 31906, 28408 |
| Vicolo B di Via Nazionale | 0.7 | 5 | 38686, 10406 |
| Via Giacomo Puccini | 0.7 | 2 | 38243, 10334 |
| Via Alberto Lamarmora | 0.7 | 3 | 14842, 7181 |
| Via Regina Elena | 0.7 | 4 | 30446, 25596 |
| Via Mattatoio | 0.7 | 0 | 38759, 10323 |
| Via Regina Elena | 0.7 | 0 | 32051, 28632 |
| Via Iosto | 0.7 | 2 | 30402, 25655 |
| Via Gorizia | 0.7 | 4 | 38693, 10322 |
| Via San Martino | 0.7 | 10 | 39637, 25613 |
| Via Tiberio Gracco | 0.7 | 9 | 39478, 25612 |
| Via Giovanni Gronchi | 0.7 | 6 | 38963, 10778 |
| Via Aspromonte | 0.7 | 5 | 31995, 28539 |
| Via Camillo Benso Conte di Cavour | 0.7 | 2 | 16411, 29012 |
| Via Pastorino | 0.7 | 1 | 30132, 25413 |
| Via Bengasi | 0.7 | 1 | 30440, 25249 |
| Via Nazionale | 0.7 | 1 | 38723, 10426 |
| Viale Guglielmo Marconi | 0.7 | 0 | 39200, 25921 |
| Via Domenico Millelire | 0.7 | 10 | 39519, 25659 |
| Vicolo di Via San Demetrio | 0.7 | 0 | 38772, 10581 |
| Via Giuseppe Garibaldi | 0.7 | 5 | 38654, 10514 |
| Via Capitano Salvatore Cossu | 0.7 | 7 | 16131, 7153 |
| Via Dante Alighieri | 0.7 | 1 | 16280, 29152 |
| Via Monsignor Giovanni Bua | 0.7 | 1 | 38861, 10499 |
| Via Flumendosa | 0.7 | 1 | 38206, 10793 |
| Piazza Eleonora d'Arborea | 0.7 | 9 | 38822, 10445 |
| Via Nuoro | 0.7 | 7 | 38643, 10313 |
| Corso Umberto Primo | 0.7 | 9 | 39441, 25637 |
| senza nome | 0.7 | 0 | 31992, 28477 |
| Via Ferdinando Magellano | 0.7 | 5 | 14985, 7234 |
| Vicolo di Via Ventiquattro Maggio | 0.7 | 1 | 38908, 10368 |
| Via Leonardo Alagon | 0.7 | 4 | 30569, 25604 |
| Via Alessandro Volta | 0.7 | 11 | 30608, 25336 |
| Via Fonte Zaccaria | 0.7 | 1 | 8913, 16375 |
| Via Sparviero | 0.7 | 4 | 39275, 25903 |
| Via Amerigo Vespucci | 0.7 | 3 | 16209, 29146 |
| Via Sant'Elena | 0.7 | 1 | 28852, 8710 |
| Via Santa Croce | 0.7 | 1 | 28911, 8641 |
| Via Camillo Benso Conte di Cavour | 0.7 | 3 | 38635, 10339 |
| Via Gioacchino Rossini | 0.6 | 5 | 38510, 10479 |
| Via Ventiquattro Maggio | 0.6 | 2 | 28857, 8793 |
| Piazza San Sebastiano | 0.6 | 4 | 38960, 10328 |
| Via Vittorio Veneto | 0.6 | 1 | 38767, 10417 |
| Via Vittorio Veneto | 0.6 | 5 | 38769, 10426 |
| Via Sebastiano Satta | 0.6 | 8 | 39575, 25596 |
| Via Risorgimento | 0.6 | 5 | 31970, 28589 |
| Via San Matteo | 0.6 | 1 | 8943, 16295 |
| Via Dante Alighieri | 0.6 | 5 | 32053, 28584 |
| Via Carlo Goldoni | 0.6 | 5 | 30587, 25341 |
| Via Fratelli Cervi | 0.6 | 0 | 15051, 6866 |
| Via Sassari | 0.6 | 1 | 38915, 10407 |
| Via Torres | 0.6 | 2 | 14122, 21072 |
| Via Agordat | 0.6 | 0 | 30719, 25451 |
| Via Camillo Benso Conte di Cavour | 0.6 | 5 | 28872, 8868 |
| Via San Giacomo | 0.6 | 2 | 37728, 25617 |
| Via Sebastiano Satta | 0.6 | 2 | 38766, 10436 |
| Via Giuseppe Mazzini | 0.6 | 7 | 30434, 25303 |
| Via Generale Pinna | 0.6 | 6 | 38808, 10715 |
| senza nome | 0.6 | 2 | 30998, 25991 |
| Via Regina Margherita | 0.6 | 1 | 39425, 25732 |
| Via Quattro Novembre | 0.6 | 7 | 39390, 25647 |
| Via Roma | 0.6 | 1 | 16462, 29009 |
| Via Ferdinando Magellano | 0.6 | 15 | 14915, 7202 |
| Via Giuseppe Mannu | 0.6 | 3 | 39543, 25798 |
| Via Enrico Fermi | 0.6 | 6 | 38854, 10686 |
| Via Centrale | 0.6 | 2 | 37830, 25621 |
| Via Cairoli | 0.6 | 1 | 39347, 25782 |
| Via San Matteo | 0.6 | 2 | 8698, 16422 |
| Via Gavino Cocco | 0.6 | 9 | 30673, 25415 |
| Via Girolamo Savonarola | 0.6 | 2 | 7218, 26455 |
| Via al Castello | 0.6 | 7 | 14773, 7095 |
| Via Arborea | 0.6 | 3 | 39413, 25828 |
| Via Nuoro | 0.6 | 1 | 16229, 29204 |
| Via Giovanni Maria Brunu | 0.6 | 9 | 15708, 7269 |
| Via Cagliari | 0.6 | 1 | 38884, 10382 |
| Via Don Giovanni Minzoni | 0.6 | 1 | 38682, 10122 |
| Via Piave | 0.6 | 2 | 8488, 16578 |
| Via Cagliari | 0.6 | 8 | 38965, 10383 |
| Via Galileo Galilei | 0.6 | 3 | 30528, 25443 |
| Via Amsicora | 0.6 | 4 | 31946, 28570 |
| Via Giovanni Battista Tuveri | 0.6 | 0 | 29237, 22261 |
| Vico Primo Regina Margherita | 0.6 | 16 | 39260, 25972 |
| Via Bainzu Cossiga | 0.6 | 3 | 15202, 7361 |
| Via Gabriele D'Annunzio | 0.6 | 5 | 30433, 24947 |
| Via Gallura | 0.6 | 2 | 30758, 25512 |
| Via Camillo Benso Conte di Cavour | 0.6 | 2 | 30402, 25141 |
| Via Leonardo Alagon | 0.6 | 8 | 30588, 25666 |
| Via Mercato | 0.6 | 11 | 30480, 25446 |
| Via Santa Croce | 0.6 | 1 | 28906, 8659 |
| senza nome | 0.6 | 2 | 7165, 28889 |
| Piazza Baingio Appeddu | 0.6 | 0 | 22268, 29697 |
| Via Gorizia | 0.6 | 4 | 38679, 10320 |
| Via Santa Caterina | 0.6 | 2 | 16343, 29102 |
| Via San Martino | 0.6 | 4 | 7395, 28740 |
| Vicolo A di Via Leonardo Alagon | 0.6 | 3 | 30617, 25648 |
| Via Sassari | 0.6 | 2 | 30669, 25269 |
| Via Ospedale Civile | 0.6 | 4 | 30510, 25678 |
| Via Sant'Elena | 0.6 | 3 | 28887, 8708 |
| Via Giacomo Puccini | 0.6 | 12 | 14973, 7218 |
| Via Cairoli | 0.6 | 1 | 32024, 28514 |
| Via Gallura | 0.6 | 2 | 30721, 25403 |
| Vicolo A di Via Nazionale | 0.6 | 4 | 38632, 10429 |
| Via Alberto La Marmora | 0.6 | 1 | 30316, 25377 |
| Via Francesco Usai | 0.6 | 4 | 22240, 29664 |
| Via Umberto Primo | 0.6 | 1 | 38693, 10536 |
| Via Vittorio Emanuele Secondo | 0.6 | 1 | 39461, 25892 |
| Via Pastorino | 0.6 | 3 | 30026, 25519 |
| Via Giuseppe Garibaldi | 0.6 | 4 | 38626, 10530 |
| Via Giovanni Maria Angioi | 0.6 | 3 | 32022, 28404 |
| Via Giuseppe Garibaldi | 0.6 | 7 | 38830, 10484 |
| senza nome | 0.6 | 1 | 39685, 25640 |
| Via Cagliari | 0.6 | 2 | 16174, 28979 |
| Via Fonte Zaccaria | 0.6 | 6 | 9018, 16391 |
| Via Santa Croce | 0.6 | 0 | 39427, 25879 |
| Vicolo Chiuso di Via Cagliari | 0.6 | 1 | 16210, 29041 |
| Vicolo di Via Francesco Petrarca | 0.5 | 4 | 30368, 24740 |
| Via Cirenaica | 0.5 | 2 | 30372, 25267 |
| Via Roma | 0.5 | 1 | 22224, 29755 |
| Via Carlo Goldoni | 0.5 | 2 | 30559, 25325 |
| Via Tola | 0.5 | 5 | 31900, 28438 |
| Via Monte Zebio | 0.5 | 1 | 39455, 25566 |
| Via Nazionale | 0.5 | 0 | 38617, 10437 |
| Via Su Connottu | 0.5 | 25 | 29328, 22548 |
| senza nome | 0.5 | 2 | 31912, 28519 |
| Vicolo di Via Tripoli | 0.5 | 6 | 30254, 25347 |
| Via Siotto Pintor | 0.5 | 0 | 30412, 25692 |
| Via Maria Ena | 0.5 | 1 | 7172, 26270 |
| Via Giuseppe Mannu | 0.5 | 3 | 39574, 25861 |
| Via Trieste | 0.5 | 4 | 28849, 8695 |
| Vico Secondo Regina Margherita | 0.5 | 0 | 39374, 25896 |
| Via Sant'Elena | 0.5 | 0 | 28984, 8755 |
| Via Sebastiano Satta | 0.5 | 4 | 39699, 25587 |
| Via Antonio Sanna | 0.5 | 8 | 29386, 22210 |
| Via Principe di Piemonte | 0.5 | 0 | 28952, 8726 |
| Via Fonte Zaccaria | 0.5 | 1 | 8965, 16429 |
| Via Torquato Tasso | 0.5 | 1 | 30475, 24952 |
| Via Quattro Novembre | 0.5 | 0 | 39402, 25597 |
| Via Monti | 0.5 | 1 | 30408, 24873 |
| Via Giuseppe Mannu | 0.5 | 2 | 39526, 25875 |
| Via Giuseppe Mazzini | 0.5 | 3 | 16236, 29136 |

## 2. Da sistemare a mano nell'editor (G0.11): entrano ancora nella carreggiata (1226 palazzi)

Qui anche il 2D ferma le auto, quindi le strade restano percorribili solo nel corridoio centrale. Se nella realtà la strada è libera, il contorno di OSM è sbagliato.

| Palazzo o via | Entra di (m) | Area in carreggiata (m²) | Punto (m) |
|---|---|---|---|
| Circonvallazione San Pietro | 1.8 | 8 | 38321, 10575 |
| Via Duca d'Aosta | 1.8 | 47 | 39489, 25854 |
| Via Gavino Cocco | 1.6 | 58 | 30587, 25341 |
| Via Giovanni Maria Angioy | 1.6 | 39 | 30453, 25673 |
| Via Giovanni Maria Angioy | 1.6 | 50 | 30506, 25572 |
| Via Giovanni Maria Angioy | 1.6 | 75 | 30487, 25656 |
| Via Gavino Cocco | 1.6 | 44 | 30673, 25415 |
| Via Vittorio Emanuele Secondo | 1.6 | 20 | 39576, 25610 |
| Corso Giovanni Spano | 1.6 | 8 | 8884, 16499 |
| Via Giovanni Maria Angioy | 1.6 | 51 | 30548, 25455 |
| Via Roma | 1.6 | 25 | 30249, 25372 |
| Corso Giovanni Spano | 1.6 | 24 | 8965, 16429 |
| Via Vittorio Emanuele Primo | 1.6 | 36 | 14088, 21110 |
| Via Vittorio Emanuele Terzo | 1.6 | 15 | 30525, 25419 |
| Via Roma | 1.6 | 137 | 30167, 25359 |
| Via Giovanni Maria Angioy | 1.6 | 51 | 30488, 25643 |
| Via Vittorio Emanuele Primo | 1.6 | 68 | 14055, 21034 |
| Via Roma | 1.6 | 62 | 8916, 16350 |
| Via Giovanni Maria Angioy | 1.6 | 49 | 30598, 25454 |
| Via Gavino Cocco | 1.6 | 49 | 30633, 25395 |
| Via Roma | 1.6 | 35 | 8733, 16491 |
| Via Giuseppe Garibaldi | 1.6 | 5 | 38857, 10469 |
| Via Giuseppe Garibaldi | 1.6 | 12 | 38854, 10482 |
| Via Giuseppe Garibaldi | 1.6 | 10 | 38851, 10468 |
| Via Giuseppe Garibaldi | 1.6 | 57 | 38830, 10484 |
| Via Umberto Primo | 1.6 | 6 | 38861, 10499 |
| Via Umberto Primo | 1.6 | 8 | 38856, 10496 |
| Via Giuseppe Garibaldi | 1.5 | 17 | 38745, 10467 |
| Via Vittorio Emanuele Terzo | 1.5 | 32 | 30601, 25430 |
| Via Vittorio Emanuele Secondo | 1.5 | 16 | 39637, 25613 |
| Via Gavino Cocco | 1.5 | 7 | 30658, 25374 |
| Via Giuseppe Garibaldi | 1.5 | 11 | 38682, 10486 |
| Via Giuseppe Garibaldi | 1.5 | 20 | 38705, 10495 |
| Via Roma | 1.5 | 66 | 8956, 16319 |
| Via Roma | 1.5 | 48 | 8757, 16500 |
| Via Umberto Primo | 1.5 | 67 | 30432, 25366 |
| Via Umberto Primo | 1.5 | 11 | 38693, 10536 |
| Via Vittorio Emanuele Secondo | 1.5 | 24 | 39725, 25594 |
| Piazza Giovanni Ventitreesimo | 1.5 | 32 | 22111, 29785 |
| Via Vittorio Emanuele Secondo | 1.5 | 16 | 39639, 25597 |
| Via Gavino Cocco | 1.5 | 36 | 30640, 25364 |
| Via Gavino Cocco | 1.5 | 7 | 30721, 25558 |
| Via Vittorio Emanuele Secondo | 1.5 | 50 | 39678, 25605 |
| Via Roma | 1.5 | 12 | 8976, 16237 |
| Via Umberto Primo | 1.5 | 34 | 30402, 25319 |
| Via Vittorio Emanuele Secondo | 1.5 | 13 | 39722, 25597 |
| Strada Provinciale 36 Ozieri - Nughedu - Bultei | 1.5 | 26 | 32115, 27930 |
| Via Goceano | 1.5 | 27 | 22159, 29801 |
| Via Roma | 1.5 | 29 | 8383, 16568 |
| Via Roma | 1.5 | 41 | 9012, 16245 |
| Via Giuseppe Garibaldi | 1.5 | 13 | 38700, 10480 |
| Via Vittorio Emanuele Secondo | 1.5 | 22 | 39551, 25643 |
| Via Vittorio Emanuele Secondo | 1.5 | 23 | 39535, 25668 |
| Via Vittorio Emanuele Secondo | 1.4 | 13 | 39508, 25728 |
| Via Vittorio Emanuele Secondo | 1.4 | 8 | 39699, 25587 |
| Via Duca d'Aosta | 1.4 | 11 | 39543, 25798 |
| Via Duca d'Aosta | 1.4 | 21 | 39501, 25831 |
| Via Giovanni Maria Angioy | 1.4 | 37 | 30516, 25479 |
| Via Gavino Cocco | 1.4 | 10 | 30727, 25490 |
| Strada Provinciale 37 Pattada - Bantine - Oschiri | 1.4 | 16 | 39261, 25718 |
| Via Giovanni Maria Angioy | 1.4 | 3 | 30501, 25521 |
| Via Vittorio Emanuele Secondo | 1.4 | 4 | 39682, 25625 |
| Via Brigata Sassari | 1.4 | 30 | 30526, 25290 |
| Via Gavino Cocco | 1.4 | 3 | 30678, 25393 |
| Via Giovanni Ventitreesimo | 1.3 | 12 | 38875, 10601 |
| Via Giovanni Ventitreesimo | 1.3 | 8 | 38882, 10561 |
| Piazza Vittorio Veneto | 1.3 | 2 | 39665, 25488 |
| Via Roma | 1.3 | 13 | 8462, 16589 |
| Via Francesco Cossiga | 1.3 | 12 | 7177, 26344 |
| Via Giuseppe Garibaldi | 1.3 | 10 | 38842, 10469 |
| Corso Regina Margherita | 1.3 | 10 | 9017, 16290 |
| Vicolo di Piazza Regina Elena | 1.3 | 5 | 38906, 10476 |
| Via Giovanni Maria Angioy | 1.3 | 37 | 30522, 25590 |
| Via Giuseppe Garibaldi | 1.2 | 12 | 38760, 10465 |
| Via Roma | 1.2 | 18 | 30485, 25724 |
| Via Giuseppe Garibaldi | 1.2 | 17 | 38726, 10489 |
| Via Roma | 1.2 | 15 | 8872, 16378 |
| Via Giovanni Maria Angioy | 1.2 | 9 | 30345, 25661 |
| Via Aldo Moro | 1.2 | 18 | 22151, 29737 |
| Via Duca d'Aosta | 1.2 | 11 | 39492, 25897 |
| Via Giuseppe Giusti | 1.2 | 6 | 30694, 25180 |
| Via Giovanni Maria Angioy | 1.2 | 7 | 30409, 25667 |
| Via Giovanni Maria Angioy | 1.2 | 8 | 30528, 25443 |
| Via Roma | 1.2 | 21 | 8913, 16375 |
| Via Goceano | 1.2 | 5 | 22119, 29819 |
| Vicolo di Piazza Regina Elena | 1.1 | 9 | 38910, 10451 |
| Via Roma | 1.1 | 7 | 38612, 10418 |
| Via Giovanni Maria Angioy | 1.1 | 5 | 30580, 25429 |
| Via Giuseppe Garibaldi | 1.1 | 6 | 38738, 10484 |
| Via Monsignor Giuliano Cabras | 1.1 | 36 | 7484, 28851 |
| Via Giovanni Maria Angioy | 1.1 | 7 | 30496, 25560 |
| Via Giovanni Maria Angioy | 1.1 | 18 | 30524, 25522 |
| Via Monsignor Giuliano Cabras | 1.1 | 12 | 7397, 28903 |
| Via Giovanni Maria Angioy | 1.1 | 13 | 30507, 25601 |
| Via Roma | 1.1 | 36 | 8869, 16420 |
| Via Giuseppe Garibaldi | 1.1 | 10 | 38749, 10482 |
| Via Roma | 1.1 | 19 | 30374, 25385 |
| Via Giuseppe Garibaldi | 1.1 | 6 | 38788, 10468 |
| senza nome | 1.1 | 4 | 30972, 23788 |
| Via Roma | 1.1 | 5 | 16409, 29045 |
| senza nome | 1.1 | 7 | 29150, 21026 |
| senza nome | 1.1 | 10 | 15408, 29459 |
| Via Roma | 1.1 | 8 | 16462, 29009 |
| Via Gavino Cocco | 1.1 | 21 | 30608, 25336 |
| Via Sebastiano Satta | 1.1 | 23 | 14990, 7286 |
| Via Rosario | 1.1 | 3 | 14786, 7235 |
| Via Vittorio Emanuele | 1.1 | 44 | 14858, 7147 |
| Via Giuseppe Verdi | 1.1 | 9 | 38730, 10360 |
| Via Giuseppe Mazzini | 1.1 | 7 | 14876, 7112 |
| senza nome | 1.1 | 17 | 30401, 24976 |
| senza nome | 1.1 | 8 | 32049, 26399 |
| senza nome | 1.1 | 6 | 32040, 26392 |
| Via Vincenzo Monti | 1.1 | 19 | 16302, 29041 |
| senza nome | 1.1 | 8 | 30326, 23055 |
| Via Dante Alighieri | 1.1 | 17 | 14968, 7313 |
| senza nome | 1.1 | 2 | 30202, 26944 |
| Via S'Ena | 1.1 | 12 | 39786, 25775 |
| Via Cristoforo Colombo | 1.1 | 2 | 14944, 7235 |
| Via Giuseppe Verdi | 1.1 | 8 | 38716, 10376 |
| senza nome | 1.1 | 4 | 9394, 24539 |
| Piazza degli Asfodeli | 1.1 | 6 | 25045, 22662 |
| senza nome | 1.1 | 7 | 30998, 25991 |
| Via Sebastiano Satta | 1.0 | 7 | 14883, 7210 |
| Via Giuseppe Mazzini | 1.0 | 31 | 14905, 7080 |
| Via Cristoforo Colombo | 1.0 | 17 | 14948, 7254 |
| Via Giuseppe Mazzini | 1.0 | 36 | 14855, 7106 |
| senza nome | 1.0 | 4 | 31049, 26009 |
| Via Rosario | 1.0 | 19 | 14774, 7264 |
| Via Rosario | 1.0 | 11 | 14807, 7232 |
| senza nome | 1.0 | 6 | 30934, 24977 |
| Via Vittorio Emanuele | 1.0 | 24 | 14830, 7134 |
| Via Carmelo | 1.0 | 4 | 14579, 7268 |
| Via Sadde | 1.0 | 12 | 31893, 29087 |
| senza nome | 1.0 | 3 | 30306, 25585 |
| senza nome | 1.0 | 19 | 7691, 16621 |
| senza nome | 1.0 | 3 | 7349, 28977 |
| senza nome | 1.0 | 6 | 32438, 26488 |
| Circonvallazione San Pietro | 1.0 | 1 | 38353, 10587 |
| senza nome | 1.0 | 10 | 30223, 26898 |
| Via Gavino Cocco | 1.0 | 23 | 30580, 25316 |
| Via Giuseppe Garibaldi | 1.0 | 2 | 38677, 10505 |
| Via Rosario | 1.0 | 23 | 14870, 7241 |
| Via Francesco Cossiga | 1.0 | 9 | 7161, 26293 |
| Via Istria | 1.0 | 5 | 39559, 25498 |
| Via Vincenzo Monti | 1.0 | 12 | 16300, 29066 |
| Via Giuseppe Garibaldi | 1.0 | 4 | 38801, 10485 |
| senza nome | 1.0 | 1 | 30552, 24534 |
| Via Umberto Primo | 1.0 | 5 | 38707, 10530 |
| Via Francesco Cossiga | 1.0 | 15 | 7218, 26455 |
| senza nome | 1.0 | 4 | 30261, 24797 |
| Via Vittorio Emanuele Secondo | 1.0 | 3 | 39520, 25701 |
| Corso Regina Margherita | 1.0 | 19 | 9038, 16260 |
| Via Francesco Cossiga | 0.9 | 10 | 7213, 26368 |
| Via Giuseppe Garibaldi | 0.9 | 8 | 38777, 10479 |
| Via Giuseppe Garibaldi | 0.9 | 7 | 38815, 10467 |
| Via Vittorio Emanuele Secondo | 0.9 | 2 | 39537, 25672 |
| Via Vittorio Emanuele Terzo | 0.9 | 2 | 30554, 25425 |
| Via Giuseppe Garibaldi | 0.9 | 9 | 38806, 10464 |
| Via Vittorio Emanuele Secondo | 0.9 | 8 | 39552, 25673 |
| Via Giuseppe Garibaldi | 0.9 | 2 | 38784, 10486 |
| senza nome | 0.9 | 33 | 7112, 16879 |
| Via Giuseppe Garibaldi | 0.9 | 6 | 38761, 10479 |
| Via Giuseppe Garibaldi | 0.9 | 8 | 38796, 10465 |
| Via Vittorio Emanuele Secondo | 0.9 | 5 | 39594, 25627 |
| Via Vittorio Emanuele Secondo | 0.8 | 1 | 39660, 25624 |
| Via Gavino Cocco | 0.8 | 6 | 30703, 25467 |
| Via Vincenzo Monti | 0.8 | 3 | 16278, 29026 |
| Via Gallura | 0.8 | 9 | 30758, 25512 |
| Via Mannu | 0.8 | 8 | 31924, 28477 |
| Via Roma | 0.8 | 2 | 16439, 29015 |
| Vicolo B di Via Leonardo Alagon | 0.8 | 8 | 30590, 25561 |
| Via Silvio Pellico | 0.8 | 28 | 30396, 25493 |
| Via Don Giovanni Minzoni | 0.8 | 8 | 39575, 25753 |
| Via Sirtica | 0.8 | 49 | 30540, 25545 |
| Via Giacomo Matteotti | 0.8 | 20 | 7264, 26243 |
| Via Arborea | 0.8 | 23 | 31906, 28408 |
| Via Domenico Alberto Azuni | 0.8 | 22 | 30480, 25222 |
| Vicolo Primo di Corso Umberto Primo | 0.8 | 8 | 31996, 28454 |
| Via Dante Alighieri | 0.8 | 4 | 39345, 25812 |
| Via Amsicora | 0.8 | 17 | 31946, 28570 |
| Via Regina Elena | 0.8 | 8 | 32046, 28538 |
| Via Giovanni Maria Angioi | 0.8 | 18 | 31999, 28426 |
| Via Giosuè Carducci | 0.8 | 7 | 30469, 25285 |
| Via Santa Sabina | 0.8 | 8 | 39383, 25769 |
| Via Aspromonte | 0.8 | 4 | 31954, 28548 |
| Vicolo Indipendenza | 0.8 | 6 | 32091, 28598 |
| Vicolo Secondo di Via Giorgio Asproni | 0.8 | 1 | 31902, 28483 |
| Via Vittorio Emanuele Secondo | 0.8 | 42 | 39470, 25835 |
| Via Giorgio Asproni | 0.8 | 13 | 31935, 28458 |
| Via Gaetano Donizetti | 0.8 | 3 | 30896, 25254 |
| Piazza Vittorio Emanuele Terzo | 0.8 | 7 | 32005, 28512 |
| Vico Secondo Regina Margherita | 0.8 | 12 | 39381, 25868 |
| Via Giuseppe Mazzini | 0.8 | 24 | 39571, 25673 |
| Via Iosto | 0.8 | 2 | 30402, 25655 |
| Via Limbudu | 0.8 | 2 | 39455, 25744 |
| Via Limbudu | 0.8 | 10 | 39458, 25756 |
| Via Monte Zebio | 0.8 | 4 | 39455, 25566 |
| Via Padre Luca | 0.8 | 62 | 39378, 25948 |
| Via Grazia Deledda | 0.8 | 13 | 16219, 29079 |
| senza nome | 0.8 | 1 | 31992, 28477 |
| Via Sebastiano Satta | 0.8 | 16 | 39526, 25630 |
| Largo Monsignor Emanuele Marongiu | 0.8 | 4 | 7470, 28801 |
| Via Domenico Millelire | 0.8 | 15 | 39505, 25699 |
| Via Sparviero | 0.8 | 14 | 39314, 25883 |
| Via Camillo Benso Conte di Cavour | 0.8 | 1 | 30415, 25180 |
| Via Dante Alighieri | 0.8 | 5 | 16262, 29114 |
| Via Giovanni Maria Angioi | 0.8 | 29 | 31961, 28493 |
| Via Torquato Tasso | 0.8 | 15 | 30455, 24941 |
| Via Giuseppe Grixoni | 0.8 | 6 | 30587, 25360 |
| Via Alessandro Manzoni | 0.8 | 11 | 30372, 25442 |
| Via Alberto La Marmora | 0.8 | 7 | 30316, 25377 |
| Via Giuseppe Grixoni | 0.8 | 62 | 30578, 25389 |
| Corso Umberto Primo | 0.8 | 24 | 39441, 25637 |
| Via San Leonardo | 0.8 | 9 | 7349, 28863 |
| Via Ichnusa | 0.8 | 22 | 39331, 25741 |
| Via Arrigo Goito | 0.8 | 28 | 39417, 25717 |
| Via Filippo Turati | 0.8 | 4 | 30092, 25209 |
| Via Nazario Sauro | 0.8 | 3 | 38794, 10571 |
| Via Antonio Gramsci | 0.8 | 10 | 7094, 26233 |
| Via San Martino | 0.8 | 22 | 39617, 25632 |
| Via Leonardo Alagon | 0.8 | 21 | 30614, 25672 |
| Via Piave | 0.8 | 5 | 32065, 28167 |
| Via Domenico Azuni | 0.8 | 17 | 31929, 28522 |
| Via Domenico Azuni | 0.8 | 5 | 31912, 28519 |
| Via Trieste | 0.8 | 3 | 28852, 8725 |
| Via Nuoro | 0.8 | 17 | 16177, 29194 |
| Via Eritrea | 0.8 | 10 | 30341, 25318 |
| Via Cristoforo Colombo | 0.8 | 8 | 22181, 29703 |
| Via Giuseppe Garibaldi | 0.8 | 27 | 39335, 25844 |
| Via Antonio Sanna | 0.8 | 11 | 29386, 22210 |
| Via Monte Zebio | 0.8 | 10 | 39411, 25618 |
| Via Daniele Manin | 0.8 | 36 | 30350, 25469 |
| Via Cirenaica | 0.8 | 14 | 30338, 25354 |
| Via Cirenaica | 0.8 | 4 | 30309, 25301 |
| Via Giovanni Ventitreesimo | 0.8 | 5 | 39816, 25586 |
| Via Santa Croce | 0.8 | 5 | 39407, 25885 |
| Vico Aldo Moro | 0.8 | 8 | 22126, 29696 |
| Vicolo di Via Alberto La Marmora | 0.8 | 7 | 30400, 25569 |
| Piazza Vittorio Emanuele Terzo | 0.8 | 7 | 32005, 28497 |
| Vicolo A di Via Nazionale | 0.8 | 5 | 38636, 10397 |
| Vico Secondo Regina Margherita | 0.8 | 6 | 39354, 25887 |
| Via Sirtica | 0.8 | 5 | 30547, 25549 |
| Via Cairoli | 0.8 | 6 | 39361, 25764 |
| Via Pastrengo | 0.8 | 22 | 39381, 25801 |
| Via Felice Cavallotti | 0.8 | 35 | 30387, 25246 |
| Via Felice Cavallotti | 0.8 | 11 | 30409, 25240 |
| Vicolo Primo di Via Giorgio Asproni | 0.8 | 8 | 31891, 28506 |
| Via Alghero | 0.8 | 42 | 30344, 25491 |
| Via Quattro Novembre | 0.8 | 8 | 39346, 25674 |
| Via Quattro Novembre | 0.8 | 9 | 39359, 25681 |
| Via Quattro Novembre | 0.8 | 7 | 38617, 10437 |
| Vicolo di Via Tripoli | 0.8 | 11 | 30256, 25322 |
| Vico Terzo di Via Mannu | 0.8 | 7 | 31859, 28418 |
| Via Camillo Benso Conte di Cavour | 0.8 | 7 | 39265, 25871 |
| Piazza Francesco Crispi | 0.8 | 3 | 39586, 25515 |
| Via Vincenzo Bellini | 0.8 | 4 | 30585, 25473 |
| Via Barone Mannu | 0.8 | 24 | 30431, 25536 |
| Via Barone Mannu | 0.8 | 21 | 30437, 25478 |
| Via Fratelli Cairoli | 0.8 | 18 | 30426, 25646 |
| Via Roma | 0.8 | 14 | 22195, 29753 |
| Via Ozieri | 0.8 | 5 | 16391, 28986 |
| Via San Martino | 0.8 | 12 | 39539, 25717 |
| Via Principe di Piemonte | 0.8 | 3 | 28952, 8726 |
| Via Principe di Piemonte | 0.8 | 10 | 28920, 8751 |
| Piazza Eleonora d'Arborea | 0.8 | 1 | 38835, 10436 |
| Via Maria Lucia Sechi | 0.8 | 1 | 30065, 25126 |
| Vicolo Margherita di Savoia | 0.8 | 10 | 32089, 28525 |
| Vicolo Margherita di Savoia | 0.8 | 4 | 32078, 28527 |
| Vicolo Margherita di Savoia | 0.8 | 18 | 32098, 28538 |
| Corso Umberto Primo | 0.8 | 1 | 16259, 29003 |
| Via Mercato | 0.8 | 3 | 16343, 29102 |
| Vicolo A Alessandro Volta | 0.8 | 13 | 30641, 25309 |
| Via Ospedale Civile | 0.8 | 15 | 30475, 25675 |
| Vicolo A Alessandro Volta | 0.8 | 13 | 30652, 25321 |
| Via Ospedale Civile | 0.8 | 10 | 30463, 25695 |
| Via Ichnusa | 0.8 | 14 | 39346, 25750 |
| Via Ichnusa | 0.8 | 41 | 39383, 25701 |
| Via Michelangelo Buonarroti | 0.8 | 5 | 7218, 26186 |
| Via Vittorio Emanuele Secondo | 0.8 | 4 | 39486, 25782 |
| senza nome | 0.8 | 7 | 29562, 22396 |
| senza nome | 0.8 | 8 | 29587, 22410 |
| Via Alessandro Manzoni | 0.8 | 7 | 7241, 26274 |
| Vicolo di Via Quattro Novembre | 0.8 | 2 | 38652, 10403 |
| Via Leonardo Tola | 0.8 | 9 | 30480, 25446 |
| Via Nuoro | 0.8 | 26 | 30507, 25372 |
| Vicolo di Via Rosario | 0.8 | 6 | 30444, 25220 |
| Via Pasquale Tola | 0.8 | 12 | 30521, 25353 |
| Via Gallura | 0.8 | 23 | 30736, 25469 |
| Via Camillo Benso Conte di Cavour | 0.8 | 7 | 16411, 29012 |
| senza nome | 0.8 | 7 | 31989, 28577 |
| Via Francesco Petrarca | 0.8 | 0 | 30327, 24673 |
| Via Francesco Petrarca | 0.8 | 17 | 30340, 24706 |
| Via Regina Margherita | 0.8 | 23 | 39444, 25734 |
| Via Alessandro Manzoni | 0.8 | 6 | 30352, 25618 |
| Via Alessandro Manzoni | 0.8 | 13 | 30370, 25645 |
| Via Silvio Pellico | 0.8 | 8 | 30410, 25517 |
| Via Ugo Foscolo | 0.8 | 6 | 7374, 26340 |
| Via Cagliari | 0.8 | 20 | 38881, 10362 |
| Via Giovanni Battista Campesi | 0.8 | 1 | 38846, 10280 |
| Via Camillo Benso Conte di Cavour | 0.8 | 14 | 30439, 25185 |
| Via Giuseppe Garibaldi | 0.8 | 5 | 38626, 10530 |
| Via Nazario Sauro | 0.8 | 7 | 38804, 10564 |
| Via Tiberio Gracco | 0.8 | 26 | 39478, 25612 |
| Via Sebastiano Satta | 0.8 | 6 | 39555, 25619 |
| Via Goffredo Mameli | 0.8 | 24 | 32042, 28243 |
| Via Santa Croce | 0.8 | 16 | 39384, 25903 |
| Via Regina Margherita | 0.8 | 10 | 39481, 25674 |
| Via Giuseppe Garibaldi | 0.8 | 14 | 38636, 10509 |
| Via Regina Margherita | 0.8 | 19 | 39461, 25676 |
| Via Giuseppe Garibaldi | 0.8 | 8 | 38647, 10503 |
| Via Giovanni Maria Angioi | 0.8 | 3 | 32000, 28404 |
| Corso Umberto Primo | 0.8 | 14 | 39423, 25675 |
| Via Regina Margherita | 0.8 | 34 | 39480, 25635 |
| Via Giovanni Maria Angioi | 0.8 | 9 | 32022, 28404 |
| Via Domenico Alberto Azuni | 0.8 | 41 | 7307, 26272 |
| Via Andrea Salis Solinas | 0.8 | 4 | 30557, 25471 |
| Via Antonio Gramsci | 0.8 | 8 | 7112, 26247 |
| Viale Guglielmo Marconi | 0.8 | 20 | 39235, 25886 |
| Via Sirtica | 0.8 | 11 | 30549, 25596 |
| Piazza del Popolo | 0.8 | 8 | 38806, 10380 |
| Via Armando Diaz | 0.8 | 8 | 38739, 10503 |
| Vicolo Undici Febbraio | 0.8 | 6 | 29031, 8678 |
| Via Regina Elena | 0.8 | 9 | 32039, 28610 |
| Via Enrico Fermi | 0.8 | 9 | 15039, 7261 |
| Via Nazionale | 0.8 | 4 | 38931, 10409 |
| Via Giuseppe Calvia | 0.8 | 12 | 16147, 29176 |
| Via Ospedale Civile | 0.8 | 17 | 30500, 25690 |
| Via Santa Sabina | 0.8 | 14 | 39406, 25750 |
| Via Leonardo Alagon | 0.8 | 9 | 30565, 25501 |
| Via Amerigo Vespucci | 0.8 | 19 | 16209, 29146 |
| Via Santa Sabina | 0.8 | 12 | 39388, 25745 |
| Via Ospedale Civile | 0.8 | 14 | 30534, 25650 |
| Via Arborea | 0.8 | 21 | 39416, 25773 |
| Corso Umberto Primo | 0.8 | 4 | 16190, 29162 |
| Via Arborea | 0.8 | 5 | 39434, 25788 |
| Vicolo B di Piazza Dante Alighieri | 0.8 | 22 | 38825, 10408 |
| Via Giuseppe Mazzini | 0.8 | 3 | 28969, 8784 |
| Via Pasquale Tola | 0.8 | 21 | 30551, 25388 |
| senza nome | 0.8 | 8 | 30230, 25273 |
| Via Alberto Lamarmora | 0.8 | 31 | 31950, 28361 |
| Via Sebastiano Satta | 0.8 | 7 | 39641, 25579 |
| Piazza Eleonora d'Arborea | 0.8 | 12 | 38822, 10445 |
| Vicolo di Via Paolo Sanna | 0.8 | 1 | 38498, 10297 |
| Via Indipendenza | 0.8 | 1 | 32129, 28560 |
| Via Pasquale Tola | 0.8 | 16 | 30580, 25400 |
| Via Monte Zebio | 0.8 | 4 | 39430, 25597 |
| Via Monte Zebio | 0.8 | 4 | 39439, 25571 |
| Via Sassari | 0.8 | 3 | 7221, 26306 |
| Vicolo di Piazza del Popolo | 0.8 | 5 | 38857, 10364 |
| Via San Matteo | 0.8 | 1 | 14883, 7194 |
| Via Spanu | 0.8 | 7 | 22226, 29688 |
| senza nome | 0.8 | 9 | 30556, 25488 |
| Via Padre Luca | 0.8 | 27 | 39402, 25910 |
| Via Amsicora | 0.8 | 2 | 30292, 25302 |
| Corso Umberto Primo | 0.8 | 13 | 39338, 25711 |
| Via Tiberio Gracco | 0.8 | 31 | 39483, 25581 |
| senza nome | 0.8 | 1 | 31958, 28423 |
| Via Giuseppe Mazzini | 0.8 | 20 | 16236, 29136 |
| Via Risorgimento | 0.8 | 9 | 31989, 28619 |
| Via Bengasi | 0.8 | 8 | 30426, 25224 |
| Via Giuseppe Mannu | 0.8 | 16 | 39510, 25874 |
| Via San Martino | 0.8 | 4 | 39603, 25642 |
| Vicolo di Via Ventiquattro Maggio | 0.8 | 9 | 38908, 10368 |
| Vicolo di Via Ventiquattro Maggio | 0.8 | 9 | 38934, 10371 |
| Via Arrigo Goito | 0.8 | 1 | 39388, 25719 |
| Via Pastorino | 0.8 | 5 | 30132, 25413 |
| Via Monte Zebio | 0.8 | 6 | 39462, 25576 |
| Via Maria Ena | 0.8 | 8 | 7172, 26270 |
| Via Giuseppe Garibaldi | 0.8 | 4 | 39323, 25807 |
| Via Roma | 0.8 | 9 | 7373, 28811 |
| Via Roma | 0.8 | 3 | 7374, 28851 |
| Via Limbara | 0.8 | 4 | 30652, 25351 |
| Via Limbara | 0.8 | 15 | 30699, 25410 |
| Via Alberto Lamarmora | 0.8 | 4 | 31846, 28390 |
| Via Alberto Lamarmora | 0.8 | 4 | 31838, 28387 |
| Via San Sebastiano | 0.8 | 1 | 28849, 8842 |
| senza nome | 0.8 | 25 | 30218, 25314 |
| Via Tiberio Gracco | 0.8 | 43 | 39560, 25526 |
| Via Tiberio Gracco | 0.8 | 5 | 39531, 25529 |
| Via Ospedale Civile | 0.8 | 14 | 30541, 25678 |
| Via Regina Elena | 0.8 | 13 | 32031, 28565 |
| Via Regina Elena | 0.8 | 3 | 32089, 28544 |
| Via Francesco Pais Serra | 0.8 | 17 | 30438, 25337 |
| Via Francesco Pais Serra | 0.8 | 11 | 30477, 25341 |
| Via Dante Alighieri | 0.8 | 19 | 39366, 25797 |
| Via Nazionale | 0.8 | 8 | 38744, 10427 |
| Via Nazionale | 0.8 | 11 | 38742, 10399 |
| Via Vittorio Veneto | 0.8 | 53 | 14900, 7146 |
| Via San Timoteo | 0.8 | 3 | 8913, 16397 |
| Via Quattro Novembre | 0.8 | 13 | 38735, 10374 |
| Via Mercato | 0.8 | 15 | 30473, 25500 |
| Via Mercato | 0.8 | 26 | 30460, 25514 |
| Via Santa Croce | 0.8 | 41 | 39336, 25944 |
| Via Brigata Sassari | 0.8 | 3 | 16250, 29188 |
| Via Andrea Salis Solinas | 0.8 | 7 | 30521, 25646 |
| Via Ichnusa | 0.8 | 11 | 39427, 25694 |
| Via Giorgio Asproni | 0.8 | 7 | 30482, 25606 |
| Via Giuseppe Mazzini | 0.8 | 13 | 39523, 25746 |
| Via Sparviero | 0.8 | 13 | 39332, 25880 |
| Via Monsignor Giovanni Bua | 0.8 | 7 | 38838, 10530 |
| Via Alessandro Manzoni | 0.8 | 48 | 30385, 25504 |
| Via Cagliari | 0.8 | 28 | 32000, 28644 |
| Via Arborea | 0.8 | 17 | 39439, 25858 |
| Via Limbudu | 0.8 | 7 | 39430, 25761 |
| Via Amsicora | 0.8 | 4 | 7413, 28663 |
| Via Amsicora | 0.8 | 8 | 7404, 28687 |
| Via San Sebastiano | 0.8 | 6 | 28848, 8816 |
| senza nome | 0.8 | 3 | 7156, 28883 |
| Via Andrea Cordedda | 0.8 | 15 | 7240, 26402 |
| Via Arborea | 0.8 | 44 | 31891, 28414 |
| Via Torquato Tasso | 0.8 | 6 | 30475, 24952 |
| Via Cairoli | 0.8 | 2 | 32024, 28514 |
| Via Armando Diaz | 0.8 | 2 | 30298, 25349 |
| Via Armando Diaz | 0.8 | 2 | 30280, 25327 |
| Via Giacomo Leopardi | 0.8 | 8 | 14120, 21106 |
| Vicolo A di Via Giorgio Asproni | 0.8 | 9 | 30464, 25599 |
| Via Giacomo Leopardi | 0.8 | 33 | 14915, 7250 |
| Via Solferino | 0.8 | 24 | 37795, 25593 |
| Via Quattro Novembre | 0.8 | 3 | 39368, 25658 |
| Via Vincenzo Bellini | 0.8 | 8 | 15011, 7253 |
| Via Nazionale | 0.8 | 2 | 38922, 10402 |
| Corso Umberto Primo | 0.8 | 3 | 16191, 29096 |
| Via Margherita di Savoia | 0.8 | 7 | 32088, 28511 |
| Via Margherita di Savoia | 0.8 | 8 | 32061, 28515 |
| Vicolo di Via Barone Mannu | 0.8 | 9 | 30418, 25459 |
| Vico di Via San Matteo | 0.8 | 8 | 8799, 16373 |
| Via Bainzu Cossiga | 0.8 | 7 | 15172, 7354 |
| Via Sebastiano Satta | 0.8 | 1 | 39519, 25659 |
| Via Capitano Idda | 0.8 | 2 | 7358, 26380 |
| Via Domenico Alberto Azuni | 0.8 | 4 | 7229, 26240 |
| Via Eleonora D'Arborea | 0.8 | 5 | 28836, 8753 |
| Via delle Chiudende | 0.8 | 10 | 29328, 22548 |
| Via Giuseppe Garibaldi | 0.8 | 4 | 28866, 8760 |
| Vicolo di Piazza Eleonora d'Arborea | 0.8 | 5 | 38818, 10431 |
| Vicolo A di Piazza Dante Alighieri | 0.8 | 2 | 38857, 10431 |
| Via Giovanni Siotto Pintor | 0.8 | 26 | 8847, 16360 |
| Via Martini | 0.8 | 28 | 8779, 16428 |
| Via Martini | 0.8 | 23 | 8775, 16405 |
| Via Giovanni Siotto Pintor | 0.8 | 8 | 8855, 16333 |
| Vicolo di Via Municipio | 0.8 | 5 | 14082, 21003 |
| Via Trieste | 0.8 | 7 | 28854, 8681 |
| Via Giuseppe Verdi | 0.8 | 1 | 7223, 26271 |
| Via Sparviero | 0.8 | 20 | 39319, 25837 |
| Piazza Santa Croce | 0.8 | 11 | 14089, 20963 |
| Via Santa Croce | 0.8 | 5 | 22268, 29697 |
| Via Comita | 0.8 | 3 | 14110, 21029 |
| Via Santo Spirito | 0.8 | 8 | 39661, 25584 |
| Vicolo di Via Giuseppe Musio | 0.8 | 15 | 30467, 25707 |
| Via Gorizia | 0.8 | 4 | 38734, 10316 |
| Via Monte Zebio | 0.8 | 12 | 39413, 25646 |
| Via Monte Zebio | 0.8 | 3 | 39390, 25674 |
| Via Manunta | 0.8 | 32 | 8813, 16424 |
| Via Generale Sanna | 0.8 | 7 | 28896, 8676 |
| Via Generale Sanna | 0.8 | 6 | 28906, 8659 |
| Via Giuseppe Garibaldi | 0.8 | 24 | 7447, 28651 |
| Via Giuseppe Verdi | 0.8 | 5 | 38592, 10396 |
| Via Quintino Sella | 0.8 | 18 | 30489, 25600 |
| Via Derna | 0.8 | 8 | 30465, 25261 |
| Via Sarra | 0.8 | 2 | 8666, 16588 |
| Via Giuseppe Garibaldi | 0.8 | 13 | 39308, 25783 |
| Via Trieste | 0.8 | 11 | 38947, 10423 |
| Via Trieste | 0.8 | 10 | 38859, 10416 |
| Via Camillo Benso Conte di Cavour | 0.8 | 14 | 39303, 25841 |
| Via Trento | 0.8 | 2 | 38936, 10262 |
| Vicolo primo Aspromonte | 0.8 | 24 | 31909, 28556 |
| Via Margherita di Savoia | 0.8 | 17 | 32149, 28499 |
| Via Pasquale Tola | 0.8 | 13 | 16304, 29010 |
| Via Regina Margherita | 0.8 | 1 | 39425, 25732 |
| Via Don Felis | 0.8 | 32 | 8991, 16360 |
| Via Piave | 0.8 | 27 | 14922, 7148 |
| Via Cernaia | 0.8 | 10 | 39630, 25644 |
| Via Solferino | 0.8 | 2 | 37804, 25607 |
| Via Sant'Elena | 0.8 | 2 | 28984, 8755 |
| Via Isonzo | 0.8 | 3 | 14873, 7146 |
| Via Sant'Elena | 0.8 | 6 | 28952, 8765 |
| Piazza Decastro | 0.8 | 2 | 9062, 16282 |
| Via Santa Caterina | 0.8 | 14 | 9081, 16247 |
| Via Trento | 0.8 | 3 | 28883, 8681 |
| Via Fratelli Bandiera | 0.8 | 8 | 14842, 7181 |
| Via Regina Margherita | 0.8 | 8 | 16230, 29059 |
| Via Santa Sabina | 0.8 | 26 | 39395, 25816 |
| Via Fratelli Bandiera | 0.8 | 21 | 14817, 7168 |
| Via San Giacomo | 0.8 | 11 | 37736, 25632 |
| Via Giuseppe Garibaldi | 0.8 | 6 | 38654, 10514 |
| Via Regina Margherita | 0.8 | 16 | 16252, 29049 |
| Via Regina Margherita | 0.8 | 6 | 16244, 29072 |
| Via Gavino De Lunas | 0.8 | 9 | 29431, 22299 |
| Via Ludovico Ariosto | 0.8 | 11 | 38378, 10397 |
| Vicolo B di Via Nazionale | 0.8 | 5 | 38658, 10415 |
| Via Giorgio Asproni | 0.8 | 22 | 30477, 25618 |
| Vicolo B di Via Nazionale | 0.8 | 4 | 38682, 10421 |
| Vicolo B di Via Nazionale | 0.8 | 10 | 38664, 10423 |
| Via Giorgio Asproni | 0.8 | 2 | 30446, 25596 |
| senza nome | 0.8 | 2 | 32018, 28595 |
| Via Regina Margherita | 0.8 | 11 | 39506, 25617 |
| Via Villanova | 0.8 | 14 | 8535, 16586 |
| Via Regina Margherita | 0.8 | 7 | 39496, 25647 |
| Via Monsignore Agostino Saba | 0.8 | 4 | 30377, 25630 |
| senza nome | 0.8 | 6 | 32021, 28633 |
| Via Villanova | 0.8 | 36 | 8547, 16563 |
| Via Vittorio Emanuele | 0.8 | 11 | 7434, 28700 |
| Via Regina Elena | 0.8 | 18 | 32053, 28584 |
| Via Siotto Pintor | 0.8 | 10 | 30412, 25692 |
| Viale Ennio Porrino | 0.8 | 22 | 14986, 7205 |
| Via Giovanni Maria Angioy | 0.8 | 11 | 28957, 8809 |
| Viale Ennio Porrino | 0.8 | 1 | 15020, 7219 |
| senza nome | 0.8 | 10 | 8857, 16546 |
| Viale Ennio Porrino | 0.8 | 3 | 15050, 7252 |
| Vico di Via Don Felis | 0.8 | 23 | 8943, 16403 |
| Via Risorgimento | 0.8 | 4 | 31973, 28536 |
| Via Francesco Petrarca | 0.8 | 15 | 16306, 29524 |
| Via Nazionale | 0.8 | 20 | 38847, 10377 |
| Via Tirso | 0.8 | 6 | 16255, 29086 |
| Via Cagliari | 0.8 | 1 | 16178, 29074 |
| Via Cagliari | 0.8 | 6 | 16198, 29026 |
| senza nome | 0.8 | 8 | 39615, 25589 |
| Via Belvedere | 0.8 | 3 | 39204, 25960 |
| Vicolo A Giovanni Maria Angioi | 0.8 | 8 | 30491, 25500 |
| Vico Secondo Regina Margherita | 0.8 | 1 | 39354, 25865 |
| Via Alghero | 0.8 | 7 | 30365, 25499 |
| Via La Marmora | 0.8 | 7 | 28939, 8700 |
| Via Santa Vittoria | 0.8 | 9 | 7218, 26394 |
| Via Santa Vittoria | 0.8 | 4 | 7226, 26376 |
| Via San Luigi | 0.8 | 68 | 14759, 7153 |
| Via Galileo Galilei | 0.8 | 13 | 8497, 16323 |
| Via Camillo Benso Conte di Cavour | 0.8 | 13 | 38635, 10339 |
| Vico San Matteo | 0.8 | 10 | 8747, 16389 |
| Via Cagliari | 0.8 | 5 | 16210, 29041 |
| Viale Guglielmo Marconi | 0.8 | 2 | 39200, 25921 |
| Via Iosto | 0.8 | 14 | 8619, 16552 |
| Vicolo Terzo di Corso Umberto Primo | 0.8 | 25 | 32021, 28426 |
| Via Domenico Millelire | 0.8 | 2 | 39476, 25722 |
| Vico di Via Pietro Salis | 0.8 | 11 | 8913, 16494 |
| Via Vittorio Veneto | 0.8 | 16 | 14908, 7129 |
| Via Brigata Sassari | 0.8 | 8 | 8865, 16321 |
| Via Rosario | 0.8 | 8 | 30471, 25188 |
| Via Roma | 0.8 | 14 | 39518, 25592 |
| Via Francesco Usai | 0.8 | 20 | 22195, 29677 |
| Via Sant'Elena | 0.8 | 14 | 28887, 8708 |
| Via Ventiquattro Maggio | 0.8 | 4 | 38887, 10325 |
| Via Ventiquattro Maggio | 0.8 | 22 | 38888, 10346 |
| Via Ospedale Civile | 0.8 | 14 | 30510, 25678 |
| Corso Umberto Primo | 0.8 | 4 | 16154, 29094 |
| Corso Umberto Primo | 0.8 | 11 | 16073, 29239 |
| Via Sassari | 0.8 | 5 | 30669, 25269 |
| Via Michelangelo Pira | 0.8 | 8 | 29361, 22184 |
| Via Grazia Deledda | 0.8 | 15 | 38929, 10621 |
| Via Amsicora | 0.8 | 5 | 7345, 28829 |
| Via Antonio Gramsci | 0.8 | 4 | 14966, 6982 |
| Via Regina Elena | 0.8 | 16 | 8882, 16457 |
| Via Goceano | 0.8 | 17 | 30618, 25380 |
| Via Mannu | 0.8 | 22 | 31891, 28453 |
| Via Le Grazie | 0.8 | 20 | 30326, 25606 |
| Via Ventiquattro Maggio | 0.8 | 8 | 28857, 8793 |
| Via Gorizia | 0.8 | 3 | 38693, 10322 |
| Via Cesare Battisti | 0.8 | 19 | 28922, 8766 |
| Via Capitano Salvatore Cossu | 0.8 | 7 | 16190, 7128 |
| Vicolo A di Via Leonardo Alagon | 0.8 | 3 | 30617, 25648 |
| Via Daniele Manin | 0.8 | 36 | 30376, 25535 |
| Via Niccolò Ferracciu | 0.8 | 19 | 30470, 25636 |
| Via Amsicora | 0.8 | 21 | 31970, 28589 |
| Via Alessandro Manzoni | 0.8 | 10 | 16323, 29059 |
| Via La Marmora | 0.8 | 5 | 28909, 8709 |
| Via Trieste | 0.8 | 29 | 16079, 29360 |
| Vicolo A di Via Camillo Benso Conte di Cavour | 0.8 | 7 | 30443, 25153 |
| Via Centrale | 0.8 | 25 | 37777, 25617 |
| Vicolo di Piazza del Popolo | 0.8 | 2 | 38865, 10377 |
| Via Fratelli Cairoli | 0.8 | 9 | 30417, 25626 |
| senza nome | 0.8 | 4 | 39543, 25613 |
| Via San Giacomo | 0.8 | 7 | 37741, 25618 |
| Via Pedru Pisurzi | 0.8 | 55 | 37792, 25634 |
| Via Sassari | 0.8 | 3 | 7250, 26302 |
| senza nome | 0.8 | 4 | 39515, 25631 |
| Via Lachesos | 0.8 | 24 | 16359, 28959 |
| Via Gorizia | 0.8 | 10 | 38783, 10313 |
| Via Pedru Pisurzi | 0.8 | 32 | 37790, 25651 |
| Via Arrio | 0.8 | 20 | 8768, 16569 |
| Via Monsignor Giovanni Bua | 0.8 | 2 | 38863, 10511 |
| Via Don Felis | 0.8 | 8 | 8937, 16385 |
| Via Nuoro | 0.8 | 19 | 16162, 29207 |
| Vicolo B di Via Nazionale | 0.8 | 8 | 38686, 10406 |
| Via Sebastiano Satta | 0.8 | 21 | 39573, 25585 |
| Via Sebastiano Satta | 0.8 | 19 | 39575, 25596 |
| Via Sant'Elena | 0.8 | 9 | 28898, 8736 |
| Via Dante Alighieri | 0.8 | 3 | 30506, 24927 |
| Via Ospedale Civile | 0.8 | 12 | 30556, 25652 |
| Via Limbara | 0.8 | 25 | 30682, 25372 |
| Via Padre Luca | 0.8 | 9 | 39454, 25876 |
| Vicolo A di Via Nazionale | 0.8 | 9 | 38646, 10421 |
| Vicolo A di Via Nazionale | 0.8 | 6 | 38648, 10430 |
| Vicolo A di Via Nazionale | 0.8 | 15 | 38632, 10429 |
| Via Convento | 0.8 | 47 | 8765, 16677 |
| Via Gavino De Lunas | 0.8 | 19 | 29472, 22341 |
| Via Daniele Manin | 0.8 | 5 | 30344, 25399 |
| Via Nazario Sauro | 0.8 | 5 | 38818, 10557 |
| Via Domenico Alberto Azuni | 0.8 | 3 | 30503, 25200 |
| Via Nazario Sauro | 0.8 | 5 | 38813, 10558 |
| Via Mattatoio | 0.8 | 5 | 38765, 10308 |
| Via Regina Elena | 0.8 | 7 | 32057, 28558 |
| Vicolo Secondo di Corso Umberto Primo | 0.8 | 14 | 32014, 28439 |
| Via Luigi Galvani | 0.8 | 8 | 30671, 25380 |
| Vicolo di Piazza Eleonora d'Arborea | 0.8 | 4 | 38816, 10425 |
| Via Roma | 0.8 | 4 | 7391, 28879 |
| senza nome | 0.8 | 1 | 30544, 25614 |
| Piazza San Sebastiano | 0.8 | 5 | 39003, 10354 |
| Via San Martino | 0.8 | 8 | 7395, 28740 |
| Via San Martino | 0.8 | 11 | 7403, 28752 |
| Via Roma | 0.8 | 12 | 7396, 28834 |
| Via Coatit | 0.8 | 8 | 30536, 25481 |
| Via Roma | 0.8 | 4 | 39561, 25558 |
| Via Camillo Benso Conte di Cavour | 0.8 | 12 | 39275, 25903 |
| Via Giosuè Carducci | 0.8 | 3 | 38332, 10358 |
| Via Padre Luca | 0.8 | 20 | 39489, 25727 |
| Via Santa Caterina | 0.8 | 9 | 16324, 29081 |
| Via Milano | 0.8 | 6 | 15871, 29433 |
| Via Villanova | 0.8 | 42 | 8627, 16561 |
| Via Cagliari | 0.8 | 10 | 16174, 28979 |
| Piazza Camillo Benso Conte di Cavour | 0.8 | 5 | 7275, 26328 |
| Via Arrio | 0.8 | 37 | 8785, 16512 |
| Via Sebastiano Satta | 0.8 | 1 | 39688, 25583 |
| Via Paolo Sanna | 0.8 | 5 | 38489, 10323 |
| Via Sebastiano Mulas | 0.8 | 19 | 14211, 21161 |
| Via Giovanni Pascoli | 0.8 | 12 | 30432, 24897 |
| Via Marco Polo | 0.8 | 16 | 14985, 7234 |
| Via Trieste | 0.8 | 2 | 39036, 10400 |
| Via Giuseppe Mazzini | 0.8 | 6 | 39579, 25684 |
| Via Giovanni Maria Angioi | 0.8 | 10 | 31987, 28508 |
| Vicolo A di Via Domenico Alberto Azuni | 0.8 | 2 | 30457, 25207 |
| Via Mercato | 0.8 | 6 | 30486, 25448 |
| Via Roma | 0.8 | 14 | 39642, 25535 |
| Via Enrico Fermi | 0.8 | 5 | 39842, 25530 |
| Via Cairoli | 0.8 | 6 | 39347, 25782 |
| Via Vincenzo Bellini | 0.8 | 5 | 30603, 25483 |
| Via Arborea | 0.8 | 6 | 31979, 28440 |
| Via Domenico Alberto Azuni | 0.8 | 7 | 38723, 10426 |
| Via Sassari | 0.8 | 11 | 38891, 10436 |
| Via Coatit | 0.8 | 12 | 30628, 25460 |
| Via Gabriele D'Annunzio | 0.8 | 24 | 30433, 24947 |
| Via Armando Diaz | 0.8 | 4 | 38705, 10511 |
| Via Padre Luca | 0.8 | 15 | 39479, 25763 |
| Via Enrico Fermi | 0.8 | 22 | 15019, 7231 |
| Via San Martino | 0.8 | 12 | 7454, 28774 |
| Via Luigi Camboni | 0.8 | 28 | 8612, 16521 |
| Via Alessandro Manzoni | 0.8 | 21 | 14912, 7260 |
| Via Bengasi | 0.8 | 6 | 30440, 25249 |
| senza nome | 0.8 | 3 | 7165, 28889 |
| Via Gioacchino Rossini | 0.8 | 15 | 38510, 10479 |
| Via Venti Settembre | 0.8 | 59 | 14802, 7155 |
| Via Trieste | 0.8 | 11 | 38920, 10429 |
| Via Giacomo Leopardi | 0.8 | 27 | 14961, 7279 |
| Via Villanova | 0.8 | 12 | 8711, 16473 |
| Via Amsicora | 0.8 | 2 | 7420, 28630 |
| Via Cesare Battisti | 0.8 | 31 | 14903, 7106 |
| Via Mannu | 0.8 | 2 | 8964, 16330 |
| Via Agordat | 0.8 | 14 | 30738, 25510 |
| Via Gallura | 0.8 | 9 | 30721, 25403 |
| Via Gaspare Leoni | 0.8 | 10 | 31931, 28495 |
| Via Mannu | 0.8 | 31 | 8981, 16342 |
| Piazza Sant'Agostino | 0.8 | 1 | 30787, 25576 |
| Via Don Giovanni Minzoni | 0.8 | 6 | 39750, 25813 |
| Via Regina Elena | 0.8 | 5 | 30432, 25614 |
| Via Galileo Galilei | 0.8 | 22 | 14917, 7164 |
| Via Gavino Contini | 0.8 | 10 | 7171, 26167 |
| Via Aspromonte | 0.8 | 5 | 31921, 28549 |
| Vicolo di Piazza Eleonora d'Arborea | 0.8 | 1 | 38808, 10409 |
| Vicolo di Piazza Eleonora d'Arborea | 0.8 | 3 | 38817, 10412 |
| Via Domenico Alberto Azuni | 0.8 | 2 | 28926, 8682 |
| Via Capitano Salvatore Cossu | 0.8 | 17 | 16131, 7153 |
| Via Sassari | 0.8 | 22 | 30641, 25285 |
| Via Efisio Contini | 0.8 | 20 | 7265, 26368 |
| Via Vittorio Veneto | 0.8 | 4 | 38777, 10468 |
| Vicolo di Via Tripoli | 0.8 | 8 | 30254, 25347 |
| Via Domenico Alberto Azuni | 0.8 | 4 | 30488, 25186 |
| Via Pietro Salis | 0.8 | 13 | 9026, 16420 |
| Via Alessandro Volta | 0.8 | 7 | 30582, 25294 |
| Via Vittorio Veneto | 0.8 | 9 | 38776, 10460 |
| Via Tiberio Gracco | 0.8 | 9 | 39509, 25559 |
| Via Alessandro Manzoni | 0.8 | 9 | 30378, 25593 |
| Via Alessandro Manzoni | 0.8 | 28 | 22256, 29739 |
| Via Antonio Segni | 0.8 | 13 | 39573, 25477 |
| senza nome | 0.8 | 6 | 7460, 28696 |
| Via San Giacomo | 0.8 | 4 | 37720, 25641 |
| Via Alberto Lamarmora | 0.8 | 36 | 14828, 7222 |
| Traversa di Via Montegrappa | 0.8 | 9 | 7963, 16742 |
| Traversa di Via Montegrappa | 0.8 | 8 | 7938, 16755 |
| Via Umberto Primo | 0.8 | 16 | 28931, 8785 |
| Via Vittorio Emanuele Secondo | 0.8 | 39 | 39451, 25832 |
| Via Antonio Migheli | 0.8 | 7 | 39048, 10350 |
| Via Isonzo | 0.8 | 31 | 14908, 7116 |
| Via San Timoteo | 0.8 | 3 | 8886, 16405 |
| Via Fratelli Cervi | 0.8 | 3 | 15051, 6866 |
| Via Sarra | 0.8 | 9 | 8574, 16431 |
| Via Amsicora | 0.8 | 18 | 14789, 7113 |
| Via Venti Settembre | 0.8 | 61 | 14781, 7160 |
| Via Torres | 0.8 | 15 | 14122, 21072 |
| Via Solferino | 0.8 | 11 | 37830, 25621 |
| Via Luigi Camboni | 0.8 | 5 | 8668, 16450 |
| Via Roma | 0.8 | 9 | 22224, 29755 |
| Via Giosuè Carducci | 0.8 | 12 | 30449, 25274 |
| Via Sardegna | 0.8 | 1 | 16368, 29026 |
| Via Francesco Usai | 0.8 | 4 | 22205, 29658 |
| Via Giuseppe Verdi | 0.8 | 3 | 38656, 10387 |
| Via Giuseppe Verdi | 0.8 | 12 | 38626, 10376 |
| Via Marco Polo | 0.8 | 5 | 14963, 7229 |
| Via al Castello | 0.8 | 17 | 14773, 7095 |
| Piazza Medaglia d'Oro Nuccio Floris | 0.8 | 8 | 38654, 10455 |
| Via Giuseppe Mazzini | 0.8 | 5 | 38759, 10338 |
| Via Camillo Benso Conte di Cavour | 0.8 | 4 | 39245, 25914 |
| Via Fonte Zaccaria | 0.8 | 22 | 9018, 16391 |
| Vicolo di Piazza Eleonora d'Arborea | 0.8 | 5 | 38823, 10421 |
| Via Santa Croce | 0.8 | 3 | 28934, 8672 |
| Vicolo A di Piazza Dante Alighieri | 0.8 | 21 | 38835, 10404 |
| Via Ugo Foscolo | 0.8 | 3 | 14983, 7311 |
| Vicolo A di Via Alessandro Volta | 0.8 | 16 | 30604, 25304 |
| Via Indipendenza | 0.8 | 28 | 39478, 25890 |
| Via Santa Croce | 0.8 | 4 | 28911, 8641 |
| Via Santa Sabina | 0.8 | 7 | 39398, 25770 |
| Via Ferdinando Magellano | 0.8 | 20 | 14915, 7202 |
| Via San Matteo | 0.8 | 12 | 8895, 16340 |
| Vico Primo Regina Margherita | 0.8 | 44 | 39260, 25972 |
| Via Europa | 0.8 | 7 | 39028, 10667 |
| Via Giovanni Siotto Pintor | 0.8 | 15 | 8786, 16358 |
| Via Antonio Segni | 0.8 | 12 | 14920, 6972 |
| Via Antonio Segni | 0.8 | 8 | 14905, 6964 |
| Via Antonio Segni | 0.8 | 9 | 14940, 6984 |
| Via Galileo Galilei | 0.8 | 15 | 30493, 25475 |
| Vicolo A di Via Alessandro Volta | 0.8 | 4 | 30614, 25286 |
| Piazza San Sebastiano | 0.8 | 1 | 39014, 10369 |
| Via Regina Elena | 0.8 | 16 | 8833, 16481 |
| Piazza San Sebastiano | 0.8 | 12 | 38999, 10343 |
| Piazza San Sebastiano | 0.8 | 13 | 38976, 10353 |
| Viale Ennio Porrino | 0.8 | 20 | 15021, 7204 |
| Via Giovanni Maria Angioy | 0.8 | 10 | 28942, 8822 |
| Via Camillo Benso Conte di Cavour | 0.8 | 6 | 38768, 10349 |
| Via Dante Alighieri | 0.8 | 14 | 39379, 25835 |
| Via Silvio Pellico | 0.8 | 15 | 16276, 29068 |
| Via Quattro Novembre | 0.8 | 5 | 38763, 10389 |
| Via Gallura | 0.8 | 5 | 30725, 25432 |
| Via Tempio | 0.8 | 6 | 30317, 25490 |
| Via Camillo Benso Conte di Cavour | 0.8 | 5 | 30402, 25141 |
| Via Piave | 0.8 | 4 | 8488, 16578 |
| Via Ingegnere Giovanni Tola | 0.8 | 3 | 30800, 25075 |
| Via Giuseppe Mazzini | 0.8 | 11 | 22217, 29720 |
| Via Pastorino | 0.8 | 8 | 30159, 25375 |
| Vicolo di Viale Guglielmo Marconi | 0.8 | 40 | 38523, 10511 |
| Via Vittorio Veneto | 0.8 | 9 | 38798, 10455 |
| Via San Matteo | 0.8 | 6 | 8698, 16422 |
| Via Giovanni Siotto Pintor | 0.8 | 2 | 8939, 16282 |
| Via Solferino | 0.8 | 9 | 37780, 25579 |
| Piazza Camillo Benso Conte di Cavour | 0.8 | 3 | 7298, 26348 |
| Via Santa Croce | 0.8 | 0 | 28877, 8622 |
| Via Antonino Casu | 0.8 | 5 | 16333, 29189 |
| Via Sassari | 0.8 | 16 | 32024, 28243 |
| Via Giovanni Siotto Pintor | 0.8 | 15 | 8937, 16261 |
| Via Mattatoio | 0.8 | 3 | 38759, 10323 |
| Piazza Borgo San Nicolò | 0.8 | 14 | 7190, 26233 |
| Via Chidarone | 0.8 | 11 | 7938, 16598 |
| Via Galileo Galilei | 0.8 | 14 | 14919, 7177 |
| Via Sebastiano Satta | 0.8 | 8 | 38766, 10436 |
| Via Sebastiano Satta | 0.8 | 8 | 38769, 10426 |
| Via Gavino Contini | 0.8 | 2 | 7193, 26184 |
| Via Amsicora | 0.8 | 8 | 30266, 25284 |
| Via Giuseppe Verdi | 0.8 | 8 | 38594, 10412 |
| Via Iosto | 0.8 | 10 | 8646, 16534 |
| Via Domenico Millelire | 0.8 | 2 | 39474, 25711 |
| Via Limbudu | 0.8 | 6 | 39440, 25767 |
| Via Amsicora | 0.8 | 2 | 39969, 25861 |
| Via Sassari | 0.8 | 11 | 32011, 28210 |
| Vico Primo Regina Margherita | 0.8 | 14 | 39294, 25961 |
| Largo Monsignor Marongiu | 0.8 | 10 | 7426, 28828 |
| Via Cagliari | 0.8 | 16 | 38965, 10383 |
| Via Cagliari | 0.8 | 16 | 38986, 10381 |
| Via Francesco Usai | 0.8 | 6 | 22240, 29664 |
| Via Pola | 0.8 | 5 | 38900, 10671 |
| Via Pola | 0.8 | 4 | 38901, 10678 |
| Via Pola | 0.8 | 5 | 38917, 10663 |
| Via Nazionale | 0.8 | 8 | 38636, 10449 |
| Via Giovanni Antonio Fiori | 0.8 | 2 | 31954, 28509 |
| Vicolo del Cinema | 0.8 | 6 | 8569, 16608 |
| Viale Ennio Porrino | 0.8 | 9 | 14957, 7185 |
| Via Ospedale Civile | 0.8 | 4 | 30418, 25701 |
| Via Guglielmo Marconi | 0.8 | 25 | 28912, 8786 |
| Via Guglielmo Marconi | 0.8 | 12 | 28917, 8812 |
| Via Francesco Petrarca | 0.8 | 9 | 38340, 10322 |
| Via Francesco Petrarca | 0.8 | 13 | 38325, 10282 |
| Via Solferino | 0.8 | 8 | 37761, 25602 |
| Via Gorizia | 0.8 | 6 | 38726, 10318 |
| Via Gorizia | 0.8 | 21 | 38708, 10313 |
| Via Cirenaica | 0.8 | 11 | 30372, 25267 |
| Via Vittorio Veneto | 0.8 | 8 | 7231, 26336 |
| Via Leonardo Alagon | 0.8 | 11 | 30588, 25666 |
| Via Giacomo Puccini | 0.8 | 40 | 14973, 7218 |
| Vico di Via Pietro Salis | 0.8 | 7 | 8881, 16563 |
| Via Piave | 0.8 | 9 | 38376, 10632 |
| Via Leonardo Alagon | 0.8 | 19 | 30569, 25604 |
| Via Giacomo Matteotti | 0.8 | 3 | 39658, 25648 |
| Via Gennargentu | 0.8 | 9 | 8738, 15785 |
| Via Iosto | 0.8 | 6 | 30435, 25659 |
| Vicolo di Via Silvio Pellico | 0.8 | 4 | 30402, 25474 |
| Via Alberto Lamarmora | 0.8 | 13 | 31986, 28420 |
| Via Nazionale | 0.8 | 5 | 38841, 10390 |
| Piazza Cappuccini | 0.8 | 20 | 16290, 29494 |
| senza nome | 0.8 | 5 | 7141, 28890 |
| Via Luigi Einaudi | 0.8 | 2 | 14990, 6926 |
| Via San Leonardo | 0.8 | 20 | 7331, 28938 |
| Piazza Regina Elena | 0.8 | 3 | 38869, 10450 |
| Via Tola | 0.8 | 26 | 31900, 28438 |
| Via Michelangelo Pira | 0.8 | 8 | 29370, 22201 |
| Via Alessandro Manzoni | 0.8 | 3 | 22173, 29722 |
| Via Nazario Sauro | 0.8 | 4 | 38830, 10535 |
| Via Domenico Alberto Azuni | 0.8 | 14 | 9019, 16254 |
| Via Monti | 0.8 | 3 | 30408, 24873 |
| Via Camillo Benso Conte di Cavour | 0.8 | 11 | 38657, 10355 |
| Via Giacomo Puccini | 0.8 | 4 | 38243, 10334 |
| Via Armando Diaz | 0.8 | 2 | 38689, 10500 |
| Via Bainzu Cossiga | 0.8 | 5 | 15202, 7361 |
| Via Generale Pinna | 0.8 | 10 | 38808, 10715 |
| Via Ventiquattro Maggio | 0.8 | 21 | 28782, 8718 |
| Via Max Leopold Wagner | 0.8 | 1 | 38698, 10611 |
| Via Gorizia | 0.8 | 6 | 38620, 10329 |
| Via Sebastiano Satta | 0.8 | 16 | 39538, 25637 |
| senza nome | 0.8 | 3 | 39836, 25780 |
| Via Monsignore Agostino Saba | 0.8 | 15 | 30392, 25613 |
| Via Aspromonte | 0.8 | 4 | 31940, 28541 |
| Via Quattro Novembre | 0.8 | 5 | 39322, 25701 |
| Via Sebastiano Satta | 0.8 | 15 | 39661, 25576 |
| Via Cagliari | 0.8 | 12 | 38913, 10387 |
| Via Regina Margherita | 0.8 | 7 | 39547, 25592 |
| Via Santa Croce | 0.8 | 8 | 22291, 29725 |
| Via Cagliari | 0.8 | 3 | 38927, 10387 |
| Via Venti Settembre | 0.8 | 2 | 14753, 7238 |
| Via Santa Sabina | 0.8 | 23 | 39451, 25666 |
| Via Arrio | 0.8 | 4 | 8713, 16586 |
| Via Andrea Salis Solinas | 0.8 | 5 | 30530, 25622 |
| Via San Gavino | 0.8 | 19 | 30573, 25273 |
| Via San Gavino | 0.8 | 8 | 30628, 25267 |
| Piazza San Martino | 0.8 | 12 | 7407, 28771 |
| Via Alcide De Gasperi | 0.8 | 3 | 39794, 25503 |
| Via Alcide De Gasperi | 0.8 | 3 | 39810, 25508 |
| Piazza San Martino | 0.8 | 9 | 7427, 28790 |
| Via Antonio Gramsci | 0.8 | 17 | 14229, 21211 |
| Via Gorizia | 0.8 | 10 | 38679, 10320 |
| Via Antonio Gramsci | 0.8 | 6 | 14893, 6918 |
| Via Giacomo Matteotti | 0.8 | 2 | 39731, 25658 |
| Via Francesco Grixoni | 0.8 | 32 | 30481, 25551 |
| Via Umberto | 0.8 | 8 | 7463, 28837 |
| Via Trieste | 0.8 | 14 | 38874, 10432 |
| Via Trieste | 0.8 | 17 | 38891, 10416 |
| Via San Matteo | 0.8 | 1 | 14888, 7184 |
| Via Cagliari | 0.8 | 1 | 38891, 10383 |
| Via Trento | 0.8 | 4 | 16193, 29400 |
| Vicolo C di Via Nazionale | 0.8 | 7 | 38858, 10393 |
| Vicolo C di Via Nazionale | 0.8 | 7 | 38855, 10406 |
| Via Brigata Sassari | 0.8 | 11 | 8710, 16380 |
| Via Armando Diaz | 0.8 | 17 | 8656, 16647 |
| Via Armando Diaz | 0.8 | 17 | 8762, 16633 |
| Via Giovanni Battista Tuveri | 0.8 | 8 | 29208, 22311 |
| Via Giovanni Battista Tuveri | 0.8 | 8 | 29206, 22321 |
| Via Alessandro Manzoni | 0.8 | 19 | 30404, 25547 |
| Via Giovanni Battista Tuveri | 0.8 | 8 | 29214, 22291 |
| Via Giovanni Battista Tuveri | 0.8 | 8 | 29211, 22301 |
| Via Camillo Benso Conte di Cavour | 0.8 | 22 | 28880, 8886 |
| Vico di Via Giovanni Siotto Pintor | 0.8 | 14 | 8909, 16268 |
| Via Camillo Benso Conte di Cavour | 0.8 | 16 | 28872, 8868 |
| Via Fratelli Rosselli | 0.8 | 5 | 30180, 25025 |
| Via Monti | 0.8 | 15 | 30446, 24886 |
| Via Giovanni Battista Tuveri | 0.8 | 5 | 29221, 22266 |
| Via Ippicchiu | 0.8 | 10 | 30707, 25034 |
| Via Iosto | 0.8 | 8 | 8682, 16515 |
| Via Cagliari | 0.8 | 4 | 38884, 10382 |
| Corso Umberto Primo | 0.8 | 15 | 32026, 28653 |
| Corso Umberto Primo | 0.8 | 4 | 32039, 28662 |
| Via Su Cantaru | 0.8 | 8 | 8762, 16780 |
| Via Gavino Contini | 0.8 | 3 | 7162, 26153 |
| Via Giuseppe Mannu | 0.8 | 3 | 39506, 25907 |
| Piazza San Martino | 0.8 | 2 | 7405, 28796 |
| Via Romano Ruiu | 0.8 | 9 | 24494, 22635 |
| Via Vittorio Veneto | 0.8 | 6 | 38767, 10417 |
| Piazza San Sebastiano | 0.8 | 6 | 38968, 10328 |
| Piazza San Sebastiano | 0.8 | 6 | 38960, 10328 |
| Piazza San Sebastiano | 0.8 | 6 | 38976, 10328 |
| Piazza San Sebastiano | 0.8 | 11 | 39000, 10332 |
| Via Giovanni Maria Brunu | 0.8 | 16 | 15708, 7269 |
| Via Antonio Pigliaru | 0.8 | 9 | 29630, 22372 |
| Via Trieste | 0.8 | 17 | 38898, 10403 |
| Via Lachesos | 0.8 | 7 | 16377, 28969 |
| Vicolo di Via Giuseppe Grixoni | 0.8 | 8 | 30544, 25333 |
| Vicolo di Via Giuseppe Mazzini | 0.8 | 11 | 16227, 29105 |
| Via Amsicora | 0.8 | 3 | 16352, 29010 |
| Via Giuseppe Mannu | 0.8 | 2 | 39574, 25861 |
| Via dei Doria | 0.8 | 3 | 14745, 7146 |
| Via Sparviero | 0.8 | 38 | 39222, 25958 |
| Vico Primo Regina Margherita | 0.8 | 20 | 39340, 25925 |
| Via Trieste | 0.8 | 10 | 28849, 8695 |
| Via Generale Giovanni Grixoni | 0.8 | 8 | 14761, 7214 |
| senza nome | 0.8 | 7 | 39685, 25640 |
| Via Arborea | 0.8 | 8 | 39435, 25812 |
| Via Arborea | 0.8 | 15 | 39413, 25828 |
| Via Giuseppe Mazzini | 0.8 | 4 | 8943, 16295 |
| senza nome | 0.8 | 13 | 8890, 16529 |
| Via Trieste | 0.8 | 3 | 14128, 21047 |
| Via San Luigi | 0.8 | 14 | 14743, 7183 |
| Via Undici Febbraio | 0.8 | 9 | 28966, 8698 |
| Corso Umberto Primo | 0.8 | 19 | 39301, 25745 |
| Via Derna | 0.8 | 8 | 30484, 25285 |
| Via Regina Elena | 0.8 | 4 | 8821, 16516 |
| Vicolo di Via San Demetrio | 0.8 | 8 | 38761, 10600 |
| Via Leonardo Tola | 0.8 | 13 | 30479, 25469 |
| Via Domenico Alberto Azuni | 0.8 | 19 | 9047, 16227 |
| Via Domenico Alberto Azuni | 0.8 | 6 | 9038, 16220 |
| Via Quattro Novembre | 0.8 | 2 | 39402, 25597 |
| Via Quattro Novembre | 0.8 | 4 | 39390, 25621 |
| Via Giuseppe Mazzini | 0.8 | 7 | 16280, 29152 |
| Vicolo B di Piazza Dante Alighieri | 0.8 | 5 | 38795, 10401 |
| Via Fratelli Rosselli | 0.8 | 16 | 15026, 6869 |
| Via Brigata Sassari | 0.8 | 12 | 8064, 16541 |
| Via Quattro Novembre | 0.8 | 8 | 39323, 25680 |
| Via Armando Diaz | 0.8 | 3 | 38694, 10511 |
| Via Torres | 0.8 | 4 | 14133, 21099 |
| Via Quattro Novembre | 0.8 | 5 | 39290, 25705 |
| Largo Santa Croce | 0.8 | 11 | 16392, 29027 |
| Via Giovanni Maria Angioy | 0.8 | 46 | 29026, 8796 |
| Via Giuseppe Garibaldi | 0.8 | 41 | 7491, 28702 |
| Via Giuseppe Garibaldi | 0.8 | 7 | 7511, 28742 |
| Via Vincenzo Gioberti | 0.8 | 14 | 39021, 10876 |
| Via Giuseppe Garibaldi | 0.8 | 8 | 28872, 8739 |
| Via Eleonora D'Arborea | 0.8 | 7 | 8828, 16461 |
| Via Don Angelo Deroma | 0.8 | 2 | 14195, 20977 |
| Vicolo di Via Francesco Petrarca | 0.8 | 9 | 30368, 24740 |
| Via Arborea | 0.8 | 12 | 39465, 25703 |
| Via Su Connottu | 0.8 | 9 | 29312, 22529 |
| Via Su Connottu | 0.8 | 8 | 29343, 22538 |
| Via Arborea | 0.8 | 19 | 31938, 28437 |
| Vicolo B di Via Alessandro Manzoni | 0.8 | 11 | 30372, 25578 |
| Via Efisio Tola | 0.8 | 8 | 28925, 8721 |
| Via Roma | 0.8 | 7 | 22222, 29779 |
| Piazza Repubblica | 0.8 | 1 | 7005, 26241 |
| Via Giuseppe Garibaldi | 0.8 | 3 | 7497, 28762 |
| Via Giuseppe Mazzini | 0.8 | 13 | 30434, 25303 |
| Via Amsicora | 0.8 | 20 | 31964, 28608 |
| Via Ugo Foscolo | 0.8 | 1 | 7462, 26344 |
| Via Regina Elena | 0.8 | 9 | 32038, 28631 |
| Via Risorgimento | 0.8 | 5 | 28947, 8919 |
| Via Monte Grappa | 0.8 | 20 | 7912, 16737 |
| Via Cesare Battisti | 0.8 | 10 | 38632, 10619 |
| Vico di Via Tempio | 0.8 | 9 | 9017, 16159 |
| Via Domenico Alberto Azuni | 0.8 | 10 | 7250, 26212 |
| Vicolo Dottor Comida | 0.8 | 9 | 29199, 22272 |
| Vico Primo Regina Margherita | 0.8 | 14 | 39330, 25915 |
| Via Filippo Corridoni | 0.8 | 6 | 30085, 25172 |
| Corso Umberto Primo | 0.8 | 12 | 16104, 29265 |
| Via Sassari | 0.8 | 2 | 32042, 28315 |
| senza nome | 0.8 | 7 | 32012, 28473 |
| Via Filippo Turati | 0.8 | 5 | 30153, 25103 |
| Via Domenico Alberto Azuni | 0.8 | 5 | 30517, 25250 |
| Via Sassari | 0.8 | 6 | 32047, 28331 |
| Via Santa Croce | 0.8 | 20 | 28884, 8607 |
| Via Dante Alighieri | 0.8 | 11 | 30542, 25034 |
| Via Generale Sanna | 0.8 | 3 | 28867, 8656 |
| Corso Umberto Primo | 0.8 | 2 | 16353, 29064 |
| Via Giuseppe Mannu | 0.8 | 9 | 39526, 25875 |
| Via Sassari | 0.8 | 2 | 38915, 10407 |
| Via Quattro Novembre | 0.8 | 22 | 39390, 25647 |
| Vicolo di Via San Demetrio | 0.8 | 3 | 38747, 10616 |
| Via Emilio Lussu | 0.8 | 13 | 39179, 10879 |
| Via Santa Croce | 0.8 | 3 | 28874, 8640 |
| Via Giosuè Carducci | 0.8 | 12 | 14947, 7289 |
| Via Brigata Sassari | 0.8 | 5 | 38959, 10309 |
| Via Sant'Elena | 0.8 | 2 | 28852, 8710 |
| Via Alberto La Marmora | 0.8 | 39 | 30372, 25410 |
| Via Pastorino | 0.8 | 8 | 30048, 25501 |
| Via Pastorino | 0.8 | 9 | 30039, 25508 |
| Via Pastorino | 0.8 | 6 | 30026, 25519 |
| Via Signora Concetta | 0.8 | 7 | 29485, 22437 |
| Via Enrico Fermi | 0.8 | 9 | 38854, 10686 |
| Via Enrico Fermi | 0.8 | 8 | 38840, 10673 |
| Corso Umberto Primo | 0.8 | 11 | 16328, 29027 |
| Via Vittorio Veneto | 0.8 | 6 | 38787, 10383 |
| Via Vittorio Veneto | 0.8 | 3 | 38776, 10382 |
| Via San Sebastiano | 0.8 | 3 | 28850, 8813 |
| Via Mercato | 0.8 | 3 | 16322, 29123 |
| Via Carrucalza | 0.8 | 1 | 39412, 25950 |
| senza nome | 0.8 | 8 | 7047, 28928 |
| Via Giosuè Carducci | 0.8 | 5 | 38395, 10307 |
| Via Giuseppe Garibaldi | 0.8 | 8 | 32000, 28557 |
| Via Amba Alagi | 0.8 | 22 | 31878, 28533 |
| Via Aspromonte | 0.8 | 9 | 31995, 28539 |
| Via Agordat | 0.8 | 2 | 30719, 25451 |
| Via Sassari | 0.8 | 1 | 38907, 10440 |
| Via Don Giovanni Minzoni | 0.8 | 5 | 38682, 10122 |
| Via Amsicora | 0.8 | 9 | 30265, 25359 |
| Vicolo A di Via Camillo Benso Conte di Cavour | 0.8 | 6 | 38684, 10362 |
| Via Giovanni Gronchi | 0.8 | 15 | 38963, 10778 |
| Via Trento | 0.8 | 4 | 14089, 21033 |
| Via Goffredo Mameli | 0.8 | 17 | 39439, 25609 |
| Via Regina Margherita | 0.8 | 16 | 39442, 25707 |
| Vicolo di Via San Demetrio | 0.8 | 5 | 38736, 10638 |
| Via Nazario Sauro | 0.8 | 6 | 38834, 10547 |
| Via Nuoro | 0.8 | 16 | 38643, 10313 |
| Via Alberto Lamarmora | 0.8 | 8 | 32030, 28387 |
| Via Vittorio Emanuele Secondo | 0.8 | 5 | 39461, 25892 |
| Via Carlo Goldoni | 0.8 | 2 | 30559, 25325 |
| Via Domenico Millelire | 0.8 | 2 | 39492, 25688 |
| Via Giosuè Carducci | 0.8 | 9 | 38442, 10332 |
| Via Giuseppe Mazzini | 0.8 | 4 | 30453, 25309 |
| Vico Primo Regina Margherita | 0.8 | 6 | 39349, 25906 |
| Via Flumendosa | 0.8 | 4 | 38206, 10793 |
| Via Piave | 0.8 | 14 | 16138, 29486 |
| Via Francesco Crispi | 0.8 | 6 | 39637, 25493 |
| Via Tola | 0.8 | 3 | 31974, 28459 |
| Via San Giacomo | 0.8 | 3 | 37728, 25617 |
| Via Margherita di Savoia | 0.8 | 6 | 32118, 28500 |
| Via Su Connottu | 0.8 | 8 | 29373, 22546 |
| Via Babai Brianda | 0.8 | 7 | 38957, 26206 |
| Via Roma | 0.8 | 11 | 39503, 25583 |
| Via Nazario Sauro | 0.8 | 2 | 38843, 10543 |
| Via Solferino | 0.8 | 1 | 37751, 25582 |
| Via Roma | 0.8 | 10 | 16590, 28992 |
| Via Gavino De Lunas | 0.8 | 6 | 29441, 22302 |
| Corso Umberto Primo | 0.8 | 1 | 16333, 29044 |
| Via Giovanni Battista Tuveri | 0.8 | 7 | 29225, 22305 |
| Via Giovanni Battista Tuveri | 0.8 | 7 | 29228, 22295 |
| Via Roma | 0.8 | 3 | 39548, 25571 |
| Via Nazario Sauro | 0.8 | 5 | 30257, 25391 |
| Via Domenico Azuni | 0.8 | 25 | 16085, 29269 |
| Via Trieste | 0.8 | 4 | 8517, 16621 |
| Via Michelangelo Pira | 0.8 | 3 | 38438, 10148 |
| Via Dante Alighieri | 0.8 | 4 | 16285, 29107 |
| Via Giovanni Pascoli | 0.8 | 4 | 38478, 10498 |
| Via Mattatoio | 0.8 | 5 | 38758, 9991 |
| Vicolo A di Via Leonardo Alagon | 0.8 | 10 | 30622, 25628 |
| Via Nuoro | 0.8 | 1 | 38668, 10239 |
| Via Nuoro | 0.8 | 3 | 38649, 10278 |
| Via Dante Alighieri | 0.8 | 2 | 30409, 24745 |
| Via Giovanni Maria Angioy | 0.8 | 6 | 29071, 8713 |
| Via Giovanni Ventitreesimo | 0.8 | 4 | 30006, 25256 |
| Via Giuseppe Garibaldi | 0.8 | 3 | 38823, 10467 |
| Via Filippo Turati | 0.8 | 14 | 30072, 25143 |
| Via Francesco Sanguinetti | 0.8 | 4 | 31030, 25201 |
| Via al Castello | 0.8 | 18 | 14745, 7053 |
| Via Giovanni Siotto Pintor | 0.8 | 3 | 8750, 16375 |
| Via Badde Aini | 0.8 | 4 | 30443, 24257 |
| Via Giuseppe Garibaldi | 0.8 | 2 | 38622, 10516 |
| Via Emilio Lussu | 0.8 | 4 | 29575, 22439 |
| Via Giovanni Maria Brunu | 0.8 | 3 | 15666, 7250 |
| Corso Regina Margherita | 0.8 | 1 | 9077, 16074 |
| Via Giuseppe Garibaldi | 0.7 | 5 | 38715, 10475 |
| senza nome | 0.7 | 4 | 7052, 28946 |
| Vicolo Rino Canalis | 0.7 | 0 | 28850, 9073 |
| Corso Umberto Primo | 0.7 | 15 | 32063, 28353 |
| Via Nuoro | 0.7 | 19 | 38603, 10320 |
| Via Nazionale | 0.7 | 3 | 38627, 10452 |
| Via Quattro Novembre | 0.7 | 2 | 38764, 10367 |
| Via Roma | 0.7 | 5 | 22186, 29784 |
| Via Su Connottu | 0.7 | 8 | 29333, 22534 |
| Vico Secondo di Via Roma | 0.7 | 6 | 16471, 29048 |
| Via Giuseppe Verdi | 0.7 | 13 | 30778, 25418 |
| senza nome | 0.7 | 3 | 31067, 25991 |
| Via San Timoteo | 0.7 | 10 | 8918, 16465 |
| Via Antonio Pigliaru | 0.7 | 7 | 29615, 22376 |
| Via Fratelli Rosselli | 0.7 | 9 | 14995, 6861 |
| Via Nuoro | 0.7 | 3 | 16229, 29204 |
| Via Umberto Primo | 0.7 | 2 | 38849, 10498 |
| Via Arborea | 0.7 | 5 | 39427, 25879 |
| Via Piave | 0.7 | 3 | 38300, 10653 |
| Via Ugo La Malfa | 0.7 | 3 | 30945, 25266 |
| Via Giacomo Matteotti | 0.7 | 5 | 7271, 26264 |
| senza nome | 0.7 | 2 | 29969, 24841 |
| Via Umberto | 0.7 | 8 | 7494, 28831 |
| Largo Tonino Ledda | 0.7 | 7 | 29322, 22353 |
| Via Giuseppe Garibaldi | 0.7 | 4 | 38832, 10468 |
| Via Dante Alighieri | 0.7 | 1 | 32066, 28587 |
| Via Tripoli | 0.7 | 1 | 30239, 25316 |
| Via Regina Margherita | 0.7 | 9 | 39374, 25896 |
| Via Camillo Benso Conte di Cavour | 0.7 | 1 | 30413, 25125 |
| Via Goceano | 0.7 | 4 | 22126, 29846 |
| Via Nazionale | 0.7 | 11 | 38651, 10447 |
| Via Su Connottu | 0.7 | 7 | 29363, 22543 |
| Vicolo Chiuso Capitano Giovanni Cossu | 0.7 | 1 | 15806, 7293 |
| Viale Italia | 0.7 | 7 | 39175, 10405 |
| Via Brigata Sassari | 0.7 | 6 | 38919, 10310 |
| Via Cagliari | 0.7 | 6 | 38962, 10368 |
| Via Giovanni Maria Angioy | 0.7 | 3 | 29081, 8734 |
| Via Rino Canalis | 0.7 | 2 | 30059, 25009 |
| Via Ichnusa | 0.7 | 1 | 39409, 25677 |
| Via San Leonardo | 0.7 | 4 | 7333, 28877 |
| Via Brigata Sassari | 0.7 | 3 | 8166, 16513 |
| Via San Martino | 0.7 | 3 | 7455, 28746 |
| senza nome | 0.7 | 2 | 39870, 25745 |
| Via Monsignor Giovanni Bua | 0.7 | 1 | 38878, 10510 |
| Via Donnighedda | 0.7 | 4 | 30687, 25698 |
| Via Belvedere | 0.7 | 7 | 39184, 26008 |
| Via Santa Lucia | 0.7 | 1 | 38281, 10582 |
| Via Nazionale | 0.7 | 2 | 38765, 10405 |
| Via Vincenzo Bellini | 0.7 | 1 | 15034, 7313 |
| Via Antonio Gramsci | 0.7 | 8 | 7068, 26214 |
| Via Ragazzi del 99 | 0.7 | 2 | 39543, 25455 |
| Via Roma | 0.7 | 5 | 39526, 25569 |
| Via Mercato | 0.7 | 3 | 16373, 29113 |
| Via Grazia Deledda | 0.7 | 5 | 15097, 7344 |
| Via Redipuglia | 0.7 | 5 | 16084, 29462 |
| Vicolo di Via San Demetrio | 0.7 | 1 | 38772, 10581 |
| Via delle Chiudende | 0.7 | 8 | 29323, 22568 |
| Vicolo di Piazza Regina Elena | 0.7 | 1 | 38923, 10454 |
| Via Pietro Salis | 0.7 | 5 | 8919, 16530 |
| Via Domaiore | 0.7 | 1 | 8423, 16337 |
| senza nome | 0.7 | 0 | 31447, 25210 |
| Via San Giacomo | 0.7 | 5 | 37737, 25603 |
| Via Quattro Novembre | 0.7 | 1 | 38749, 10372 |
| Via Peppino Altana | 0.7 | 3 | 30597, 25772 |
| Via Brigata Sassari | 0.7 | 1 | 30545, 25236 |
| Via Vittorio Emanuele Secondo | 0.7 | 4 | 39601, 25598 |
| Via Pedru Pisurzi | 0.7 | 4 | 37731, 25654 |
| Piazza San Sebastiano | 0.7 | 4 | 38983, 10328 |
| Via Teulada | 0.7 | 1 | 29031, 8884 |
| Via Arrigo Goito | 0.7 | 7 | 39392, 25728 |
| Via Camillo Benso Conte di Cavour | 0.6 | 2 | 39284, 25800 |
| senza nome | 0.6 | 4 | 7687, 16977 |
| Via Cesare Battisti | 0.6 | 5 | 38680, 10592 |
| Via Efisio Contini | 0.6 | 19 | 7265, 26443 |
| Via Bengasi | 0.6 | 5 | 30395, 25197 |
| Vicolo di Via Alberto La Marmora | 0.6 | 13 | 30424, 25599 |
| Via Nuoro | 0.6 | 3 | 38740, 10165 |
| Via Mattatoio | 0.6 | 3 | 38778, 10290 |
| senza nome | 0.6 | 3 | 7166, 28868 |
| Via Francesco Petrarca | 0.6 | 5 | 38330, 10335 |
| Via Tempio | 0.6 | 5 | 9010, 16103 |
| Via Pietro Salis | 0.6 | 5 | 8974, 16466 |
| Piazza del Popolo | 0.6 | 2 | 38819, 10371 |
| Via Umberto Primo | 0.6 | 4 | 38701, 10532 |
| Via Dante Alighieri | 0.6 | 1 | 30414, 24689 |
| Via San Leonardo | 0.6 | 3 | 7362, 28888 |
| Via Amsicora | 0.6 | 12 | 28821, 8738 |
| Via Roma | 0.6 | 3 | 14106, 20975 |
| Via Duca d'Aosta | 0.6 | 16 | 39552, 25721 |
| Via Scanu | 0.6 | 4 | 29979, 25352 |
| Via Raffaello Sanzio | 0.6 | 1 | 14924, 7191 |
| Via Goceano | 0.6 | 1 | 22121, 29888 |
| Via Giuseppe Garibaldi | 0.6 | 25 | 14846, 7084 |
| Via Ventiquattro Maggio | 0.6 | 0 | 38880, 10315 |
| Via Nazario Sauro | 0.6 | 4 | 38804, 10547 |
| Via Mattatoio | 0.6 | 3 | 38747, 10099 |
| Via Armando Diaz | 0.6 | 2 | 38717, 10508 |
| Via Antonio Pigliaru | 0.6 | 6 | 29612, 22366 |
| Via Paolo Comida | 0.6 | 4 | 30265, 24387 |
| Via Francesco Usai | 0.6 | 1 | 22218, 29663 |
| Via Cagliari | 0.6 | 1 | 31992, 28693 |
| Vicolo di Via Barone Mannu | 0.6 | 7 | 30408, 25421 |
| Via Amsicora | 0.6 | 1 | 40007, 25974 |
| Via Cagliari | 0.6 | 5 | 38897, 10383 |
| Via Milano | 0.6 | 4 | 15849, 29438 |
| Via Cristoforo Colombo | 0.6 | 1 | 22193, 29646 |
| Via Minerva | 0.6 | 4 | 8814, 16544 |
| Via Giuseppe Garibaldi | 0.6 | 2 | 14915, 7021 |
| Via Quintino Sella | 0.6 | 6 | 30473, 25573 |
| Via Gavino De Lunas | 0.6 | 6 | 29475, 22312 |
| Via Gavino De Lunas | 0.6 | 6 | 29485, 22315 |
| Via Capitano Salvatore Cossu | 0.6 | 2 | 16157, 7139 |
| senza nome | 0.6 | 1 | 31336, 25812 |
| Via del Colle | 0.6 | 2 | 8941, 16135 |
| Via Aldo Moro | 0.6 | 4 | 21993, 29741 |
| Via Aldo Moro | 0.6 | 6 | 22010, 29741 |
| Via Pasquale Tola | 0.6 | 2 | 16319, 28997 |
| Via Alessandro Manzoni | 0.6 | 7 | 30366, 25455 |
| https://www.dhl.com/it-it/home/tracciabilita.html?tracking-id=7551839363&submit=1 | 0.6 | 10 | 39374, 25691 |
| Via Pola | 0.6 | 5 | 38895, 10661 |
| Via Aldo Moro | 0.6 | 5 | 22023, 29743 |
| Via Aldo Moro | 0.6 | 4 | 22036, 29745 |
| Via Sassari | 0.6 | 2 | 31980, 28134 |
| Via Amsicora | 0.6 | 1 | 30268, 25342 |
| Via Francesco Petrarca | 0.6 | 4 | 38343, 10412 |
| Via Sebastiano Satta | 0.6 | 9 | 39675, 25565 |
| Via Amsicora | 0.6 | 3 | 30281, 25363 |
| Via Grazia Deledda | 0.6 | 8 | 38956, 10593 |
| Via Grazia Deledda | 0.6 | 7 | 38946, 10610 |
| Via Roma | 0.6 | 2 | 39515, 25578 |
| Via Felice Cavallotti | 0.6 | 3 | 30374, 25198 |
| Piazza Medaglia d'Oro Nuccio Floris | 0.6 | 0 | 38703, 10470 |
| Largo Tonino Ledda | 0.6 | 5 | 29319, 22363 |
| Via Nazario Sauro | 0.6 | 2 | 38766, 10569 |
| Via Nazario Sauro | 0.6 | 1 | 38772, 10567 |
| Via S'Ena | 0.6 | 2 | 39796, 25792 |
| Via Camillo Bellieni | 0.6 | 5 | 29239, 22330 |
| Via Don Giovanni Ortu | 0.6 | 3 | 30570, 25958 |
| Via Cesare Battisti | 0.6 | 2 | 38662, 10596 |
| Via Lachesos | 0.6 | 9 | 16379, 28924 |
| Via Regina Elena | 0.6 | 2 | 28889, 8802 |
| Via Guglielmo Marconi | 0.6 | 9 | 16132, 29131 |
| Via Antonio Segni | 0.6 | 4 | 39578, 25454 |
| Via Grazia Deledda | 0.6 | 1 | 15068, 7350 |
| Via La Marmora | 0.6 | 2 | 28871, 8685 |
| Via Vittorio Veneto | 0.6 | 5 | 38786, 10432 |
| Via Logudoro | 0.6 | 9 | 38886, 10613 |
| Via Logudoro | 0.6 | 6 | 38899, 10604 |
| Via Ugo Foscolo | 0.6 | 0 | 15011, 7348 |
| Vicolo B di Via Camillo Benso Conte di Cavour | 0.6 | 2 | 30414, 25149 |
| Via Canonico Taras | 0.6 | 4 | 38308, 10215 |
| Via Goffredo Mameli | 0.5 | 5 | 39479, 25564 |
| Via Gialeto | 0.5 | 3 | 14164, 21171 |
| Via Roma | 0.5 | 2 | 28978, 8824 |
| Via Maestro di Ozieri | 0.5 | 3 | 29207, 22241 |
| Via Quattro Novembre | 0.5 | 0 | 38754, 10391 |
| Via Antonio Migheli | 0.5 | 1 | 39025, 10345 |
| Via Sparviero | 0.5 | 9 | 39294, 25920 |
| Via Gabriele D'Annunzio | 0.5 | 6 | 30440, 24935 |
| Vicolo di Piazza Regina Elena | 0.5 | 1 | 38898, 10453 |
| Corso Umberto Primo | 0.5 | 1 | 39434, 25655 |
| Via Dante Alighieri | 0.5 | 3 | 32051, 28632 |
| Via Trento | 0.5 | 6 | 38838, 10326 |
| Via Nazionale | 0.5 | 3 | 38798, 10387 |
| Piazza Regina Elena | 0.5 | 1 | 38871, 10461 |
| Corso Umberto Primo | 0.5 | 2 | 32052, 28423 |
| Via Dante Alighieri | 0.5 | 1 | 30427, 24715 |
| Via Michelangelo Pira | 0.5 | 5 | 29335, 22156 |
| Via Giovanni Ventitreesimo | 0.5 | 1 | 38923, 10545 |
| Vicolo B di Via Leonardo Alagon | 0.5 | 8 | 30601, 25613 |
| Piazza Madre Teresa di Calcutta | 0.5 | 1 | 16306, 29183 |
| senza nome | 0.5 | 4 | 29061, 23366 |
| Via Luigi Camboni | 0.5 | 1 | 8673, 16502 |
| Via Indipendenza | 0.5 | 2 | 32161, 28543 |
| Via Antonio Pigliaru | 0.5 | 5 | 29609, 22357 |
| Via Tempio | 0.5 | 3 | 9042, 16069 |
| Via Domenico Alberto Azuni | 0.5 | 0 | 7338, 26335 |
| Via Vittorio Emanuele Primo | 0.5 | 6 | 14068, 21007 |
| Via Monsignor Giovanni Bua | 0.5 | 3 | 38854, 10512 |
| Via Gavino De Lunas | 0.5 | 3 | 29495, 22318 |
