#!/usr/bin/env python3
"""Abbina le schede (leggi_schede.py) alle carte del gioco con i titoli letti dall'OCR e le corregge.
uso: applica_schede.py espansione.json schede.json ocr_all.json  [mazzo=combattente ...]"""
import json, sys, re, difflib
exp, sch, ocr = sys.argv[1:4]
MAP = dict(a.split("=") for a in sys.argv[4:])
d = json.load(open(exp)); S = json.load(open(sch)); O = json.load(open(ocr))
TIPO = {"ATTACK": "attacco", "DEFENSE": "difesa", "VERSATILE": "versatile", "SCHEME": "stratagemma"}
norm = lambda t: re.sub(r"[^A-Z ]", "", t.upper().replace("\u2019", "'"))
NT = {i: norm(t) for i, t in O.items() if ("unmatchedt_%s_00" % i) in d["carte"]}
from rapidfuzz import fuzz
def sim(n, t):
    return fuzz.partial_ratio(n, t) / 100.0
for pdf, fid in MAP.items():
    f = d["combattenti"][fid]; core = {m["c"].split("_")[1] for m in f["mazzo"]}
    usati = set(); mazzo = []; manc = []
    for r in S[pdf]:
        n = norm(r["nome"].replace("Jeet Kune Do: ", "")); tx = norm(r["testo"])[:80]; pers = norm(r["pers"]).split(" ")[0] if r["pers"] != "ANY" else ""
        punti = []
        for i, t in NT.items():
            if i in usati: continue
            c0 = d["carte"]["unmatchedt_%s_00" % i]
            sc = max(sim(n, t), sim(tx, t) if len(tx) > 12 else 0)
            if pers and pers in t: sc += 0.05
            if c0.get("val") == r["val"] and c0.get("slancio") == r["slancio"]: sc += 0.04
            if i in core: sc += 0.03
            punti.append((sc, i))
        punti.sort(reverse=True)
        if not punti or punti[0][0] < 0.86:
            manc.append(r["nome"]); continue
        i = punti[0][1]; usati.add(i); key = "unmatchedt_%s_00" % i
        mazzo.append({"c": key, "n": r["n"], "_r": r})
    tot = sum(m["n"] for m in mazzo)
    print("%-16s abbinate %2d/%2d  copie %2d  mancanti: %s" % (pdf, len(mazzo), len(S[pdf]), tot, manc))
    if tot >= 24 and not manc:
        for m in mazzo:
            r = m.pop("_r"); c = d["carte"][m["c"]]
            c.update({"nome": r["nome"].strip('"'), "tipo": TIPO[r["tipo"]], "val": r["val"] or 0, "slancio": r["slancio"],
                      "testo": r["testo"], "da_completare": False, "solo_valori": True, "scheda_verificata": True})
            if not c.get("effetti_compilati"): c["fx"] = []
        f["mazzo"] = mazzo; f["scheda_verificata"] = True
json.dump(d, open(exp, "w"), ensure_ascii=False, indent=1)
