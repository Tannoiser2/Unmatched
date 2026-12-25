#!/usr/bin/env python3
"""Converte il rilevamento di una plancia (rileva_mappa.py) in una mappa del gioco.
uso: mappa_da_rilevamento.py rilevato.json immagine id "Nome" dest_espansione.json dest_cartella [extra.json]
extra.json: {"aggiungi":[{"x_vis":..,"y_vis":..,"copia_zone":N,"vicini":[N,..]}], "partenze":[N,N]}  (N = numero spazio in anteprima, x_vis/y_vis in pixel anteprima 1400 px)"""
import json, sys, os
from PIL import Image
ril, img, mid, nome, dest, cart = sys.argv[1:7]
extra = json.load(open(sys.argv[7])) if len(sys.argv) > 7 else {}
d = json.load(open(ril)); W0, H0 = d["dim"]; k = 1400 / W0
nodi = d["nodi"]
R = sum(n["r"] for n in nodi) / len(nodi)
for a in extra.get("aggiungi", []):
    base = nodi[a["copia_zone"] - 1]
    nodi.append({"id": "n%d" % (len(nodi) + 1), "x": a["x_vis"] / k, "y": a["y_vis"] / k, "r": R, "zone": base["zone"],
                 "vicini": ["n%d" % v for v in a["vicini"]]})
    for v in a["vicini"]:
        nodi[v - 1]["vicini"].append(nodi[-1]["id"])
zone = {}
for i, c in enumerate(d["colori_zone"]):
    zone["z%d" % (i + 1)] = {"nome": "Zona %d" % (i + 1), "colore": c}
usate = sorted({z for n in nodi for z in n["zone"]})
zone = {"z%d" % (z + 1): zone["z%d" % (z + 1)] for z in usate}
out = {}
for n in nodi:
    out[n["id"]] = {"x": round(n["x"] / W0 * 1000, 1), "y": round(n["y"] / H0 * 620, 1),
                    "zone": ["z%d" % (z + 1) for z in n["zone"]], "vicini": sorted(set(n["vicini"]), key=lambda s: int(s[1:]))}
part = ["n%d" % p for p in extra.get("partenze", [])]
if not part:
    ordx = sorted(out, key=lambda i: out[i]["x"]); part = [ordx[0], ordx[-1]]
os.makedirs(cart + "/mappe", exist_ok=True)
Image.open(img).convert("RGB").resize((1400, int(1400 * H0 / W0))).save(cart + "/mappe/%s.dat" % mid, "WEBP", quality=80)
e = json.load(open(dest))
e.setdefault("mappe", {})[mid] = {"id": mid, "nome": nome, "descrizione": "Plancia importata dal modulo: spazi, zone e collegamenti riconosciuti dall'immagine.",
    "tema": "", "zone": zone, "nodi": out, "partenze": part, "immagine": "mappe/%s.dat" % mid}
json.dump(e, open(dest, "w"), ensure_ascii=False, indent=1)
print(mid, len(out), "spazi", sum(len(v["vicini"]) for v in out.values()) // 2, "collegamenti")
