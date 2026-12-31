#!/usr/bin/env python3
"""Heorot (Little Red vs Beowulf): nodi rilevati (rileva_mappa2.py -> dh.json), collegamenti letti a mano
sull'immagine, zone corrette a mano e le 4 porte. Idempotente.
uso: mappa_heorot.py dh.json heorot.jpg"""
import json, sys
from PIL import Image
dj, img = sys.argv[1:3]
d = json.load(open(dj)); W, H = d['dim']
P = 'contenuti/unmatchedtts/espansione.json'
e = json.load(open(P))
N = len(d['nodi'])
vic = {i: set() for i in range(N)}
ARCHI = """18-24 24-27 27-19 19-29 29-16 16-3 18-17 17-1 1-4 4-12 17-7 4-13 1-7 1-13
12-26 26-25 25-20 20-28 28-5 5-15 7-6 13-6 7-11 13-10 6-11 6-10 11-19 10-20 11-23 10-23 11-22 10-21
19-22 20-21 22-8 21-8 23-8 22-2 8-2 8-14 21-14 16-2 16-9 3-9 2-9 9-0 2-14 14-0 14-5 0-5 0-15 5-15""".split()
for a in ARCHI:
    x, y = map(int, a.split('-')); vic[x].add(y); vic[y].add(x)
zone_n = [set(n['zone']) for n in d['nodi']]
GRIGIO, ROSSO = 3, 5
for i in (1, 7, 13, 4, 12): zone_n[i].add(GRIGIO)
for i in (19, 11, 23, 10, 20): zone_n[i].add(ROSSO)
colori = d['colori'] + ['#b8302c']
nomi = ["Blu scuro", "Giallo", "Arancio", "Grigio", "Azzurro", "Rosso"]
zone = {"z%d" % (i + 1): {"nome": nomi[i], "colore": c} for i, c in enumerate(colori)}
k = lambda i: "n%d" % (i + 1)
nodi = {}
for i, n in enumerate(d['nodi']):
    nodi[k(i)] = {"x": round(n['x'] / W * 1000, 1), "y": round(n['y'] / H * 620, 1),
        "zone": ["z%d" % (z + 1) for z in sorted(zone_n[i])], "vicini": [k(v) for v in sorted(vic[i])]}
im = Image.open(img).convert("RGB"); im = im.resize((1400, int(1400 * H / W)))
im.save("contenuti/unmatchedtts/mappe/heorot.dat", "WEBP", quality=80)
e['mappe']['heorot'] = {
    "id": "heorot", "nome": "Heorot",
    "descrizione": "La sala di Heorot: quattro porte si possono chiudere (gratis) o riaprire (1 spazio di movimento) durante la manovra; una porta chiusa blocca movimento e attacchi e spezza le zone. Al massimo 3 porte chiuse.",
    "tema": "", "zone": zone, "nodi": nodi,
    "partenze": [k(8), k(1)],
    "immagine": "mappe/heorot.dat",
    "porte": [
        {"nome": "Ovest alta", "a": k(1), "b": k(7)},
        {"nome": "Ovest bassa", "a": k(1), "b": k(13)},
        {"nome": "Est alta", "a": k(11), "b": k(22)},
        {"nome": "Est bassa", "a": k(10), "b": k(21)},
    ],
}
json.dump(e, open(P, 'w'), ensure_ascii=False, indent=1)
print(len(nodi), 'nodi')
