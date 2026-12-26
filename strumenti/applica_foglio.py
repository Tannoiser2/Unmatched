#!/usr/bin/env python3
"""Corregge un mazzo importato con i dati di un foglio (documenti/umdb/sheet_*.json) abbinando i titoli letti con OCR.
uso: applica_foglio.py espansione.json combattente_id foglio.json ocr_all.json id_da id_a"""
import json, sys, re, difflib
exp, fid, fogl, ocr, a, b = sys.argv[1:7]
d = json.load(open(exp)); o = json.load(open(ocr)); s = json.load(open(fogl))["values"]
TIPO = {"Attack": "attacco", "Defense": "difesa", "Versatile": "versatile", "Scheme": "stratagemma"}
righe = [r for r in s[4:] if len(r) >= 7 and r[1] and "unique" not in r[1]]
norm = lambda t: re.sub(r"[^A-Z ]", "", t.upper().replace("\u2019", "'"))
cand = [str(i) for i in range(int(a), int(b) + 1) if str(i) in o]
sys.path.insert(0, "strumenti")
from effetti_importati import EFFETTI, PARZIALI
mazzo = []; usati = set()
for r in righe:
    nome = r[1]; n = norm(nome.replace("Jeet Kune Do: ", "")); best = (0, None)
    for c in cand:
        if c in usati: continue
        t = norm(o[c]); sc = max([difflib.SequenceMatcher(None, n, t[i:i + len(n) + 2]).ratio() for i in range(0, max(1, len(t) - len(n)))] or [0])
        if sc > best[0]: best = (sc, c)
    if best[0] < 0.8:
        print("NON ABBINATA:", nome, best); continue
    usati.add(best[1]); key = "unmatchedt_%s_00" % best[1]; c = d["carte"][key]
    c["nome"] = nome.strip('"'); c["tipo"] = TIPO[r[3]]
    c["val"] = 0 if r[3] == "Scheme" else int(r[4]); c["slancio"] = int(r[5]) if r[5].isdigit() else 0
    c["testo"] = r[6].replace("\n", " "); c["da_completare"] = False; c["solo_valori"] = True
    c["foglio_verificato"] = True
    mazzo.append({"c": key, "n": int(r[0])})
    print("%-40s -> %s %s %s/%s x%s" % (nome, best[1], c["tipo"], c["val"], c["slancio"], r[0]))
d["combattenti"][fid]["mazzo"] = mazzo
print("copie totali", sum(m["n"] for m in mazzo))
json.dump(d, open(exp, "w"), ensure_ascii=False, indent=1)
