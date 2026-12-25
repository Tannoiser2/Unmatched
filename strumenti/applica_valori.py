#!/usr/bin/env python3
"""Applica a un'espansione importata i valori letti dalle carte (ocr_valori.py). Gli effetti restano da compilare.
uso: applica_valori.py espansione.json valori.json"""
import json, sys, collections
p, pv = sys.argv[1], sys.argv[2]
d = json.load(open(p)); v = json.load(open(pv))
buone = 0
for cid, c in d["carte"].items():
    r = v.get(cid)
    if not r or c.get("da_completare") is False and c.get("fx"):
        continue
    t, val, b = r.get("tipo"), r.get("val"), r.get("boost")
    if t not in ("attacco", "difesa", "versatile", "stratagemma") or b is None or not (0 <= b <= 5):
        continue
    if t != "stratagemma" and (val is None or not (0 <= val <= 9)):
        continue
    c["tipo"] = t; c["val"] = 0 if t == "stratagemma" else val; c["slancio"] = b
    c["solo_valori"] = True; c["da_completare"] = False
    buone += 1
att = 0
for k, f in d["combattenti"].items():
    if f.get("da_completare") is False:
        continue
    tot = sum(m["n"] for m in f["mazzo"])
    ok = sum(m["n"] for m in f["mazzo"] if d["carte"].get(m["c"], {}).get("solo_valori"))
    if 26 <= tot <= 32 and ok >= 0.9 * tot and f["eroe"].get("pv", 0) > 0:
        f["da_completare"] = False; f["solo_valori"] = True
        f["stile"] = "Valori di tipo, forza e slancio letti dalle carte. Gli effetti scritti sulle carte non sono ancora attivi, e punti vita e movimento sono provvisori (da verificare sul cartoncino dell eroe)."
        att += 1
json.dump(d, open(p, "w"), ensure_ascii=False, indent=1)
print("carte con valori:", buone, "- combattenti attivati:", att)
