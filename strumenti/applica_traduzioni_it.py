#!/usr/bin/env python3
"""Mette in italiano nome e testo delle carte ricostruite (lingua "en") usando documenti/umdb/traduzioni_it.json
([nome_en, testo_en, nome_it, testo_it]). Il testo inglese resta in "testo_en" (gli effetti automatici nascono da quello).
uso: applica_traduzioni_it.py espansione.json"""
import json, sys, os
esp = sys.argv[1]
QUI = os.path.dirname(os.path.abspath(__file__))
tr = {(n, t): (ni, ti) for n, t, ni, ti in json.load(open(os.path.join(QUI, "..", "documenti", "umdb", "traduzioni_it.json")))}
d = json.load(open(esp)); n = 0; manca = []
for k, c in d["carte"].items():
    if c.get("lingua") != "en": continue
    key = (c["nome"], c["testo"])
    if key not in tr: manca.append(k); continue
    c["testo_en"] = c["testo"]; c["nome_en"] = c["nome"]
    c["nome"], c["testo"] = tr[key]; c["lingua"] = "it"; n += 1
for f in d["combattenti"].values():
    if f.get("carte_riferimento"):
        f["stile"] = "Mazzo ricostruito dall'elenco di riferimento, con testi tradotti in italiano e senza immagine. Le abilità speciali sono scritte sulla scheda ma non sono ancora automatiche."
json.dump(d, open(esp, "w"), ensure_ascii=False, indent=1)
print(n, "carte tradotte; senza traduzione:", len(manca), manca[:5])
