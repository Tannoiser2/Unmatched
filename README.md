# Arena dei Duellanti

Piattaforma di duelli tattici asimmetrici in Godot 4.7: combattenti con mazzo, punti vita, abilità e
gregari propri; arene a nodi e zone; carte che fanno da attacco, da difesa e da corsa.

È un gioco **originale**: nome, regolamento, combattenti, carte, arene, grafica e suoni sono fatti
per questo progetto. Il motore non conosce nessun combattente: legge tutto da file JSON, quindi
si possono aggiungere contenuti con l'editor o importandoli **in locale** da Tabletop Simulator.

## Cosa c'è

- **Motore parametrico** (`motore/`): turni, manovre, combattimenti, stratagemmi, effetti con
  precedenze, condizioni, abilità, fatica, squadre, vittoria. Tutto configurabile da dati.
- **Combattenti di Unmatched** importati dal modulo TTS (`contenuti/unmatchedtts/`): Spider-Man, Golden Bat,
  Squirrel Girl, Bullseye e Bruce Lee con tutte le carte attive; gli altri con i soli valori (vedi `documenti/AVANZAMENTO.md`).
- I sei combattenti e le tre arene inventati all'inizio (`contenuti/base/`) non si scelgono più: servono al tutorial e alle prove.
- **Regole ufficiali di Unmatched**: fatica a tutte le pedine, senza danni vince il difensore, nessun limite di giri.
- **IA a quattro livelli** (Principiante, Intermedio, Esperto, Maestro) che non vede le carte nascoste.
- **Modalità**: partita rapida, contro IA, più umani sullo stesso schermo, squadre 2 contro 2,
  sole IA da guardare, online, TV come tavolo con i telefoni come plancia (QR, niente da installare).
- **Tutorial** in nove lezioni a turni guidati, **regolamento** con indice, ricerca e schemi,
  **editor** di carte, effetti, combattenti, mazzi, arene ed espansioni.
- **Simulatore** senza grafica per migliaia di partite fra IA, con statistiche e controlli.
- **Importatore** da Tabletop Simulator (`strumenti/importa_tts.py`).

## Provarlo

Aprire la cartella con Godot 4.7 e premere Esegui. Oppure, dopo la pubblicazione:
`https://tannoiser2.github.io/Unmatched/` (telefoni: `…/telefono/`, TV senza WebGL 2: `…/tv/`).

## Comandi utili

```
godot --headless --path . -s strumenti/prova_motore.gd        # prove delle meccaniche
godot --headless --path . -s strumenti/prova_tutorial.gd      # tutte le lezioni sono percorribili
godot --headless --path . -s strumenti/prova_originali.gd     # regole ufficiali ed effetti dei combattenti originali
godot --headless --path . -s strumenti/simula.gd -- partite=1000 livelli=1,1
python3 strumenti/controlla_glifi.py                          # nessun carattere fuori dai font
strumenti/costruisci_web.sh godot                             # versione web completa in build/web
```

## Documenti

- `documenti/AVANZAMENTO.md`: che cosa è fatto, che cosa è stato verificato e come, che cosa resta.
- `documenti/TECNICA.md`: architettura, formato dei dati, rete e sicurezza, IA.
- `documenti/IMPORTAZIONE.md`: come importare un modulo di Tabletop Simulator.
- `documenti/STATISTICHE.md`: risultati delle partite automatiche.

## Pubblicazione

Solo a richiesta: Actions → *Pubblica* → *Run workflow*, oppure un commit con `[pubblica]` nel messaggio.
La cartella `ludoteca/` contiene la scheda per il portale.

## Contenuti di terzi

Le carte, le plance e i ritratti in `contenuti/unmatchedtts/` vengono dal modulo di Tabletop Simulator
(materiale di Restoration Games). Font: Cinzel e Alegreya, licenza SIL Open Font (testi in `font/`).
