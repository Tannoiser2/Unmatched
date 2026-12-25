#!/usr/bin/env python3
"""Punti vita e movimento degli eroi, letti a occhio dai cartoncini degli eroi (nome -> (pv, mov))."""
import json, sys
EROI = {"hamlet": (15, 2), "nikola tesla": (14, 2), "titania": (12, 2), "annie christmas": (14, 2), "yennefer & triss": (14, 2),
 "ancient leshen": (13, 1), "geralt of rivia": (16, 2), "ciri": (15, 2), "winter soldier": (15, 2), "she-hulk": (20, 2),
 "dr. strange": (14, 2), "golden bat": (18, 3), "tomoe gozen": (14, 2), "oda nobunaga": (13, 2), "pandora": (14, 2), "loki": (16, 2),
 "muhammad ali": (16, 3), "squirrel girl": (13, 2), "beowulf": (17, 2), "leonardo": (16, 2), "krang": (16, 1), "mothman": (16, 2),
 "martian invader": (16, 2), "spider-man": (15, 3), "medusa": (16, 3), "achilles": (18, 2), "dr. jekyll & mr. hyde": (16, 2), "little red": (14, 2)}
p = sys.argv[1]; d = json.load(open(p)); n = 0
for k, f in d["combattenti"].items():
    v = EROI.get(f["nome"].lower())
    if not v: continue
    f["eroe"]["pv"], f["mov"] = v
    if f["nome"].lower() == "hamlet": f["eroe"]["nome"] = "Hamlet"
    f["pv_verificato"] = True
    if f.get("solo_valori"):
        f["stile"] = "Valori di tipo, forza e slancio letti dalle carte; punti vita e movimento dal cartoncino dell'eroe. Gli effetti scritti sulle carte non sono ancora attivi."
    n += 1
json.dump(d, open(p, "w"), ensure_ascii=False, indent=1); print("eroi aggiornati:", n)
