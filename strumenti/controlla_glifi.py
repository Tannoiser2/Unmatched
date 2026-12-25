#!/usr/bin/env python3
"""Controlla che ogni carattere usato nei testi del gioco esista nei font del progetto:
un carattere mancante a schermo diventa un quadratino. Esce con errore se ne trova.
   python3 strumenti/controlla_glifi.py        (servono fonttools e brotli)"""
import glob, os, re, sys
from fontTools.ttLib import TTFont
radice = os.path.join(os.path.dirname(__file__), "..")
font = {n: set(TTFont(os.path.join(radice, "font", n + ".woff2")).getBestCmap()) for n in ["titoli", "testo", "testo_grassetto", "testo_corsivo"]}
file = glob.glob(radice + "/ui/*.gd") + glob.glob(radice + "/motore/*.gd") + glob.glob(radice + "/rete/*.gd") + glob.glob(radice + "/contenuti/*/espansione.json")
guai = {}
for f in file:
    testo = open(f, encoding="utf-8").read()
    # nei sorgenti contano solo le stringhe; nei JSON tutto
    pezzi = [testo] if f.endswith(".json") else re.findall(r'"((?:[^"\\]|\\.)*)"', testo)
    for p in pezzi:
        for ch in p:
            if ord(ch) < 32:
                continue
            for n, cm in font.items():
                if ord(ch) not in cm:
                    guai.setdefault((ch, n), set()).add(os.path.basename(f))
if guai:
    for (ch, n), dove in sorted(guai.items()):
        print("MANCA U+%04X «%s» nel font %s: %s" % (ord(ch), ch, n, ", ".join(sorted(dove))))
    sys.exit(1)
print("Glifi a posto: tutti i caratteri dei testi esistono nei quattro font.")
