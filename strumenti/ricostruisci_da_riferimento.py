#!/usr/bin/env python3
"""Ricostruisce i mazzi dei combattenti importati dal TTS partendo dagli elenchi di riferimento
(documenti/umdb/schede_mazzi.json: nome, tipo, valore, slancio, copie e testo di ogni carta) e dalle
schede ufficiali (punti vita, movimento, gregari, abilità). Le carte nuove non hanno immagine: le disegna il gioco.
uso: ricostruisci_da_riferimento.py <espansione.json> <cartella_contenuto>"""
import json, sys, os, re
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from compila_da_testo import traduci
esp, cart = sys.argv[1:3]
QUI = os.path.dirname(os.path.abspath(__file__))
S = json.load(open(os.path.join(QUI, "..", "documenti", "umdb", "schede_mazzi.json")))
d = json.load(open(esp))
TIPI = {"ATTACK": "attacco", "DEFENSE": "difesa", "VERSATILE": "versatile", "SCHEME": "stratagemma"}
# pdf: (chiave repo, hero, pv, mov, distanza, [(gregario, pv, n, distanza)], gettoni gregario, [(abilità, testo)])
F = {
 "alice": ("alice", "Alice", 13, 2, False, [("Il Ciciarampa (Jabberwock)", 8, 1, False)], {"JABBERWO"}, [("Grande e piccola", "Quando piazzi Alice, scegli se comincia la partita GRANDE o PICCOLA. Se è GRANDE, +2 al valore delle sue carte attacco. Se è PICCOLA, +1 al valore delle sue carte difesa.")]),
 "angel": ("angel", "Angel", 16, 2, False, [("Faith", 8, 1, False)], {"FAITH"}, [("Redenzione", "Dopo che Angel o Faith attaccano, se hai perso il combattimento pesca 1 carta.")]),
 "annie-christmas": ("annie_christmas", "Annie Christmas", 14, 2, False, [("Charlie", 8, 1, True)], {"CHARLIE"}, [("Collana di perle", "+2 al valore degli attacchi di Annie se ha meno punti vita del difensore.")]),
 "beowulf": ("beowulf", "Beowulf", 17, 2, False, [("Wiglaf", 9, 1, False)], {"WIGLAF"}, [("Furia", "Beowulf comincia con 1 Furia. Quando subisce danno guadagna 1 Furia, fino a un massimo di 3.")]),
 "bigfoot": ("bigfoot", "Bigfoot", 16, 3, False, [("Il Jackalope", 6, 1, False)], {"JACKALOPE"}, [("Solitario", "Alla fine del tuo turno, se nella zona di Bigfoot non ci sono combattenti avversari, puoi pescare 1 carta.")]),
 "black-panther": ("black_panther", "Black Panther", 14, 2, False, [("Shuri", 6, 1, True)], {"SHURI"}, [("Tuta di vibranio", "Ogni volta che fai SCATTO (BOOST), pesca 1 carta. Le carte conservate nella tuta di vibranio si possono usare solo per lo SCATTO.")]),
 "black-widow": ("black_widow", "Black Widow", 13, 2, True, [("Maria Hill", 6, 1, True)], {"MARIA HILL"}, [("Missione pronta", "Prima di pescare la mano iniziale, aggiungi alla mano la carta Il Protocollo Mosca; poi mescola il mazzo e pesca 5 carte: parti con 6 carte.")]),
 "buffy": ("buffy", "Buffy", 14, 3, False, [("Giles / Xander (ne scegli uno)", 6, 1, False)], {"GILES", "XANDER"}, [("Passo da Cacciatrice", "Buffy può muoversi attraverso gli spazi con combattenti avversari, anche quando è mossa da effetti.")]),
 "cloak-and-dagger": ("cloak_dagger", "Cloak & Dagger", 8, 2, False, [], set(), [("Umbra", "Dopo che attacchi, se Cloak ha inflitto almeno 2 danni da combattimento, l'avversario scarta 1 carta."), ("Rifrazione", "Dopo che attacchi, se Dagger ha inflitto almeno 2 danni da combattimento, guadagna 1 azione.")]),
 "daredevil": ("daredevil", "Daredevil", 17, 3, False, [], set(), [("Senso radar", "DURANTE IL COMBATTIMENTO: se hai 2 o meno carte in mano, puoi fare SCATTO alla cieca con il tuo attacco o la tua difesa.")]),
 "doctor_strange": ("dr_strange", "Doctor Strange", 14, 2, True, [("Wong", 6, 1, True)], {"WONG"}, [("Patto oscuro", "Dopo ogni combattimento, se Doctor Strange ha giocato una carta, puoi infliggergli 1 danno: in tal caso la carta giocata va in fondo al mazzo invece che negli scarti, e pesca una carta.")]),
 "dr-ellie-sattler": ("dr_sattler", "Dr. Ellie Sattler", 13, 2, False, [("Dr. Malcolm", 7, 1, False)], {"MALCOLM"}, [("Intuizione", "Ogni volta che la Dr. Sattler o il Dr. Malcolm si muovono, piazza un segnalino Intuizione nel loro nuovo spazio. Sattler comincia con 5 segnalini; non si possono spostare una volta piazzati.")]),
 "dr-jill-trent": ("dr_jill_trent", "Dr. Jill Trent", 13, 2, False, [("Daisy", 6, 1, False)], {"DAISY"}, [("Gadgetologia", "All'inizio del tuo turno attiva uno dei tuoi gadget. Ogni volta che Jill Trent attacca, risolvi l'effetto del gadget attivo.")]),
 "elektra": ("elektra", "Elektra", 7, 2, False, [("La Mano", 1, 4, False)], {"THE HAND"}, [("Resurrezione", "La prima volta che Elektra verrebbe sconfitta, rimuovi lei e tutta la Mano dal tabellone: non è sconfitta. All'inizio del tuo prossimo turno risorge: gira il segnavita, mescola gli scarti nel mazzo e rimetti Elektra e la Mano sul tabellone, ognuno in una zona diversa.")]),
 "ghost-rider": ("ghost_rider", "Ghost Rider", 17, 2, False, [], set(), [("Fuoco infernale", "Ghost Rider comincia con 5 Fuoco infernale. Quando fai manovra puoi spenderne 1: il movimento di Ghost Rider diventa 4, può attraversare combattenti avversari e infligge 1 danno a ciascuno di quelli attraversati.")]),
 "harry-houdini": ("harry_houdini", "Harry Houdini", 14, 2, False, [("Bess", 5, 1, False)], {"BESS"}, [("Grande fuga", "Quando fai manovra e fai SCATTO, puoi piazzare Houdini in qualsiasi spazio invece di muoverlo (Bess si muove normalmente).")]),
 "king-arthur": ("king_arthur", "Re Artù", 18, 2, False, [("Merlino", 7, 1, True)], {"MERLIN"}, [("Scatto del re", "Quando Re Artù attacca, puoi fare SCATTO con quell'attacco: gioca la carta scatto coperta insieme alla carta attacco. Se l'avversario annulla gli effetti della carta attacco, lo scatto è scartato senza effetto.")]),
 "little-red": ("little_red", "Cappuccetto Rosso", 14, 2, False, [("Il Cacciatore", 9, 1, True)], {"HUNTSMAN"}, [("Cestino", "Risolvi l'effetto su una carta che giochi se il simbolo accanto all'effetto corrisponde all'oggetto nel tuo cestino. A inizio partita metti il CESTINO di Cappuccetto Rosso negli scarti.")]),
 "luke-cage": ("luke_cage", "Luke Cage", 13, 2, False, [("Misty Knight", 6, 1, True)], {"MISTY"}, [("Pelle impenetrabile", "Luke Cage subisce 2 danni in meno dagli attacchi in combattimento.")]),
 "medusa": ("medusa", "Medusa", 16, 3, True, [("Arpie", 1, 3, False)], {"HARPY"}, [("Sguardo", "All'inizio del tuo turno puoi infliggere 1 danno a un combattente avversario nella zona di Medusa.")]),
 "moon-knight": ("moon_knight", "Moon Knight", 16, 3, False, [], set(), [("Identità", "All'inizio del tuo turno Moon Knight si muove fino a 2 spazi. Khonshu aggiunge +2 al valore dei suoi attacchi e non subisce danni se non da combattimento; Mr. Knight aggiunge +1 a tutte le sue difese. Alla fine del tuo turno passi alla identità successiva: Moon Knight, Khonshu, Mr. Knight.")]),
 "ms-marvel": ("ms_marvel", "Ms. Marvel", 14, 2, False, [], set(), [("Elastica", "All'inizio del tuo turno puoi muovere Ms. Marvel di 1 spazio. Può attaccare bersagli a 2 spazi di distanza, ignorando le zone.")]),
 "nikola-tesla": ("nikola_tesla", "Nikola Tesla", 14, 2, True, [], set(), [("Sovraccarico elettrico", "Comincia con 1 bobina carica; alla fine del tuo turno carica 1 bobina. All'inizio del tuo turno, se entrambe le bobine sono cariche, infliggi 1 danno a ogni combattente avversario adiacente a Tesla e spostalo di 1 spazio.")]),
 "raptors": ("raptors", "Raptor", 7, 3, False, [("Raptor", 7, 2, False)], {"NESSUNO"}, [("Branco", "I Raptor aggiungono 1 al valore dei loro attacchi per ogni altro tuo Raptor adiacente al difensore.")]),
 "robin-hood": ("robin_hood", "Robin Hood", 13, 2, True, [("Fuorilegge", 1, 4, False)], {"OUTLAW"}, [("Tiro e fuga", "Dopo che attacchi, puoi muovere il combattente che ha attaccato fino a 2 spazi.")]),
 "she_hulk": ("she_hulk", "She-Hulk", 20, 2, False, [], set(), [("Lancia qualcosa", "All'inizio del tuo turno puoi scartare una carta per infliggere danni pari al suo valore SCATTO a un combattente nella tua zona.")]),
 "sinbad": ("sinbad", "Sinbad", 15, 2, False, [("Il Facchino", 6, 1, False)], {"PORTER"}, [("Viaggi", "Quando fai manovra puoi muovere i combattenti di +1 spazio per ogni carta VIAGGIO nei tuoi scarti.")]),
 "spike": ("spike", "Spike", 15, 2, False, [("Drusilla", 7, 1, False)], {"DRUSILLA"}, [("Ombre", "All'inizio del tuo turno puoi piazzare un segnalino Ombra in uno spazio qualsiasi adiacente a Spike o a Drusilla.")]),
 "t-rex": ("t_rex", "T. Rex", 27, 1, False, [], set(), [("Combattente grande", "Il T. Rex è un combattente grande: occupa due spazi, ignora le frecce a senso unico, non usa i passaggi segreti e può attaccare fino a 2 spazi di distanza, anche oltre altri combattenti. Alla fine del tuo turno pesca una carta.")]),
 "the-genie": ("the_genie", "Il Genio", 16, 3, True, [], set(), [("Potere infinito", "All'inizio del tuo turno puoi scartare 1 carta per guadagnare 1 azione.")]),
 "willow": ("willow", "Willow", 14, 2, True, [("Tara", 6, 1, True)], {"TARA"}, [("Dark Willow", "Quando Willow o Tara subiscono danno, Willow diventa Dark Willow. Alla fine del tuo turno, se Dark Willow è adiacente a Tara, torna Willow.")]),
 "winter-soldier": ("winter_soldier", "Winter Soldier", 15, 2, True, [], set(), [("Lavaggio del cervello", "Gli effetti delle carte del Soldato d'Inverno non possono essere annullati.")]),
}
COMPLETI = {"daredevil": 22, "elektra": 20}   # mazzi ufficiali piu piccoli; gli altri hanno 30 carte
rap = []
for pdf, (key, nome, pv, mov, dist, greg, tok, abil) in F.items():
    fk = "unmatchedt_" + key; f = d["combattenti"][fk]
    vecchie = [m["c"] for m in f["mazzo"]]
    mazzo = []
    for k, r in enumerate(S[pdf]):
        p = r["pers"]
        if p in ("ANY", "I ANY", ""): chi = "tutti"
        elif p in tok or (key == "dr_sattler" and "MALCOLM" in r["testo"].upper() and False): chi = "gregario"
        else: chi = "eroe"
        cid = "unmatchedt_en_%s_%02d" % (key, k)
        tipo = TIPI[r["tipo"]]
        c = {"nome": r["nome"], "tipo": tipo, "val": 0 if tipo == "stratagemma" else (r["val"] or 0), "slancio": r["slancio"] or 0,
             "chi": chi, "testo": r["testo"], "fx": [], "da_completare": False, "scheda_verificata": True, "solo_valori": True, "lingua": "en", "esp": d.get("id", "unmatchedtts"), "id": cid}
        if r["testo"]:
            fx = traduci(r["testo"])
            if fx is not None and fx != [] and "gioco" not in [x["quando"] for x in fx]:
                c["fx"] = fx; c["solo_valori"] = False; c["effetti_compilati"] = True
            elif fx == []: c["solo_valori"] = False
        else: c["solo_valori"] = False
        d["carte"][cid] = c; mazzo.append({"c": cid, "n": r["n"]})
    tot = sum(m["n"] for m in mazzo)
    gre = [{"nome": g[0], "pv": g[1], "n": g[2], **({"distanza": True} if g[3] else {})} for g in greg]
    f.update({"nome": nome, "mov": mov, "eroe": {"nome": nome, "pv": pv, **({"distanza": True} if dist else {})}, "gregari": gre,
              "abilita": [{"nome": a, "quando": "passiva", "fai": [], "testo": t} for a, t in abil], "mazzo": mazzo,
              "stile": "Mazzo ricostruito dall'elenco di riferimento (testi delle carte in inglese, senza immagine). Le abilità speciali sono scritte sulla scheda ma non sono ancora automatiche.",
              "da_completare": tot < COMPLETI.get(key, 30), "pv_verificato": True, "scheda_verificata": True, "carte_riferimento": True})
    f.pop("effetti_completi", None)
    for c in vecchie:
        if c in d["carte"] and not any(c in [m["c"] for m in x["mazzo"]] for x in d["combattenti"].values()):
            im = d["carte"][c].get("immagine")
            if im and os.path.exists(os.path.join(cart, im)): os.remove(os.path.join(cart, im))
            del d["carte"][c]
    rap.append("%-16s %2d carte uniche %2d copie, fx automatici su %2d%s" % (key, len(mazzo), tot, sum(1 for m in mazzo if d["carte"][m["c"]]["fx"]), "" if tot >= COMPLETI.get(key, 30) else "  <-- INCOMPLETO"))
json.dump(d, open(esp, "w"), ensure_ascii=False, indent=1)
print("\n".join(rap))
