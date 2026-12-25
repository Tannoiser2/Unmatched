# Documentazione tecnica

## Struttura

```
motore/motore.gd      regole: stato, scelte permesse, effetti, viste per giocatore
motore/ia.gd          IA a quattro livelli
motore/contenuti.gd   caricamento e verifica delle espansioni
contenuti/base/       espansione originale (generata da strumenti/genera_base.py)
ui/                   schermate Godot (menu, selezione, tavolo, tutorial, regolamento, editor…)
rete/rete.gd          stanze su Firebase via REST;  rete/qr.gd  codici QR
web/telefono/         plancia per smartphone (HTML e JavaScript, niente da installare)
web/tv/               tavolo in Canvas 2D per i televisori senza WebGL 2
web/comune.js         parti comuni alle due pagine
firebase/             regole di sicurezza dedicate
strumenti/            simulatore, prove, importatore, costruzione web
```

## Il motore

Lo stato di una partita è un `Dictionary` fatto solo di interi, stringhe, `Array` e `Dictionary`:
si salva in JSON così com'è. Ogni momento in cui qualcuno deve decidere è un'**attesa**:

```
stato.attesa = { g: giocatore, tipo: "azione" | "difesa" | "mov" | …, opz: [scelte permesse], msg }
```

`Motore.applica(stato, indice)` è l'unico modo di far avanzare la partita. Interfaccia, IA, telefoni,
tutorial e simulatore passano tutti di lì, quindi un'azione non permessa non può essere eseguita.
Gli effetti stanno su una **pila** di cornici (`fx`, `risolvi`, `scarta`, `sposta_fx`, `bersaglio`…):
se un effetto chiede una scelta, la pila resta ferma finché la scelta non arriva.

Combattimento: carta coperta → difesa → scoperta → «subito» → «durante» → danni → «dopo» → abilità.
La precedenza fra attaccante e difensore è un parametro (`regole.priorita`).

Regole configurabili (`cfg.regole`): `azioni_per_turno`, `limite_mano`, `mano_iniziale`,
`pesca_manovra`, `danno_fatica`, `vittoria` (`eroi` o `tutti`), `turni_max`, `priorita`.

## Formato dei contenuti

`espansione.json` contiene `carte`, `combattenti`, `mappe`.

- **Carta**: `nome`, `tipo` (attacco, difesa, versatile, stratagemma), `val`, `slancio`,
  `chi` (tutti, eroe, gregario), `testo`, `fx` (elenco di effetti), facoltativi `immagine` e `dorso`.
- **Effetto**: `quando` (subito, durante, dopo, gioco), `op` (pesca, scarta, danno, cura, muovi,
  valore, annulla, azione, stato, rimescola), `n`, bersaglio `a` (io, avv, eroe, alleati,
  nemici_adiacenti, nemici_zona, scelta_nemico, scelta_nemico_zona, scelta_alleato) oppure `chi`
  (io, avv) per pesca e scarto, `se` (condizioni: vinto, adiacente, senza_difesa, avv_tipo, io_tipo,
  pv_max, avv_pv_max, mano_min, mano_max, gregari_min, alleato_vicino…), `per` e `ogni` per i valori
  che crescono (gregari_vivi, pv_persi, carte_mano, alleati_adiacenti).
- **Combattente**: `eroe`, `gregari`, `mov`, `abilita` (innesco `quando`: attiva, inizio_turno,
  fine_turno, dopo_manovra, attacca, difende, combattimento_vinto), `mazzo`, stile dell'IA in `ia`.
- **Mappa**: `nodi` (coordinate in un rettangolo 1000 x 620, `zone`, `vicini`), `zone`, `partenze`.

`Contenuti.verifica()` segnala mazzi incompleti, carte inesistenti, collegamenti a senso unico.

## Intelligenza artificiale

L'IA non legge lo stato vero. `Motore.determinizza(stato, g, seme)` le dà una copia in cui tutto ciò
che `g` non può sapere è rimescolato fra le carte non ancora viste: mani e mazzi altrui, ordine del
proprio mazzo, carta d'attacco coperta. Conta le carte uscite, non sbircia.

- **Principiante**: scelta rapida a regole, con molta casualità.
- **Intermedio**: per azioni e difese prova ogni scelta su un campione delle carte nascoste e guarda
  la posizione a fine turno (Monte Carlo a un campione).
- **Esperto**: tre campioni, previsione fino alla risposta avversaria.
- **Maestro**: sei campioni, due giri di previsione.

La valutazione pesa punti vita, eroi, carte in mano e nel mazzo, condizioni, minacce subite e
portate, distanza dal bersaglio; i pesi cambiano con lo stile del combattente (`aggressivita`,
`prudenza`, `distanza`). Movimenti e bersagli si scelgono con la valutazione statica.

## Rete e sicurezza

Chi apre la stanza fa da **arbitro**: tiene lo stato vero e applica le mosse dei telefoni solo se
arrivano dal posto giusto, per la mossa attesa in quel momento (`sequenza:indice`).
Radice del database: `arena/rooms/<codice>`.

```
host, created, status, open, cfg      dati della stanza
seats/<n>                             chi siede: uid, nome, combattente, ultimo segnale
game/c, game/s                        catalogo e stato pubblico (TV, spettatori)
labels/<uid>                          stato privato di un giocatore: la sua mano, le sue scelte
acts/<chiave>                         mosse inviate: { s: posto, k: "m", v: "sequenza:indice" }
```

Regole dedicate in `firebase/regole_arena.json`: `labels/<uid>` lo legge solo quel giocatore (e
l'arbitro); `acts` lo legge solo l'arbitro; un posto lo scrive solo chi lo occupa; `game` e `status`
solo l'arbitro. Vanno inserite nel file delle regole del progetto Firebase sotto la chiave `"arena"`
e pubblicate. **Finché non sono pubblicate vale la regola comune della ludoteca**, con cui la stanza
funziona ma tutta la stanza è leggibile da qualunque utente collegato: le mani non sono protette.

Le chiavi nel codice (`apiKey`, indirizzo del database) identificano il progetto e sono pubbliche
per natura; nel repository non ci sono credenziali di servizio.

Disconnessioni: il telefono manda un segnale ogni 8 secondi; dopo 30 secondi di silenzio l'IA gioca
al suo posto, e smette appena il segnale torna. Il telefono conserva la propria identità e il posto,
quindi rientra da solo. L'arbitro salva a ogni mossa; da «Partite salvate» la stanza si riapre con lo
stesso codice.

## Prove

| Che cosa | Come |
| --- | --- |
| Meccaniche | `strumenti/prova_motore.gd` (59 controlli) |
| Lezioni | `strumenti/prova_tutorial.gd` |
| Partite intere | `strumenti/simula.gd`, con controlli di coerenza a ogni mossa |
| Rete e regole | `strumenti/finto_firebase.mjs` (applica le regole vere) + `prova_telefoni.mjs` |
| Pagine | `strumenti/prova_pagine.mjs`: telefono e TV in Chrome, gioco web |
| Glifi | `strumenti/controlla_glifi.py` |


## Evocazione e riserva dei gregari

Un gregario con `"riserva": true` (campo della voce in `gregari`) non parte in campo: sta in riserva e, se viene sconfitto, vi torna con i punti vita pieni. Le carte e le abilità lo portano in campo con l'operazione `evoca` (`n`, `dove`: `adiacente`, `zona`, `qualsiasi`), che chiede al giocatore lo spazio con la scelta `schiera`. `scambia` sposta l'eroe in uno spazio libero della sua zona e lascia un gregario in quello che libera.

Altre operazioni: `imposta` (il valore della carta diventa `n`), `azzera_avv` (si ignora il valore avversario), selettore `gregari` per `muovi`, selettore `scelta_nemico_accerchiato:N`. Condizioni: `gregari_adiacenti_avv_min`, `gregari_zona_avv_min`, `gregari_zona_min`, `nemico_accerchiato_min`. Conteggio: `per: gregari_adiacenti`. Prove: `strumenti/prova_evocazione.gd`.
