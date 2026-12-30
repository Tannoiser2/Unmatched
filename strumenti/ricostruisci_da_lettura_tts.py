#!/usr/bin/env python3
"""Ricostruisce i mazzi dei combattenti il cui mazzo TTS era un segnaposto, usando la lettura delle immagini delle carte
(documenti/umdb/lettura_tts.json: proprietario nel piè di pagina, tipo, valore, slancio, copie, titolo e testo) e le schede eroe.
uso: ricostruisci_da_lettura_tts.py <espansione.json> <cartella_contenuto>"""
import json, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from compila_da_testo import traduci
esp, cart = sys.argv[1:3]
QUI = os.path.dirname(os.path.abspath(__file__))
L = json.load(open(os.path.join(QUI, "..", "documenti", "umdb", "lettura_tts.json")))
d = json.load(open(esp))
TIPI = {"A": "attacco", "D": "difesa", "V": "versatile", "S": "stratagemma"}
# proprietario: (chiave repo, nome eroe, pv, mov, distanza, [(gregario, pv, n, distanza)], intestazioni gregario, [(abilità, testo)], carte da escludere)
F = {
 "EREDIN": ("eredin", "Eredin", 14, 2, False, [("I Cavalieri Rossi", 1, 4, False)], {"RED RIDER"},
   [("Re della Caccia Selvaggia", "Finché tutti i tuoi Cavalieri Rossi sono sconfitti, Eredin è INFURIATO. Se Eredin è INFURIATO, +1 al valore delle tue carte combattimento e il suo movimento è 3.")], []),
 "CIRI": ("ciri", "Ciri", 15, 2, False, [("Ihuarraquax", 7, 1, False)], {"IHUARRAQUAX"},
   [("Potere incontenibile", "Segnalino [7]: gli effetti sulle carte di Ciri non possono essere annullati. (Gli effetti con un numero tra parentesi si attivano quando hai in mano o negli scarti almeno quel numero di carte Chaos.)")], []),
 "GERALT OF RIVIA": ("geralt_of_rivia", "Geralt di Rivia", 16, 2, False, [("Dandelion", 5, 1, True)], {"DANDELION"},
   [("Sempre preparato", "A inizio partita scegli l'equipaggiamento: una POZIONE, un'ARMATURA e una SPADA, e mescola 2 copie di ciascuna nel mazzo. In questa versione il mazzo comprende Blizzard, Armatura del Lupo Dimenticato e Spada d'Acciaio.")],
   ["Gear: Tawny Owl", "Gear: Wolf Medallion", "Gear: Sword of Silver"]),
 "MARTIAN INVADER": ("martian_invader", "Invasore Marziano", 16, 2, True, [("Alieni", 1, 8, False)], {"ALIEN"},
   [("Terrore dall'alto", "Quando l'Invasore Marziano infligge almeno 2 danni a un combattente, lancia un'ondata d'invasione. Gli Alieni sono combattenti piccoli. Non cominci con Alieni sul tabellone."),
    ("Ondate d'invasione", "Cominci con tutti e 4 i segnalini invasione inattivi (coperti). Quando lanci un'ondata, evoca 2 Alieni in uno spazio della zona dell'Invasore, poi scegli un segnalino coperto e attivalo (giralo). Finché un segnalino è attivo, risolvi gli effetti sulle tue carte con l'icona corrispondente; se è inattivo, ignorali. I segnalini attivati restano attivi per tutta la partita. Icone: [GIALLO] convocazione, [VERDE] atomo, [BLU] quadrato, [ARANCIO] clessidra.")], []),
 "MOTHMAN": ("mothman", "Mothman", 16, 2, False, [("La Rana di Loveland", 6, 1, False)], {"LOVELAND FROG"},
   [("L'araldo della sciagura", "Cominci con 2 segnalini sciagura su ogni abilità speciale della carta CATASTROFI. Quando piazzi un segnalino sciagura sul tabellone puoi pescare 1 carta. Mothman ottiene abilità aggiuntive man mano che i segnalini sono piazzati: 1-2 a inizio turno puoi muovere Mothman di 1 spazio; 3-4 può attaccare fino a 2 spazi di distanza; 5-6 +2 al valore delle sue carte attacco; 7-8 quando attacca puoi piazzare un segnalino sciagura in uno spazio della sua zona.")], []),
 "MUHAMMAD ALI": ("muhammad_ali", "Muhammad Ali", 16, 3, False, [], set(),
   [("Un bellissimo montante", "Comincia la partita con la postura Vola come una farfalla. Dopo che attacchi, se hai vinto il combattimento, cambia postura. VOLA COME UNA FARFALLA: puoi attaccare da 2 spazi di distanza. PUNGI COME UN'APE: +2 ai tuoi attacchi.")], []),
 "WYATT EARP": ("wyatt_earp", "Wyatt Earp", 15, 2, True, [("Doc Holliday", 8, 1, True)], {"DOC HOLLIDAY"},
   [("Resa dei conti", "Dopo che attacchi e vinci il combattimento, scegli un effetto (non lo stesso due volte nello stesso turno): pesca 1 carta; guadagna 1 azione gratuita per attaccare; muovi il tuo combattente di 1 spazio.")], []),
 "ODA NOBUNAGA": ("oda_nobunaga", "Oda Nobunaga", 13, 2, False, [("Guardia d'Onore", 6, 2, False)], {"HONOR GUARD"},
   [("Maestro stratega", "Gli altri combattenti amici nella zona di Oda Nobunaga aggiungono +1 al valore delle loro carte combattimento giocate. (Oda Nobunaga non ne beneficia.)")], []),
}
rap = []
for own, (key, nome, pv, mov, dist, greg, tok, abil, escl) in F.items():
    fk = "unmatchedt_" + key; f = d["combattenti"][fk]
    vecchie = [m["c"] for m in f["mazzo"]]
    mazzo = []; k = 0
    for (idx, o, t, val, sl, n, ban, tit, testo) in L["carte"]:
        if o != own or tit in escl: continue
        chi = "tutti" if ban == "ANY" else ("gregario" if ban in tok else "eroe")
        tipo = TIPI[t]; cid = "unmatchedt_en_%s_%02d" % (key, k); k += 1
        c = {"nome": tit, "tipo": tipo, "val": 0 if tipo == "stratagemma" else val, "slancio": sl, "chi": chi, "testo": testo, "fx": [],
             "da_completare": False, "scheda_verificata": True, "solo_valori": True, "lingua": "en", "esp": d.get("id", "unmatchedtts"), "id": cid}
        if testo:
            fx = traduci(testo)
            if fx is not None and fx != [] and "gioco" not in [x["quando"] for x in fx]:
                c["fx"] = fx; c["solo_valori"] = False; c["effetti_compilati"] = True
            elif fx == []: c["solo_valori"] = False
        else: c["solo_valori"] = False
        d["carte"][cid] = c; mazzo.append({"c": cid, "n": n})
    tot = sum(m["n"] for m in mazzo)
    gre = [{"nome": g[0], "pv": g[1], "n": g[2], **({"distanza": True} if g[3] else {})} for g in greg]
    f.update({"nome": nome, "mov": mov, "eroe": {"nome": nome, "pv": pv, **({"distanza": True} if dist else {})}, "gregari": gre,
              "abilita": [{"nome": a, "quando": "passiva", "fai": [], "testo": t} for a, t in abil], "mazzo": mazzo,
              "da_completare": tot < 27, "pv_verificato": True, "scheda_verificata": True, "carte_riferimento": True})
    f.pop("effetti_completi", None)
    for c in vecchie:
        if c in d["carte"] and not any(c in [m["c"] for m in x["mazzo"]] for x in d["combattenti"].values()):
            im = d["carte"][c].get("immagine")
            if im and os.path.exists(os.path.join(cart, im)): os.remove(os.path.join(cart, im))
            del d["carte"][c]
    rap.append("%-16s %2d uniche %2d copie, fx automatici su %2d" % (key, len(mazzo), tot, sum(1 for m in mazzo if d["carte"][m["c"]]["fx"])))
json.dump(d, open(esp, "w"), ensure_ascii=False, indent=1)
print("\n".join(rap))
