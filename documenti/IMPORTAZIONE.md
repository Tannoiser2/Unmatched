# Importare contenuti da Tabletop Simulator

L'importazione avviene **solo in locale**: i file finiscono nella cartella dei dati del gioco sul tuo
computer, fuori dal repository. Usa soltanto materiale che hai il diritto di usare.

## Che cosa serve

- Python 3 con Pillow: `pip3 install pillow`
- Il modulo: un file `.ttsmod` / `.zip` (JSON più cartella delle immagini), oppure il JSON di un
  salvataggio di TTS con accanto la cartella delle immagini scaricate.

## Comando

```
python3 strumenti/importa_tts.py "Desktop/Ludoteca/Unmatched/<modulo>.ttsmod" --nome "Nome espansione"
```

Opzioni: `--id` (nome breve), `--dest` (altra cartella), `--valori valori.json`, `--qualita 95`,
`--soglia-mappa` (pixel oltre i quali un'immagine larga è considerata una mappa).

Destinazione predefinita (macOS):
`~/Library/Application Support/Godot/app_userdata/Arena dei Duellanti/importati/<id>/`

## Che cosa fa

1. Trova il JSON del modulo e scorre **tutti** gli oggetti, anche dentro sacchetti e stati alternativi.
2. Per ogni mazzo legge il foglio (`FaceURL`, `NumWidth`, `NumHeight`) e **ritaglia** ogni carta.
   Nessun ridisegno e nessun ridimensionamento: ogni carta conserva pixel, proporzioni e risoluzione.
3. Salva i **dorsi**: uno per mazzo, oppure uno per carta se il mazzo ha dorsi diversi (`UniqueBack`).
4. Salva le immagini di pedine e tessere (**ritratti**) e quelle grandi e larghe o le plance (**mappe**).
5. **Organizza** per contenitore: ogni sacchetto (o mazzo) di primo livello diventa un combattente,
   con il suo mazzo e le copie contate; la prima pedina del gruppo diventa il ritratto dell'eroe.
6. Scrive `espansione.json`, che il gioco carica all'avvio insieme alle altre espansioni.

## Che cosa resta da fare a mano

Un'immagine non dice al motore quanto vale una carta. Le carte importate nascono con
`"da_completare": true`: tipo, valore, slancio, chi può usarle ed effetti si inseriscono

- dall'**Editor** del gioco, carta per carta (l'immagine resta quella importata), oppure
- tutti insieme con `--valori valori.json`:

```json
{ "Nome della carta": { "tipo": "attacco", "val": 4, "slancio": 1, "chi": "eroe",
    "fx": [ { "quando": "dopo", "op": "pesca", "n": 1, "se": { "vinto": true } } ] } }
```

Per i combattenti vanno completati punti vita, movimento, gregari e abilità; per le mappe vanno
disegnati i nodi, i collegamenti e le zone sopra l'immagine (Editor → Arene).

## Limiti

- Le espansioni importate si usano nel gioco aperto da Godot o in una versione per computer:
  la versione web pubblicata non le contiene.
- Nelle partite con i telefoni, le carte importate compaiono sul telefono composte a testo
  (nome, valore, testo), perché le immagini non lasciano il dispositivo.
- Stato della prova: l'importatore è verificato su un modulo costruito apposta (mazzi 5x3 e 10x7,
  copie, sacchetti, pedine, plancia). Sul modulo vero in `Desktop/Ludoteca/Unmatched` non è stato
  ancora eseguito: vedi `AVANZAMENTO.md`.
