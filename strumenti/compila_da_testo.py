#!/usr/bin/env python3
"""Traduce in fx i testi delle carte verificate (scheda_verificata). Solo frasi riconosciute; se anche una sola frase e sconosciuta la carta resta senza traduzione automatica.
uso: compila_da_testo.py espansione.json"""
import json, re, sys
N = {"a": 1, "an": 1, "one": 1, "1": 1, "2": 2, "two": 2, "3": 3, "three": 3, "4": 4, "5": 5}
def frase(s, q, vinto=None):
    """s = frase senza punto; restituisce lista di fx oppure None."""
    s = s.strip(); se = {"vinto": True} if vinto else {}
    def mk(op, **k):
        e = {"quando": q, "op": op}; e.update(k)
        if se: e["se"] = dict(se)
        return [e]
    m = re.fullmatch(r"[Dd]raw (\w+) cards?", s)
    if m and m.group(1) in N: return mk("pesca", n=N[m.group(1)])
    if re.fullmatch(r"[Gg]ain 1 action", s): return mk("azione", n=1)
    if re.fullmatch(r"[Cc]ancel all effects on your opponent's card", s): return [{"quando": "subito", "op": "annulla"}]
    m = re.fullmatch(r"[Dd]eal (\w+) damage to the opposing fighter", s)
    if m and m.group(1) in N: return mk("danno", n=N[m.group(1)], a="avv")
    m = re.fullmatch(r"[Yy]our opponent discards (\w+) (?:random )?cards?", s)
    if m and m.group(1) in N: return mk("scarta", n=N[m.group(1)], chi="avv")
    m = re.fullmatch(r"[A-Z][\w\.' ]+? recovers (\w+) health", s)
    if m and m.group(1) in N: return mk("cura", n=N[m.group(1)], a="io")
    m = re.fullmatch(r"[Mm]ove [A-Z][\w\.' ]+? up to (\w+) spaces?", s)
    if m and m.group(1) in N: return mk("muovi", n=N[m.group(1)], a="io")
    m = re.fullmatch(r"If you won the combat, (.+)", s)
    if m and not vinto: return frase(m.group(1), q, True)
    return None
def traduci(testo):
    parti = re.split(r"(During combat:|After combat:|Immediately:)", testo)
    blocchi = []
    if parti[0].strip(): blocchi.append(("gioco", parti[0]))
    for i in range(1, len(parti), 2): blocchi.append(({"During combat:": "durante", "After combat:": "dopo", "Immediately:": "subito"}[parti[i]], parti[i + 1]))
    fx = []
    for q, t in blocchi:
        t = t.strip()
        m = re.fullmatch(r"(Draw 1 card)\. If you won the combat, draw 2 cards instead\.?", t)
        if m: fx += [{"quando": q, "op": "pesca", "n": 1}, {"quando": q, "op": "pesca", "n": 1, "se": {"vinto": True}}]; continue
        for f in [x for x in re.split(r"\.\s*", t) if x.strip()]:
            r = frase(f, q)
            if r is None: return None
            fx += r
    return fx
if __name__ == "__main__":
    p = sys.argv[1]; d = json.load(open(p)); tot = auto = 0
    for k, c in d["carte"].items():
        if not c.get("scheda_verificata") or not c.get("testo"): continue
        tot += 1; fx = traduci(c["testo"])
        if fx is not None and "durante" not in [e["quando"] for e in fx] or fx == []:
            c["fx"] = fx or []; c["effetti_automatici"] = True; auto += 1
        elif c.get("effetti_compilati"): c["effetti_parziali"] = True
        else: c["fx"] = c.get("fx", [])
    print("carte verificate", tot, "con effetti tradotti dal testo", auto)
