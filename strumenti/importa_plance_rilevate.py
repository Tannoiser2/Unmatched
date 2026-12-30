#!/usr/bin/env python3
"""Importa come BOZZE le plance rilevate da rileva_mappa2.py (dNN.json) nell'espansione.
uso: importa_plance_rilevate.py <cartella_dNN_e_ds> <espansione.json> <cartella_contenuto>
Le bozze hanno "da_completare": true e il caricatore le tiene nascoste finché non sono corrette a mano."""
import json, sys, os, glob
from PIL import Image
src, dest, cart = sys.argv[1:4]
SALTA = {"00", "01", "42", "48", "02", "04"}   # 02 e 04 = Sarpedon e Yukon, già corrette a mano
e = json.load(open(dest)); os.makedirs(cart + "/mappe", exist_ok=True)
for f in sorted(glob.glob(src + "/d??.json")):
    b = os.path.basename(f)[1:3]
    if b in SALTA: continue
    d = json.load(open(f)); W, H = d["dim"]
    zone = {"z%d" % (i + 1): {"nome": "Zona %d" % (i + 1), "colore": c} for i, c in enumerate(d["colori"])}
    nodi = {}
    for i, n in enumerate(d["nodi"]):
        nodi["n%d" % (i + 1)] = {"x": round(n["x"] / W * 1000, 1), "y": round(n["y"] / H * 620, 1),
            "zone": ["z%d" % (z + 1) for z in n["zone"]], "vicini": ["n%d" % (v + 1) for v in sorted(n["vicini"])]}
    ordx = sorted(nodi, key=lambda k: nodi[k]["x"])
    mid = "plancia_%s" % b
    Image.open(src + "/ds/b%s.jpg" % b).convert("RGB").resize((1400, int(1400 * H / W))).save(cart + "/mappe/%s.dat" % mid, "WEBP", quality=80)
    e["mappe"][mid] = {"id": mid, "nome": "Plancia %s (da verificare)" % b, "descrizione": "Bozza rilevata dall'immagine: caselle e collegamenti da controllare con l'editor.",
        "tema": "", "zone": zone, "nodi": nodi, "partenze": [ordx[0], ordx[-1]], "immagine": "mappe/%s.dat" % mid, "da_completare": True}
json.dump(e, open(dest, "w"), ensure_ascii=False, indent=1)
print(len(e["mappe"]), "mappe")
