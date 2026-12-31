#!/usr/bin/env python3
"""Santa's Workshop: nodi rilevati da rileva_mappa2.py (d35.json), collegamenti corretti a mano
sull'immagine, nastro trasportatore e sensi unici. Idempotente.
uso: mappa_santa.py d35.json b035.jpg"""
import json, sys
from PIL import Image
dj, img = sys.argv[1:3]
d = json.load(open(dj)); W, H = d['dim']
P = 'contenuti/unmatchedtts/espansione.json'
e = json.load(open(P))
vic = {i: set(n['vicini']) for i, n in enumerate(d['nodi'])}
def lega(a, b):
    vic[a].add(b); vic[b].add(a)
def stacca(a, b):
    vic[a].discard(b); vic[b].discard(a)
for a, b in [(24, 30), (15, 4), (4, 33), (14, 10), (31, 6), (1, 20), (9, 20), (16, 23)]:
    lega(a, b)
zone = {"z%d" % (i + 1): {"nome": n, "colore": c} for i, (n, c) in enumerate(zip(
    ["Verde scuro", "Crema", "Verde", "Cesto dei regali", "Rosso", "Azzurro"], d['colori']))}
nodi = {}
for i, n in enumerate(d['nodi']):
    nodi["n%d" % (i + 1)] = {"x": round(n['x'] / W * 1000, 1), "y": round(n['y'] / H * 620, 1),
        "zone": ["z%d" % (z + 1) for z in n['zone']], "vicini": ["n%d" % (v + 1) for v in sorted(vic[i])]}
k = lambda i: "n%d" % (i + 1)
Image.open(img).convert("RGB").resize((1400, int(1400 * H / W))).save("contenuti/unmatchedtts/mappe/santa_workshop.dat", "WEBP", quality=80)
e['mappe']['santa_workshop'] = {
    "id": "santa_workshop", "nome": "Santa's Workshop",
    "descrizione": "Il laboratorio di Babbo Natale: un nastro trasportatore porta chi ci sta sopra fino al cesto dei regali, e i sentieri arancioni si percorrono a senso unico.",
    "tema": "", "zone": zone, "nodi": nodi,
    "partenze": [k(13), k(14), k(29), k(28)],
    "immagine": "mappe/santa_workshop.dat",
    "nastro": [k(22), k(23), k(20), k(19), k(21), k(17)],
    "nastro_zona": "z4",
    "sensi_unici": [[k(15), k(14)], [k(25), k(14)], [k(5), k(10)], [k(27), k(26)], [k(31), k(11)], [k(6), k(13)]],
}
json.dump(e, open(P, 'w'), ensure_ascii=False, indent=1)
print(len(nodi), 'nodi')
