#!/usr/bin/env python3
"""Applica l'assegnazione di facce_assegna.py (/tmp/assegna.json): copia le immagini in carte/ e le collega alle carte senza immagine.
Salta i mazzi con facce duplicate (dati locali non allineati al mazzo del modulo)."""
import json, hashlib, shutil
B = "contenuti/unmatchedtts"
a = json.load(open("/tmp/assegna.json"))
d = json.load(open(B + "/espansione.json", encoding="utf-8"))
def h(f): return hashlib.md5(open("/tmp/fw/facce_webp/" + f.rsplit(".", 1)[0] + ".dat", "rb").read()).hexdigest()
fatti = saltati = 0
for cid, (sc, k, ass) in a.items():
    hs = [h(f) for _, f, _ in ass]
    if len(hs) != len(set(hs)) or sc[0] > 0:
        print("saltato", cid); saltati += 1; continue
    for c, f, co in ass:
        if d["carte"][c].get("immagine"): continue
        shutil.copy("/tmp/fw/facce_webp/" + f.rsplit(".", 1)[0] + ".dat", "%s/carte/%s.dat" % (B, c))
        d["carte"][c]["immagine"] = "carte/%s.dat" % c
        fatti += 1
json.dump(d, open(B + "/espansione.json", "w", encoding="utf-8"), indent=1, ensure_ascii=False)
print("carte collegate", fatti, "mazzi saltati", saltati)
