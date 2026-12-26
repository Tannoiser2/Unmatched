#!/usr/bin/env python3
"""Legge le schede di riferimento dei mazzi (PDF) e produce un JSON: {mazzo: [carte]}.
uso: leggi_schede.py cartella_pdf uscita.json"""
import sys, os, re, json, subprocess
TIPI = ("ATTACK", "DEFENSE", "VERSATILE", "SCHEME")
RX = re.compile(r"^\s*(\d+)\s+(.*?)\s+(" + "|".join(TIPI) + r")\s+(\d+|N/A)\s+(\d+)\s*(.*)$")
PREF = {"During": "During combat:", "After": "After combat:", "Before": "Immediately:", "Immediately": "Immediately:"}
def leggi(path):
    t = subprocess.run(["pdftotext", "-layout", path, "-"], capture_output=True, text=True).stdout
    carte = []; cur = None
    for ln in t.splitlines():
        if not ln.strip() or ln.startswith("Count"): continue
        m = RX.match(ln)
        if m:
            n, pre, tipo, val, bo, rest = m.groups()
            # colonna dove inizia l'effetto = posizione del resto nella riga
            col = ln.rfind(rest) if rest else len(ln)
            parole = pre.split()
            k = len(parole)
            while k > 1 and (parole[k - 1].isupper() or parole[k - 1] in ("N/A",)) and not parole[k - 1].endswith("!"):
                k -= 1
            nome = " ".join(parole[:k]); pers = " ".join(parole[k:])
            if not nome: nome, pers = pre, ""
            tim = ""; mm = re.match(r"^(During|After|Before|Immediately)\b\s*(.*)$", rest)
            if mm: tim, rest = mm.groups()
            testo = (PREF[tim] + " " if tim else "") + rest.strip()
            cur = {"n": int(n), "nome": nome, "pers": pers, "tipo": tipo, "val": None if val == "N/A" else int(val), "slancio": int(bo), "testo": testo, "_col": col, "_ns": ln.find(nome.split()[0], ln.find(n) + len(n)), "_ps": (ln.find(pers, ln.find(nome) + len(nome)) if pers else col)}
            carte.append(cur)
        elif cur is not None:
            sx = ln[:cur["_col"] - 1].strip() if len(ln) > 0 else ""
            dx = ln[cur["_col"] - 1:].strip() if len(ln) > cur["_col"] - 1 else ""
            # le righe di continuazione hanno il nome a sinistra e l'effetto a destra
            fr = ln[cur["_ns"]:cur["_ps"]].strip() if cur["_ps"] > cur["_ns"] else ""
            if fr and not fr.startswith("("): cur["nome"] += " " + fr
            if dx: cur["testo"] = (cur["testo"] + " " + dx).strip()
    for c in carte: c.pop("_col"); c.pop("_ns"); c.pop("_ps")
    return carte
if __name__ == "__main__":
    out = {}
    for f in sorted(os.listdir(sys.argv[1])):
        if f.endswith(".pdf"): out[f[:-4]] = leggi(os.path.join(sys.argv[1], f))
    json.dump(out, open(sys.argv[2], "w"), ensure_ascii=False, indent=1)
    for k, v in out.items(): print(k, len(v), sum(c["n"] for c in v))
