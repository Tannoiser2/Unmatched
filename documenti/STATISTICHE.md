# Statistiche delle partite automatiche

Generate con `strumenti/simula.gd`. I dati grezzi sono in `sim_a.json` e `sim_b.json`.

## Diecimila partite fra IA di livello Intermedio

10000 partite a due, tutti gli accoppiamenti fra i sei combattenti, sulle tre arene, alternando chi comincia. A ogni mossa il simulatore controlla: punti vita in scala, una sola pedina per nodo, nessuna carta creata o persa, sempre almeno una scelta disponibile.

| Misura | Valore |
| --- | --- |
| Errori del motore | 0 |
| Anomalie ai controlli | 0 |
| Situazioni di stallo (limite di 60 giri) | 0 |
| Durata media | 21.0 turni, 120 decisioni |
| Durata: partita più corta, mediana, più lunga | 3, 20, 40 turni |
| Vittorie di chi comincia | 55.6% |
| Pescate a mazzo finito (fatica) | 7247, cioè 0.72 a partita |

### Percentuali di vittoria per combattente

| Combattente | Vittorie | Partite |
| --- | --- | --- |
| Brunilde | 52.6% | 3340 |
| Capitana Riva | 52.0% | 3332 |
| Corvo | 50.9% | 3332 |
| Dottor Malachia | 50.0% | 3332 |
| Il Monaco | 49.6% | 3332 |
| Dama Vesper | 44.9% | 3332 |

### Scontri diretti (vittorie del combattente della riga)

| | Brunilde | Corvo | Dottor Malachia | Il Monaco | Capitana Riva | Dama Vesper |
| --- | --- | --- | --- | --- | --- | --- |
| Brunilde | — | 56% | 45% | 42% | 46% | 75% |
| Corvo | 44% | — | 59% | 57% | 43% | 51% |
| Dottor Malachia | 55% | 41% | — | 44% | 43% | 67% |
| Il Monaco | 58% | 43% | 56% | — | 80% | 10% |
| Capitana Riva | 54% | 57% | 57% | 20% | — | 72% |
| Dama Vesper | 25% | 49% | 33% | 90% | 28% | — |

Ogni casella conta circa 666 partite: uno scarto di tre o quattro punti è rumore.

### Uso delle azioni

| Azione | Volte | Quota |
| --- | --- | --- |
| Manovra | 223186 | 50.7% |
| Attacco | 147569 | 33.5% |
| Stratagemma | 53438 | 12.1% |
| Abilita | 15958 | 3.6% |

### Carte più e meno giocate (attacchi, difese e stratagemmi; gli scarti per lo slancio non contano)

Le più giocate: Sangue freddo (33825), Passo laterale (33774), Finta (29847), Respiro profondo (7662), Palmo aperto (6715), Calcio rotante (6520), Guardia ferma (6515), Contrattacco (6180).

Le meno giocate: Corazza a piastre (2285), Elisir (2239), Colpo di pistola (2158), La muta si muove (1570), Artigli (1553), Morso (1508), Miasma (1221), Trasmutazione (920).

### Arene

| Arena | Partite | Durata media |
| --- | --- | --- |
| La Fucina Spenta | 3360 | 20.8 turni |
| Il Giardino degli Specchi | 3340 | 20.7 turni |
| Il Ponte delle Nebbie | 3300 | 21.5 turni |

## Che cosa dicono i numeri

- **Solidità.** Nessun errore, nessuna anomalia e nessuno stallo in diecimila partite.
- **Equilibrio.** I combattenti stanno fra il 45% e il 53%. L'Arciera è la più debole in mano all'IA; i primi giri di prova davano la Fabbra all'81% e l'Alchimista al 17%, corretti ritoccando punti vita e tre carte.
- **Vantaggio del primo.** Chi comincia vince il 55,6% delle volte: è un vantaggio reale, non ancora compensato da una regola.
- **Fatica.** Il mazzo finisce in circa tre partite su quattro: la gestione delle carte conta davvero.

## I livelli dell'IA a confronto

| Sfida | Partite | Risultato |
| --- | --- | --- |
| Principiante contro Intermedio | 300 | 11% a 89% |
| Intermedio contro Esperto | 120 | 44% a 56% |
| Esperto contro Maestro | 200 | 43,5% a 56,5% (due serie da 100: 33 a 67 e 54 a 46) |

Il salto fra Principiante e Intermedio è netto. Fra Intermedio, Esperto e Maestro il vantaggio c'è ma è piccolo, e fra Esperto e Maestro le due serie non concordano: con questi campioni non si può dire che il Maestro sia stabilmente più forte. Una prima versione del Maestro, che guardava più lontano, perdeva con l'Esperto (45% su 120 partite) ed è stata sostituita.

## Altre configurazioni

| Configurazione | Partite | Errori | Stalli | Durata media |
| --- | --- | --- | --- | --- |
| Due contro due | 300 | 0 | 0 | 39,7 turni |
| Tre giocatori, tutti contro tutti | 300 | 0 | 0 | 28,3 turni |

Nel due contro due la squadra di chi comincia ha vinto il 60,3% delle partite.

## Livelli dell'IA (tre livelli, confronto equo)

Nel confronto fra livelli il simulatore scambia i livelli a metà partite e inverte l'ordine dei posti, così nessuno parte avvantaggiato (`livelli=a,b`).

| Confronto | Risultato |
| --- | --- |
| Intermedio contro Principiante | circa 65% per l'Intermedio |
| Maestro contro Principiante | circa 71% per il Maestro |
| Maestro contro Intermedio | circa 55% per il Maestro |

Il vecchio livello «Esperto» faceva 50,8% contro 49,2% con l'Intermedio su 240 partite: era equivalente ed è stato accorpato. Anche la messa a punto di 12 pesi di valutazione e di 10 parametri di gioco simulato ha dato solo rumore (± 3 punti), quindi non ha cambiato nulla. Per rendere la IA più forte restano la ricerca più profonda e l'apprendimento dai log scaricabili a fine partita.
