# Avanzamento

Aggiornato il 25 dicembre 2026.

## Interpretazione seguita

- Il gioco è **originale**: nome («Arena dei Duellanti»), regolamento, sei combattenti, 51 carte,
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
| IA a quattro livelli | fatto | confronti in `STATISTICHE.md`; non vede le carte nascoste (prova dedicata) |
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
7. **Esperto e Maestro quasi alla pari.** Vedi `STATISTICHE.md`.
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
