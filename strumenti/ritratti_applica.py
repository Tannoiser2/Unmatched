#!/usr/bin/env python3
"""Ritratti dei combattenti: render 3D (ritratti_3d.gd) dove c'è il modello, altrimenti ritaglio dell'illustrazione di una carta.
uso: python3 strumenti/ritratti_applica.py /tmp/rit"""
import json, os, sys
from PIL import Image
B = "contenuti/unmatchedtts"
rit = sys.argv[1]
d = json.load(open(B + "/espansione.json", encoding="utf-8"))
os.makedirs(B + "/ritratti", exist_ok=True)
n3 = nc = 0
for k, c in d["combattenti"].items():
    dest = "%s/ritratti/%s.dat" % (B, k)
    src = "%s/%s.png" % (rit, k)
    if os.path.exists(src):
        im = Image.open(src).convert("RGB"); n3 += 1
    else:
        im = None
        for v in c["mazzo"]:
            cd = d["carte"].get(v["c"], {})
            if cd.get("tranello") or cd.get("tipo") == "stratagemma": continue
            p = "%s/%s" % (B, cd.get("immagine", ""))
            if cd.get("immagine") and os.path.isfile(p):
                g = Image.open(p).convert("RGB"); w, h = g.size
                x0 = int(w * 0.22); l = int(w * 0.69); y0 = int(h * 0.04)
                im = g.crop((x0, y0, x0 + l, y0 + l)); nc += 1
                break
        if im is None: print("senza ritratto", k); continue
    im = im.resize((256, 256), Image.LANCZOS)
    im.save(dest, "WEBP", quality=88)
    c["ritratto"] = "ritratti/%s.dat" % k
json.dump(d, open(B + "/espansione.json", "w", encoding="utf-8"), indent=1, ensure_ascii=False)
print("render 3D", n3, "ritagli carta", nc)
