#!/usr/bin/env python3
"""Genera documenti/COPERTURA.md: per ogni combattente, quanto delle sue carte e abilità il motore esegue da solo."""
import json
righe = []
tot = {"ab_auto": 0, "ab_par": 0, "ab_testo": 0, "c_auto": 0, "c_testo": 0}
for esp in ("base", "unmatchedtts"):
    d = json.load(open("contenuti/%s/espansione.json" % esp, encoding="utf-8"))
    for k, c in d["combattenti"].items():
        carte = d["carte"]
        con_testo = auto = 0
        for v in c["mazzo"]:
            cd = carte.get(v["c"], {})
            if not (cd.get("testo") or "").strip(): continue
            con_testo += v["n"]
            if cd.get("fx"): auto += v["n"]
        ab = []
        for a in c.get("abilita", []):
            st = {"si": "completa"}.get(a.get("auto"), a.get("auto")) or ("completa" if a.get("fai") and a.get("quando") != "passiva" else "testo")
            ab.append((a["nome"], st))
            tot["ab_auto" if st == "completa" else "ab_par" if st == "parziale" else "ab_testo"] += 1
        tot["c_auto"] += auto; tot["c_testo"] += con_testo
        righe.append((c["nome"], esp, auto, con_testo, ab))
righe.sort(key=lambda r: r[0].lower())
o = ["# Copertura delle regole per combattente", "",
     "Generato da `strumenti/copertura.py`. «Carte»: carte del mazzo con un testo, di cui il motore applica gli effetti da solo (le altre contano solo i valori). «Abilità»: automatica, parziale (una parte resta solo testo) o solo testo.", "",
     "Totali: abilità automatiche %d, parziali %d, solo testo %d. Carte con testo applicato in automatico: %d su %d (copie nei mazzi)." % (tot["ab_auto"], tot["ab_par"], tot["ab_testo"], tot["c_auto"], tot["c_testo"]), "",
     "| Combattente | Set | Carte | Abilità |", "|---|---|---|---|"]
for nome, esp, auto, ct, ab in righe:
    a = "; ".join("%s: %s" % x for x in ab) or "nessuna registrata"
    o.append("| %s | %s | %d su %d | %s |" % (nome, "base" if esp == "base" else "TTS", auto, ct, a))
open("documenti/COPERTURA.md", "w", encoding="utf-8").write("\n".join(o) + "\n")
print(o[4])
