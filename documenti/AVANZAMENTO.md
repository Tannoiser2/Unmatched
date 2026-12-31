# Avanzamento

Aggiornato il 27 dicembre 2026.

## Ultimo aggiornamento: regole ufficiali e combattenti originali

- **Regole del motore portate a quelle di Unmatched**: la fatica colpisce tutte le pedine del giocatore
  (non solo l'eroe); senza danni vince sempre il difensore, anche senza carta; tolto il limite di 60 giri
  (resta solo come opzione delle regole, spenta). Regolamento e tutorial aggiornati.
- **Combattenti inventati sostituiti**: i sei combattenti e le tre arene della prima versione non compaiono più
  nelle scelte (restano caricati per tutorial, prove ed editor). Si scelgono i combattenti di Unmatched, prima
  quelli completi; le arene sono Sarpedon e Yukon.
- **Combattenti completi** (tutte le carte attive, `strumenti/effetti_completi.py`):
  - Spider-Man, con l'abilità Senso di ragno (l'attaccante dichiara il valore della carta);
  - Golden Bat, con l'abilità Il primo supereroe (+2 se non ha manovrato). «Sight Beyond Sight» guarda le carte
    ma non le riordina;
  - Squirrel Girl (già fatta);
  - Bullseye e Bruce Lee: tutte le carte attive, **ma manca l'abilità speciale**, perché i loro cartoncini
    non sono nel modulo TTS. Serve il testo dell'abilità.
- **Nuove meccaniche nel motore**: piazzare una pedina (nella zona, ovunque, fuori zona, accanto), potenziare un
  attacco, bonus agli attacchi per tutto il turno, tetto ai danni, divieto di pescare, «nessuno lascia il suo
  spazio», riprendere carte dagli scarti, scambio di posto, effetti facoltativi, condizioni sul turno
  (mosso, manovrato, già vinto), valore stampato della carta avversaria, movimento esatto attraverso i nemici.
- **Prove**: `strumenti/prova_originali.gd` (22 controlli) più le prove già esistenti, tutte passate;
  300 partite fra i cinque combattenti senza errori né stalli.

### Ancora da fare sui combattenti di Unmatched

1. Abilità di Bullseye e Bruce Lee (testo del cartoncino).
2. Gli altri combattenti selezionabili (Leonardo, Tomoe Gozen, Hamlet, William Shakespeare, Philippa,
   The Wayward Sisters) hanno valori e punti vita ma **effetti delle carte e abilità non attivi**:
   giocano con regole incomplete. Gli altri 60 sono bozze.
3. Le arene vere riconosciute sono solo due su circa 40 plance del modulo.
4. Bilanciamento con l'IA da rifare (con IA intermedia Golden Bat vince molto, Bullseye poco: Bullseye potrebbe
   essere un combattente a distanza, da verificare sul cartoncino).

## Interpretazione seguita

- Il gioco è **originale**: nome («Unmatched»), regolamento, sei combattenti, 51 carte,
  tre arene, grafica e suoni sono fatti per questo progetto. Il motore è indipendente dai contenuti.
- I contenuti del modulo TTS si importano **solo in locale** e non entrano nel repository.
  Alla domanda su dove tenere le immagini importate non è arrivata una scelta, quindi vale l'opzione
  più prudente: restano sul dispositivo e non vengono mandate ai telefoni.
- Firebase: progetto condiviso `flammerouge-f8669`, radice `arena`.

## Fatto e verificato

| Parte | Stato | Come è stata verificata |
| --- | --- | --- |
| Motore parametrico | fatto | 59 controlli automatici; 10.000 partite senza errori né stalli |
| Sei combattenti, tre arene | fatto | bilanciati sulle simulazioni: fra 45% e 53% di vittorie |
| IA a tre livelli | fatto | confronti in `STATISTICHE.md`; non vede le carte nascoste (prova dedicata) |
| Partita locale, contro IA, a squadre, sole IA | fatto | simulazioni a 2, 3 e 4 giocatori; schermate reali |
| Salvataggio automatico e ripresa | fatto | andata e ritorno in JSON con partita portata a termine |
| Menu, selezione, tavolo | fatto | schermate reali a 1600x900, 1024x768 e 420x860 |
| Tutorial in nove lezioni | fatto | ogni lezione percorsa in automatico sul motore; una vista a schermo |
| Regolamento | fatto | 17 sezioni, ricerca, schemi; vista a schermo |
| Editor | fatto | carte, combattenti e arene viste a schermo con contenuti d'esempio |
| Stanze, QR, telefoni | fatto | partita intera con due telefoni contro un Firebase finto che applica le regole vere |
| Pagina telefono | fatto | provata in Chrome con schermo da telefono: ingresso, posto, combattente, una mossa toccata |
| Tavolo Canvas per TV | fatto | provato in Chrome a 1920x1080 |
| Regole di sicurezza | scritte | 6 tentativi di barare respinti; le 103 prove già esistenti della ludoteca passano ancora |
| Versione web | costruita | caricata in Chrome: il menu compare |
| Importatore TTS | fatto | provato su un modulo costruito apposta |
| Controllo dei glifi | fatto | nessun carattere fuori dai quattro font |

## Non fatto o non verificato

1. **Firebase vero mai raggiunto.** Dal mio ambiente il progetto non è raggiungibile: tutta la rete è
   stata provata contro un Firebase finto. La prima partita online vera è ancora da fare.
2. **Regole dedicate non pubblicate.** Sono in `firebase/regole_arena.json` e nel file delle regole
   della ludoteca, ma la pubblicazione richiede il tuo accesso. Finché non le pubblichi le stanze
   funzionano con la regola comune, e **le mani dei giocatori non sono protette** da chi sa
   interrogare il database.
3. **Modulo TTS vero non importato.** La shell sul Mac ha il disco pieno e il file (2,7 GB) non si
   può trasferire: l'importatore non ha ancora visto il modulo in `Desktop/Ludoteca/Unmatched`.
4. **Carte importate senza valori.** L'importatore ricava immagini, nomi, mazzi e copie; tipo, valore,
   slancio ed effetti vanno inseriti dall'Editor o con un file di valori.
5. **Televisore TCL e telefoni veri non provati.** Solo Chrome su computer, con schermo simulato.
6. **Nessun client Godot per i giocatori remoti.** Online, chi non è al tavolo gioca dalla pagina web.
7. **Intermedio e Maestro quasi alla pari.** I vecchi livelli Intermedio ed Esperto erano equivalenti e sono stati accorpati (confronto equo, 240 partite: 50,8% a 49,2%). Vedi `STATISTICHE.md`.
8. **Vantaggio di chi comincia** (55,6%) non compensato.
9. **Grafica**: disegnata a codice (medaglioni, fondali, carte), senza illustrazioni dipinte.
10. **Editor**: un tipo di gregario e un'abilità per combattente, quattro effetti per carta,
    condizioni scelte da un elenco. Il resto si scrive nel JSON.
11. **Tutorial**: le lezioni sono verificate sul motore, non cliccate una per una nell'interfaccia.
12. **Cartella sul Mac**: il progetto è nel repository, non in `Desktop/Ludoteca/Unmatched`.
13. **Pubblicazione**: il flusso c'è, ma non ho potuto verificare che Pages sia attivo sul repository.

## Fasi e commit

1. Motore, contenuti, IA, simulatore.
2. Interfaccia: menu, selezione, tavolo, tutorial, regolamento.
3. Rete: stanze, QR, pagina telefono, tavolo TV, regole.
4. Editor, importatore, prove, documentazione, versione web.
5. Collaudo: 10.000 partite, confronti fra livelli, prove nel browser.

## Aggiornamento del 30 dicembre: abilità e carte automatiche

Abilità degli eroi: 28 automatiche, 8 parziali, 27 solo testo (`COPERTURA.md`, rigenerabile con `strumenti/copertura.py`). Carte con effetti: 248 su 783.

Meccaniche nuove nel motore, tutte con prove in `strumenti/prova_abilita.gd`:
- passiva `attraversa` (Buffy passa attraverso i nemici);
- `gruppo_scarti` e `recupera` con `modo: tutte` (carte VIAGGIO di Sinbad);
- `guarda_mano`: la mano avversaria si vede in privato solo a chi guarda, con scarto a scelta;
- `da_boost`: valore BOOST di una carta scartata, rivelata o dell'avversario, usato come valore, cura, pescate, danno o per mandare la cima in fondo al mazzo;
- `scegli_fx` (Wyatt Earp: un effetto a scelta, mai lo stesso due volte nel turno) e `lancia` (She-Hulk);
- innesco `dopo_combattimento` con `carta_in_fondo` (Doctor Strange);
- `pesca` con `fino_a`, bersaglio `scelta_qualsiasi`, `mano_nel_mazzo`, postura `ciclo` per «Cambia taglia».

Ancora senza automazione: le abilità con risorse o segnalini (Beowulf, Blackbeard, Tesla, Spike, Uomo Invisibile, Mothman, Invasore Marziano, Ghost Rider, Sattler, Little Red), quelle con equipaggiamento o carte non nel modulo (Geralt, Black Widow, Jill Trent) e le 8 figure senza testo dell'abilità (servono i cartoncini). Il tocco sulla mappa è provato con eventi simulati, non su un iPad vero.

### Risorse (31 dicembre)

Nel motore ogni giocatore ha ora un contenitore di risorse (`ris`), mostrato nel pannello insieme alla postura: Furia di Beowulf (massimo 3, cresce subendo danno), Fuoco infernale di Ghost Rider (comincia a 5), bobine di Tesla (si caricano a fine turno), dobloni di Barbanera (pagano un'azione, si perdono subendo danno). Operazioni nuove: `ris_guadagna`, `ris_imposta`, `spendi_quanti` (si sceglie quante spenderne), `scegli_fx` con costo e opzione di rinuncia, condizione `ris_min`, valore per risorsa e per valore stampato della carta avversaria. Le 23 carte relative sono scritte a mano in `strumenti/carte_a_mano.py`.

Restano parziali: Beowulf (la sua carta 02 non è «non annullabile», 03 e 11 non sono fatte), Ghost Rider (il movimento 4 attraverso i nemici con danno, la carta 02 e la 10), Tesla (lo spostamento di 1 spazio all'inizio del turno, la 06 non ignora il valore, la 08), Barbanera (il doblone sullo Scrigno non è modellato e perde un doblone a ogni danno, non solo da combattimento).

## Segnalini sulla mappa (31 dicembre)
- Nuovo stato pubblico `segn` (tipo -> spazi), operazioni `segnalino_metti` / `segnalino_togli_tutti`, condizione `su_segnalino`, moltiplicatori `segnalini` e `segn_adiacenti_avv`, selettore `nemici_segn:<tipo>`, piazzamento su spazi con segnalino.
- Automatizzati: Spike (Ombre), L'Uomo Invisibile (3 nebbie a inizio partita, +1 difesa, salto fra spazi di nebbia), Dr. Sattler (Intuizione, parziale) e le carte con segnalini di Spike, Sattler e Mothman.
- Disegno a codice dei segnalini in `ui/mappa_vista.gd` (nessun glifo Unicode). Prove: 59/59 motore, 51/51 abilità, 3/3 tocco.
- Mothman (parziale): muove 1 a inizio turno con 1+ sciagure, +2 attacco con 5+, piazza sciagura con 7+. Mancano portata 2 (3-4), pescata alla posa e le 2 sciagure iniziali; carte Spike 05/11 e Mothman 00/02/05 non coperte.

## Altri eroi (31 dicembre)
- Black Widow: la carta Il Protocollo Mosca entra nella mano iniziale (6 carte), chiave `mano_inizio_carta`.
- Houdini (parziale): sullo scatto può piazzarsi in qualsiasi spazio (non distingue manovra/attacco).
- Cloak & Dagger (parziale): con 2+ danni da combattimento l'avversario scarta 1 carta e si guadagna 1 azione (un'unica pedina, non due).
- Yennenga: lo scudo di frecce apre una scelta quando subisce danno (nessuno o 1..N agli Arcieri). Willow (parziale): diventa Dark Willow quando lei o Tara subiscono danno, torna Willow a fine turno se adiacente a Tara; gli effetti delle carte Dark Willow non sono distinti.
- Lasciati a testo: Ciri (carte Caos non marcate), Elektra (salute dopo la resurrezione non nota), Martian Invader, Pandora, Geralt, Jill Trent, Little Red (simboli del cestino), Loki, Daredevil, Spider-Man, Re Artù.
- Carte scritte a mano anche per Geralt (00, 02, 06, 07, 09, 11) e Pandora (00, 01, 03, 04, 05, 09, 10): applicate solo le parti che il motore sa fare (non le parti su Tranelli, Sciagure rivelate, Equipaggiamento, ignora valore). Nuove condizioni `val_avv_is`, `avv_pv_min`. Carte automatiche: 879 su 1844.

## Notte del 31 dicembre: più effetti di carte
- Effetti scritti a mano (`strumenti/carte_a_mano.py`, ora 163 carte) per Chupacabra, Yennenga, Sun Wukong, Uomo Invisibile, Barbanera, Loki, Oda Nobunaga, She-Hulk, Dr Strange, Annie, Ciri, Eredin, Winter Soldier, Ms Marvel, Genio, T-Rex, Bloody Mary, Achille, Little Red, Dracula, Martian Invader, Black Widow, Wyatt Earp, Muhammad Ali, Jekyll/Hyde, Willow e Sherlock. Solo le parti che il motore sa fare; il resto resta a testo.
- Martian Invader: 4 segnalini invasione (giallo, verde, blu, arancio) come risorse; dopo un attacco con 2+ danni evoca 2 Alieni e ne attiva uno; le carte con icona colore valgono solo se attivo.
- Nuove condizioni: `avv_accerchiato` (avversario circondato da 2+ tuoi combattenti), `val_avv_is`, `avv_pv_min`, `segn_rango`.

## Vista 3D (31 dicembre)
- Pulsante «3D» nella fascia del tavolo: il tabellone (disegnato dalla stessa MappaVista, su una texture, senza luce così i colori restano veri) è steso su un piano; le pedine sono gettoni in piedi con ritratto circolare, base del colore della squadra e punti vita davanti. Restano fermi sul tavolo, non seguono la camera. Luce ambiente morbida.
- Comandi: mouse — sinistro trascina, destro ruota e inclina, rotella zoom; tocco — un dito sposta, due dita pizzicano per lo zoom, ruotano la mappa seguendo le dita e, salendo o scendendo, la inclinano. Clic e tocco scelgono nodi e pedine come nel 2D (raggio dal piano del tavolo).
- Non fatto: modelli 3D veri e miniature animate (servono Meshy e le pose idle), tessere 3D, effetti 3D; i numeri dei danni restano piatti sul tabellone. Non provato su iPad vero.
- Prove: `vista3d=1 yaw3d=35 pitch3d=32` nella riga di comando per fotografare la vista.

## 31 dicembre, mattina: regole finali (prima tornata)
- Spider-Man: «Senso di ragno» automatica (chi lo attacca dichiara il valore stampato prima della difesa).
- Daredevil: «Senso radar» parziale: con 2 o meno carte in mano compare «Scatto alla cieca» nel potenziamento dell'attacco (scarta la prima carta del mazzo e ne usa il valore). In difesa non è ancora previsto.
- Regolamento: nuova sezione «Segnalini, risorse e scelte».
- Ancora solo testo: Elektra (non si conosce il segnavita dopo la rinascita), Ciri (carte Chaos non marcate nei dati), Pandora, Cappuccetto Rosso, Jill Trent, Cloak & Dagger (parziale).

## 31 dicembre: Cappuccetto Rosso e il cestino
- Dal regolamento «Little Red vs Beowulf» (PDF fornito da Stefano) e dall'immagine delle carte: il cestino è la carta in cima agli scarti; il suo simbolo (pelle, coltello, belladonna; jolly per Cestino e «Cosa c'è nel mio cestino?») decide quali effetti si risolvono. All'inizio vale jolly. La carta in gioco non conta come cestino.
- Motore: condizione `cestino`, opzioni di `scegli_fx` con `se`, op `riprendi_carta`, condizione `gregario_adiacente_avv`, difesa con un attacco se il simbolo c'è (`difesa_se`).
- Carte con simbolo e effetto vincolato: 00, 01, 03, 04, 05, 07, 08, 09, 11; la 02 (Cacciatore adiacente: valore 6) è applicata.
- Limite: la carta «Mai lasciare il sentiero» (09) non ha un simbolo suo nei dati (nell'immagine compare in tre banner ma il mazzo ne ha 2 copie): conta come carta senza oggetto se finisce in cima agli scarti.

## 31 dicembre: nuovo modulo TTS «Unmatched TH» (3628975560)
Confronto con il modulo «Ru e EN»:
- Ha i cartoncini eroe di tutti gli 8 combattenti che mancavano (copiati in `contenuti/unmatchedtts/eroi_th/`) e corregge i dati: Philippa 12 pv + Dijkstra (6 pv, mischia), Leonardo + Splinter (9 pv), R&G di Amleto 6 pv, Attori di Shakespeare 3 gettoni da 1 pv, Bruce Lee movimento 3.
- Ha 9 combattenti in più (Ancient Leshen, Donatello, Krang, Michelangelo, Raphael, Robert Muldoon, Shredder, Titania, Yennefer e Triss) non ancora importati. Non ha Martian Invader, Mothman e Wyatt Earp, che restano dal vecchio modulo.
- `strumenti/eroi_modulo_th.py` applica le schede: abilità automatiche per Bruce Lee, Bullseye (portata 5), Leonardo (muove un combattente di 1 a inizio turno), Philippa (pesca fino a 4), Tomoe Gozen (attacco d'opportunità: nuovo `_opportunita` nel motore), Amleto (Essere / Non essere). Shakespeare e Wayward Sisters: solo testo.

## 31 dicembre - Vista 3D con le miniature dei moduli
- Nuovi moduli letti: Official, Alien, Cobble and Fog (piu 5 PDF bgg non ancora letti). Contengono poche sculture 3D;
  il grosso e nel modulo TH (45 modelli) e nel Ru/EN.
- Estratte 43 sculture OBJ, convertite in GLB (`strumenti/converti_modelli3d.py`), 25 collegate ai combattenti in
  `contenuti/unmatchedtts/modelli3d/mappa.json`. Le altre (TMNT, Titania, Triss, Yennefer, Leshen, Shredder, Krang, Sorelle)
  restano sul Mac in `importato_3d/` finche quei combattenti non entrano nel gioco.
- Solo 7 sculture hanno la texture nel modulo; le altre sono bianche e vengono colorate come resina con la squadra.
- `ui/vista_3d.gd`: l'eroe con modello usa la miniatura, gli altri il gettone col ritratto. Pedine ferme, mai rivolte alla camera.
- Non fatto: terreni 3D veri (la mappa e ancora il tabellone 2D steso su un piano), idle animate, prova su iPad.
- Test: motore 59/59, abilita 70/70, simulazione 0 errori 0 stalli, glifi ok.

## 31 dicembre - 9 combattenti nuovi dal modulo TH
- Importati Titania, Donatello, Michelangelo, Raffaello, Ancient Leshen, Robert Muldoon, Shredder, Krang, Yennefer e Triss (strumenti/th9_dati.py + strumenti/importa_th9.py): mazzi da 30 carte con immagini, valori e testi italiani letti a mano.
- Effetti automatici solo su una parte delle carte; le abilità sono scritte ma non ancora automatiche. Krang: il simbolo "?" è il Dado della Distruzione Suprema (non implementato; lo slancio delle carte col dado è stato messo a 2/3 dove visibile, il resto è testo). Da Krang mancano le macchine, da Muldoon le trappole, da Shredder i soldati del Piede.
- Miniature 3D per 8 dei 9 (Muldoon senza modello): argilla senza texture.

## 31 dicembre - testi delle carte TH e mazzi corretti
- Leonardo, Tomoe Gozen, Philippa: tipo, valore, slancio, tipo di combattente e testo riletti dalle carte (`strumenti/th_testi.py`); tolta la 31a carta "eroe" inutile.
- Hamlet, William Shakespeare, The Wayward Sisters: i mazzi erano sbagliati (numeri di mazzo del modulo che si ripetono tra personaggi, quindi molte carte erano di altri eroi). Ricomposti con le carte vere del modulo (`strumenti/th_hs.py`): 30 carte ciascuno, testi in italiano. Effetti ancora solo scritti: verso di Shakespeare, calderone e incantesimi delle Sisters (queste restano nascoste: tre eroine e incantesimi mancanti).
- Sinbad, T. Rex, Harry Houdini: controllati con le carte del modulo TH (30 carte, valori, slancio e testi coincidono); tolta l'etichetta "solo valori". Ora l'unico combattente nascosto è The Wayward Sisters (tre eroine e incantesimi da implementare).
- Verso di Shakespeare attivo: le carte giocate vanno nel verso (non negli scarti), a 10 sillabe esatte scatta il completamento dell'ultima carta, a 10 o più si scarta il verso. Le carte ORRORE valgono +1 per ogni ORRORE nel verso e fanno danni per ogni altra carta. Il pannello mostra «Verso n/10 sillabe». Completamenti attivi: pescare, azioni, cura, danno, rimettere in mano; gli altri restano scritti. Nuovo ritratto per Hamlet.
- The Wayward Sisters sbloccate: tre sorelle da 6 punti vita (si perde quando cadono tutte e tre), le carte giocate vanno nel calderone, ogni carta ha il suo ingrediente (serpente, artiglio, pipistrello). Dopo un attacco si può lanciare uno dei 4 incantesimi del libro (tolti dal pezzo «Cauldron» del modulo), poi il calderone si svuota. Attivi: Doppio doppio e Fatica e travaglio (+1 per simbolo), Famiglio curioso (riprende l'ultima carta del calderone), Qualcosa di malvagio ci attende (due incantesimi senza scartare). Ancora solo scritti: carte che prendono dagli scarti, Profezia, Rimedio innaturale, Allineamento degli astri, Difesa magica.

## 31 dicembre - confronto con i regolamenti ufficiali (5 PDF letti)
- Regole base (bgg287249): azioni, mano 5/7, esaurimento con 2 danni, effetti del difensore per primi, vittoria all'eroe sconfitto: coincidono col motore.
- Regole di set (bgg422492 Battle of Legends vol. 3, bgg432804 TMNT): attivati Michelangelo (mano da 3, pesca dopo attacco/stratagemma) e Raffaello (azione extra alla prima sconfitta del turno). Già attivi Leonardo e Chupacabra; parziali Barbanera e Loki.
- Ancora da fare: porte (Heorot), nastro trasportatore e sensi unici di Santa's Workshop, combattenti grandi, doblone/tesoro di Barbanera, miserie di Pandora, trucchi di Loki, invenzioni di Donatello; gioco a squadre 2 contro 2 da verificare; modalità cooperativa «Adventures» (bgg358954 e bgg432803: Mothman, Martian Invader, Shredder, Krang) non presente.

## Regole speciali del volume 3 (Barbanera, Pandora, Loki)
- Barbanera: dobloni e Scrigno (3 in tutto), effetti dorati «a meno che non paghi» (riscatto: l'avversario sceglie se pagare, solo se lo Scrigno ne ha abbastanza), Saccheggio ruba dallo Scrigno, Queen Anne's Revenge cala col riscatto pagato ed è inannullabile, il doblone si paga solo sul danno da combattimento.
- Pandora: Vaso con le 7 sciagure lette dal PDF (piume, Speranza, Sventura, Dolore, Fatica...), 3 piume = danno pari alle sciagure rivelate, rimescolo a fine turno; i Cacodemoni partono in riserva. Carte attive: Bellezza di Afrodite, Senno di poi, Guidata dal fato, Curiosità di Hera, Inganno di Zeus.
- Loki: Tranelli con effetto diverso se giocati da Loki o da altri, passaggio nella mano avversaria, ripresa se scartati, Ragnarok, Subdolo, Laevateinn (sceglie in automatico il Tranello, altrimenti il potenziamento più alto), Disputa crudele, Dio dispettoso, Mutaforma, Scommessa di Sindri. NON ancora: In cerca di guai.
- Prove: abilità 99/99, motore 59/59. IA contro IA a livello 2 (40 partite): Pandora vince poco contro Golden Bat (7,5%), da tenere d'occhio.
- Donatello: invenzioni sotto la scheda (+1 attacchi, +1 difese, azione per stratagemma), rimozione scarti, Cortocircuito, Pensare in anticipo; Furgone senza il danno e Il futuro del ninjutsu senza l occhiata sono parziali.
- Ancora da fare: mappe (porte, nastro di Santa's Workshop), Adventures.

## Mappa Santa's Workshop (nastro e sensi unici)
- Mappa `santa_workshop` generata da `strumenti/mappa_santa.py` (nodi rilevati + collegamenti corretti a mano sull'immagine).
- Nastro trasportatore: a fine di OGNI turno chi è sul nastro avanza di uno spazio libero; dall'ultimo spazio si schiera nel cesto dei regali (spazio libero a scelta del proprietario). Campo `nastro` / `nastro_zona`.
- Sensi unici: campo `sensi_unici` (coppie da→a); `vicini_mov` li applica a movimento e ricerca percorsi, restano adiacenti e nella stessa zona.
- DA VERIFICARE a occhio: i collegamenti e le frecce dei sensi unici sono stati letti dall'immagine; alcuni potrebbero essere sbagliati. Porte di Heorot: ancora da fare. Combattenti grandi: il nastro non li sposta (non gestito).

## Mappa Heorot (porte)
- Mappa `heorot` da `strumenti/mappa_heorot.py` (nodi rilevati, collegamenti e zone corretti a mano; aggiunte le zone grigia e rossa che il rilevamento non vedeva).
- 4 porte (i segni di artiglio sulla plancia): stato `porte` (aperte all'inizio). Durante la manovra: chiudere è gratis, aprire costa 1 spazio di movimento del combattente; al massimo 3 chiuse (i 3 segnalini del regolamento). Una porta chiusa toglie il collegamento (movimento, attacchi, adiacenza) e spezza la zona se è sul percorso più breve.
- L'IA non usa le porte (le lascia aperte). Vista 3D: le porte non sono ancora disegnate. Telefono: etichette generiche "Chiudi/Apri porta N".
- DA VERIFICARE: il regolamento parla di 3 segnalini ma sulla plancia vedo 4 segni di artiglio; ho usato 4 posti con massimo 3 chiuse. Grandi combattenti non gestiti (non ce ne sono in questo set).

## Controllo di bilanciamento (IA livello 2, 30-40 partite per coppia)
- Pandora: 63% contro Loki, 100% contro Bloody Mary, 40% contro Spider-Man, 25% contro Golden Bat.
- Donatello: 43% contro Golden Bat, 53% contro Loki, 60% contro Spider-Man.
- Le percentuali basse viste prima (7,5% e 22,5%) erano campioni troppo piccoli: nessuna modifica a regole o IA. Da riprovare a mano con partite vere.

## Tre effetti completati
- Loki, In cerca di guai: la difesa dell'avversario torna in mano, Loki guarda la mano e sceglie quale difesa deve giocare (solo difese usabili).
- Donatello, Furgone da festa: 2 danni a un avversario attraversato (uno che sta su un percorso più breve fra partenza e arrivo).
- Donatello, Il futuro del ninjutsu: guarda la prima carta di un mazzo qualsiasi e puoi metterla in fondo.

## Abilità completate nel giro finale
Cloak & Dagger (Umbra, Rifrazione), Elektra (Resurrezione), Ancient Leshen, Yennefer (potenzia, scelta Yennefer/Triss non implementata), Eredin (mov 3), Tesla (spostamento di 1), Daredevil (scatto alla cieca anche in difesa), Ghost Rider (Fuoco infernale: mov 4, danno a chi attraversi), Achille (Patroclo: scarta 2), Moon Knight (Khonshu immune ai danni non da combattimento), Dr. Sattler (segnalino su ogni alleato mosso), Donatello (Inventivo), Houdini, Jekyll, Sherlock, Willow, Re Artù.
Restano solo testo/parziali per mancanza di dati o regole: Ciri (icone Caos), Jill Trent (gadget), Titania (incanti), Muldoon (trappole), Shredder, Krang, Marziano, Mothman (modalità cooperativa), Sorelle (calderone), Shakespeare (versi), Black Panther, T. Rex (pedina grande), Alice, Beowulf (Furia). Regole del set Witcher non disponibili.

Beowulf (Furia) e Black Panther (Tuta) verificati già implementati: marcati completi. Alice parte sempre GRANDE (scelta iniziale non offerta).

Combattenti con abilità incomplete (flag `incompleto` nei dati, 13 del set TTS) sono grigi e non scegliibili in selezione, stanza e telefono, e non vengono scelti a caso.

Ritratti: render 3D dalla miniatura (33 combattenti, strumenti/ritratti_3d.gd) o ritaglio dell'illustrazione di una carta (16), applicati da strumenti/ritratti_applica.py in contenuti/unmatchedtts/ritratti/. 23 combattenti (carte solo in inglese, senza immagine né modello) restano col medaglione: servono le immagini dai moduli TTS.

Immagini delle carte importate dai moduli TTS (TH/Ru-En) per 31 combattenti che avevano solo i valori (367 carte): facce estratte, chiave tipo/valore/slancio letta con OCR (strumenti/facce_chiave.py), abbinamento ottimo (facce_assegna.py, facce_applica.py). Saltati per dati locali non allineati (facce duplicate): Eredin, Ciri, Geralt, Jill Trent, Tesla, Annie Christmas. Senza mazzo nei moduli presenti: Marziano, Mothman, Wyatt Earp.

Miniature 3D: estratte dai bundle Unity dei moduli TTS (strumenti/bundle_a_glb.py: mesh alleggerita a 30000 facce, senza texture, grigio) per altri 20 combattenti; ora 56 modelli. Ritratti rifatti (render 3D per 56, ritaglio carta per 10). Mancano modelli e ritratti per: Pandora, Loki, Barbanera, Chupacabra, Golden Bat, Achille, Black Panther, Bloody Mary, Yennenga, Sorelle, Jill Trent, Tesla, Annie Christmas, Marziano, Mothman, Wyatt Earp (bundle negli altri moduli o non importati). Le carte dei moduli TH hanno illustrazioni sfocate con filigrana «Restoration Games» (così sono nel modulo).

Altri 10 modelli 3D dai moduli (Pandora, Loki, Barbanera, Chupacabra, Golden Bat, Black Panther, Annie Christmas, Jill Trent, Tesla, Mothman): 66 modelli. Scartati Marziano e Wyatt Earp (mesh sbagliata). Senza modello: Achille, Bloody Mary, Yennenga, Sorelle.

Recuperati i segnalini dei gregari (Shuri, Wong, Maria Hill, Misty Knight, Huntsman, Tara, Faith, Giles/Xander, Charlie, Doc Holliday) che il ritratto dell'eroe aveva sostituito.
