#!/usr/bin/env python3
"""Assegna le immagini delle carte (estratte dai moduli TTS in /tmp/fw) alle carte locali senza immagine.
Chiave: tipo (colore del nastro), valore e slancio letti con OCR; abbinamento ottimo per combattente."""
import json, os, re, sys, shutil
from multiprocessing import Pool
from scipy.optimize import linear_sum_assignment
import numpy as np
sys.path.insert(0, "strumenti")
from facce_chiave import chiave
FW = "/tmp/fw"; B = "contenuti/unmatchedtts"
def norm(s): return re.sub(r"[^a-z0-9]", "", s.lower())
def kk(p): return chiave(FW + "/facce_webp/" + p.rsplit(".", 1)[0] + ".dat")
if __name__ == "__main__":
    man = json.load(open(FW + "/manifest.json"))
    d = json.load(open(B + "/espansione.json", encoding="utf-8"))
    cart = {}
    for k in man:
        mod, n = k.split("|", 1)
        if n: cart.setdefault(norm(n), []).append(k)
    lavoro = {}
    for cid, c in d["combattenti"].items():
        if all(d["carte"][v["c"]].get("immagine") for v in c["mazzo"]): continue
        slug = norm(cid.replace("unmatchedt_", ""))
        ks = cart.get(slug)
        if not ks: print("nessun mazzo nei moduli:", cid); continue
        lavoro[cid] = ks
    facce = set()
    for ks in lavoro.values():
        for k in ks:
            for deck in man[k]:
                for e in deck:
                    if e["file"]: facce.add(e["file"])
    facce = sorted(facce)
    print("facce da leggere", len(facce), flush=True)
    with Pool(8) as pl: ris = dict(zip(facce, pl.map(kk, facce, chunksize=8)))
    json.dump(ris, open("/tmp/chiavi.json", "w"))
    out = {}
    for cid, ks in lavoro.items():
        c = d["combattenti"][cid]
        loc = [(d["carte"][v["c"]], v["n"], v["c"]) for v in c["mazzo"]]
        migliore = None
        for k in ks:
            for deck in man[k]:
                fs = [e for e in deck if e["file"] and ris[e["file"]][0] != "?"]
                if len(fs) < len(loc) // 2: continue
                M = np.zeros((len(loc), len(fs)))
                for i, (cd, n, _) in enumerate(loc):
                    t = {"attacco": "att", "difesa": "dif", "versatile": "ver", "stratagemma": "str"}.get(cd["tipo"], "?")
                    for j, e in enumerate(fs):
                        ft, fv, fs_ = ris[e["file"]]
                        s = 0
                        if ft != t: s += 100
                        if t != "str":
                            s += 0.6 if fv is None else (0 if fv == cd["val"] else 8)
                        s += 0.6 if fs_ is None else (0 if fs_ == cd["slancio"] else 8)
                        s += 0 if e["n"] == n else 4
                        s += j * 0.001
                        M[i, j] = s
                r, cc = linear_sum_assignment(M)
                tot = M[r, cc].sum()
                scarto = sum(1 for a, b in zip(r, cc) if M[a, b] >= 100)
                if migliore is None or (scarto, tot) < migliore[0]:
                    migliore = ((scarto, tot), k, [(loc[a][2], fs[b]["file"], M[a, b]) for a, b in zip(r, cc)])
        if migliore: out[cid] = migliore
    json.dump(out, open("/tmp/assegna.json", "w"))
    for cid, ((sc, tot), k, ass) in out.items():
        print(cid.replace("unmatchedt_", ""), k, "scarti tipo", sc, "costo %.1f" % tot, "di", len(ass))
