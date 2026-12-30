#!/usr/bin/env python3
"""Traduce in effetti del motore il testo inglese (testo_en) delle carte importate che non hanno ancora effetti.
Regola: una carta riceve gli effetti solo se OGNI sua frase è riconosciuta; altrimenti resta com'è (solo valori).
Idempotente. uso: python3 strumenti/effetti_da_inglese.py [contenuti/unmatchedtts/espansione.json] [--elenco]"""
import json, re, sys, collections
sys.path.insert(0, __file__.rsplit("/", 1)[0])
import compila_da_testo as C

NUM = {"a": 1, "an": 1, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6}
def num(w):
    w = w.lower()
    return int(w) if w.isdigit() else NUM.get(w)
NOME = r"(?:[A-Z][\w\.']*(?: [A-Z][\w\.']*)*)"

ICONE = {"FARFALLA": "farfalla", "APE": "ape"}

def frasi(s, q, tipo, prima, icona=""):
    """Una frase -> lista di fx, oppure None se non riconosciuta. 'prima' = fx già prodotti dallo stesso blocco."""
    s = re.sub(r"\s+", " ", s.strip().rstrip(".")).replace("\u2019", "'")
    s = re.sub(r"^Then, ([A-Za-z])", lambda m: m.group(1).upper(), s)
    se = {"postura": icona} if icona else {}
    for pre, val in (("If you won the combat, ", True), ("If you lost the combat, ", False)):
        if s.startswith(pre):
            s = s[len(pre):]; se = dict(se, vinto=val)
    def mk(op, **k):
        e = {"quando": q, "op": op}; e.update(k)
        interno = e.get("se", {})
        if se or interno: e["se"] = dict(interno, **se)
        return [e]
    m = re.fullmatch(r"Gain (\w+) actions?", s)
    if m and num(m.group(1)): return mk("azione", n=num(m.group(1)))
    m = re.fullmatch(r"[Dd]raw (\w+) cards?", s)
    if m and num(m.group(1)): return mk("pesca", n=num(m.group(1)))
    m = re.fullmatch(r"(?:" + NOME + r" recovers|[Rr]ecover) (\w+) health", s)
    if m and num(m.group(1)): return mk("cura", n=num(m.group(1)), a="io")
    m = re.fullmatch(r"Move (?:your fighter|this fighter|" + NOME + r") up to (\w+) spaces?", s)
    if m and num(m.group(1)): return mk("muovi", n=num(m.group(1)), a="io")
    m = re.fullmatch(r"Move the opposing fighter up to (\w+) spaces?", s)
    if m and num(m.group(1)): return mk("muovi", n=num(m.group(1)), a="avv")
    m = re.fullmatch(r"Move each of your fighters up to (\w+) spaces?", s)
    if m and num(m.group(1)): return mk("muovi", n=num(m.group(1)), a="alleati")
    m = re.fullmatch(r"[Cc]hoose one of the fighters in the combat and move them up to (\w+) spaces?", s)
    if m and num(m.group(1)): return mk("muovi", n=num(m.group(1)), a="scelta_combattenti")
    m = re.fullmatch(r"[Mm]ove one of the fighters in the combat up to (\w+) spaces?", s)
    if m and num(m.group(1)): return mk("muovi", n=num(m.group(1)), a="scelta_combattenti")
    m = re.fullmatch(r"[Ii]f the opposing fighter is a hero, this card's value is (\w+) instead", s)
    if m and num(m.group(1)) is not None and q == "durante": return mk("imposta", n=num(m.group(1)), se={"avv_tipo": "eroe"})
    m = re.fullmatch(r"[Ii]f the opposing fighter is not adjacent to your fighter, this card's value is (\w+) instead", s)
    if m and num(m.group(1)) is not None and q == "durante": return mk("imposta", n=num(m.group(1)), se={"adiacente": False})
    m = re.fullmatch(r"(?:You|They|She|He) may move (?:them |that fighter |it |him |her )?through (?:spaces containing )?opposing fighters", s)
    if m:
        mov = [e for e in prima if e["op"] == "muovi"]
        if not mov: return None
        for e in mov: e["attraversa"] = True
        return []
    m = re.fullmatch(r"Deal (\w+) damages? to each opposing fighter adjacent to (?:your fighter|this fighter|" + NOME + r")", s)
    if m and num(m.group(1)): return mk("danno", n=num(m.group(1)), a="nemici_adiacenti")
    m = re.fullmatch(r"Deal (\w+) damages? to each opposing fighter in (?:your fighter's|this fighter's|" + NOME + r"'s) zone", s)
    if m and num(m.group(1)): return mk("danno", n=num(m.group(1)), a="nemici_zona")
    m = re.fullmatch(r"Deal (\w+) damages? to an opposing fighter in (?:your fighter's|this fighter's|" + NOME + r"'s) zone", s)
    if m and num(m.group(1)): return mk("danno", n=num(m.group(1)), a="scelta_nemico_zona")
    m = re.fullmatch(r"This card's value is \+(\w+) for each other (\w+) card in your discard pile", s)
    if m and num(m.group(1)) and q == "durante": return mk("valore", n=num(m.group(1)), per="gruppo_scarti", gruppo=m.group(2))
    m = re.fullmatch(r"Take all other (\w+) cards from your discard pile and add them to your hand", s)
    if m: return mk("recupera", modo="tutte", gruppo=m.group(1))
    m = re.fullmatch(r"You may move (?:your fighter|this fighter|" + NOME + r") up to (\w+) spaces?", s)
    if m and num(m.group(1)):
        e = mk("facoltativo", msg="Muovere fino a %d spazi?" % num(m.group(1)), fai=[{"op": "muovi", "n": num(m.group(1)), "a": "io"}])
        return e
    # ── valore BOOST di una carta pescata, scartata o rivelata ──
    if q == "durante" or q == "dopo":
        pend = lambda: [e for e in prima if e["op"] == "da_boost" and not e.get("effetto")]
        if s == "Discard the top card of your deck": return mk("da_boost", fonte="mazzo_mio_scarta", effetto="")
        if s == "Reveal the top card of your deck": return mk("da_boost", fonte="mazzo_mio_rivela", effetto="")
        if s == "Your opponent discards the top card of their deck": return mk("da_boost", fonte="mazzo_avv_scarta", effetto="")
        if s == "Reveal the top card of your opponent's deck": return mk("da_boost", fonte="mazzo_avv_rivela", effetto="")
        if s == "Reveal the top card of your deck and your opponent's deck": return mk("da_boost", fonte="confronto", effetto="")
        if re.fullmatch(r"Add the BOOST value of the opposing fighter's card to this card's (?:attack )?value", s):
            return mk("da_boost", fonte="carta_avv", effetto="valore")
        m = re.fullmatch(r"Add its BOOST value to this card's (?:attack )?value", s)
        if m:
            sc = [e for e in prima if e["op"] == "scarta" and e.get("chi") == "avv" and e.get("modo") == "caso"]
            if pend():
                pend()[-1]["effetto"] = "valore"; return []
            if sc:
                e = sc[-1]; e.clear(); e.update({"quando": q, "op": "da_boost", "fonte": "mano_avv_caso", "effetto": "valore"}); return []
            return None
        if s == "Increase the value of this card by twice that card's BOOST value" and pend():
            pend()[-1].update(effetto="valore", mult=2); return []
        if re.fullmatch(r"(?:" + NOME + r"(?: and " + NOME + r")? recovers?|[Rr]ecover) health equal to (?:its|that card's) BOOST value", s) and pend():
            pend()[-1]["effetto"] = "cura"; return []
        if re.fullmatch(r"[Dd]raw cards equal to that card's BOOST value", s) and pend():
            pend()[-1]["effetto"] = "pesca"; return []
        m = re.fullmatch(r"If your card has a higher BOOST value, deal (\w+) damage to the opposing fighter", s)
        if m and num(m.group(1)) and pend() and pend()[-1].get("fonte") == "confronto":
            pend()[-1].update(effetto="danno", n=num(m.group(1))); return []
        if s == "You may put it on the bottom of their deck" and pend() and pend()[-1].get("fonte") == "mazzo_avv_rivela":
            pend()[-1]["effetto"] = "fondo"; return []
    m = re.fullmatch(r"Your opponent draws (\w+) cards?", s)
    if m and num(m.group(1)): return mk("pesca", n=num(m.group(1)), chi="avv")
    m = re.fullmatch(r"The opposing fighter takes (\w+) damage", s)
    if m and num(m.group(1)): return mk("danno", n=num(m.group(1)), a="avv")
    if s == "Shuffle your hand into your deck": return mk("mano_nel_mazzo")
    if s == "Change size": return mk("postura", a="ciclo", fra=["grande", "piccola"])
    LOOK = r"(?:Choose an opponent and l|L)ook at (?:your opponent's|their) hand"
    DISC = r"(?:1|a|one) card (?:in their hand )?for them to discard"
    if re.fullmatch(LOOK, s): return mk("guarda_mano")
    if re.fullmatch(LOOK + r"(?: and c| C|, then c)hoose " + DISC, s): return mk("guarda_mano", scarta=True)
    if re.fullmatch(r"[Cc]hoose " + DISC, s):
        g = [e for e in prima if e["op"] == "guarda_mano"]
        if not g: return None
        g[-1]["scarta"] = True
        return []
    m = re.fullmatch(r"Draw until you have (\w+) cards in your hand", s)
    if m and num(m.group(1)): return mk("pesca", fino_a=num(m.group(1)))
    m = re.fullmatch(r"Deal (\w+) damages? to any (?:one )?fighter", s)
    if m and num(m.group(1)): return mk("danno", n=num(m.group(1)), a="scelta_qualsiasi")
    m = re.fullmatch(r"Deal (\w+) damages? to the opposing fighter", s)
    if m and num(m.group(1)): return mk("danno", n=num(m.group(1)), a="avv")
    m = re.fullmatch(r"Your opponent discards (\w+) (random )?cards?", s)
    if m and num(m.group(1)): return mk("scarta", n=num(m.group(1)), chi="avv", modo="caso" if m.group(2) else "scelta")
    if s == "Cancel all effects on your opponent's card": return [{"quando": "subito", "op": "annulla"}]
    if s == "You may BOOST this card" or s == "You may BOOST this attack":
        if tipo in ("attacco", "versatile") and q == "durante": return mk("potenzia_attacco")
        return None
    m = re.fullmatch(r"If your fighter started this turn in a different space, this card's value is (\w+) instead", s)
    if m and num(m.group(1)) is not None and q == "durante": return mk("imposta", n=num(m.group(1)), se={"mosso_turno": True})
    if s == "The value of this card is equal to the number of cards in your hand" and q == "durante":
        return mk("imposta", n=1, per="carte_mano", ogni=1)
    if " and " in s and not re.search(r"\b(fighter|them|adjacent)\b.*\band\b", s.split(" and ")[0]):
        a, b = s.split(" and ", 1)
        ra = frasi(("If you won the combat, " if se.get("vinto") is True else "If you lost the combat, " if se.get("vinto") is False else "") + a, q, tipo, prima)
        rb = frasi(("If you won the combat, " if se.get("vinto") is True else "If you lost the combat, " if se.get("vinto") is False else "") + b[0].upper() + b[1:], q, tipo, prima)
        if ra and rb: return ra + rb
    if s == "Choose an empty space in this fighter's zone": return []
    if s == "Place this fighter in that space":
        return mk("piazza", dove="zona", a="io")
    return None

def traduci(t):
    t = t.replace("\u2019", "'")
    parti = re.split(r"(During combat:|After combat:|Immediately:)", t)
    blocchi = []
    if parti[0].strip(): blocchi.append(("gioco", parti[0]))
    for i in range(1, len(parti), 2):
        blocchi.append(({"During combat:": "durante", "After combat:": "dopo", "Immediately:": "subito"}[parti[i]], parti[i + 1]))
    return blocchi

def compila(c):
    fx = []
    icona = ""
    for q, testo in traduci(c["testo_en"]):
        blocco = []
        for f in [x for x in re.split(r"(?<=[.!?])\s+", testo.strip()) if x.strip()]:
            while True:
                mi = re.match(r"\[([A-Z]+)\]\s*(.*)", f)
                if not mi: break
                if mi.group(1) not in ICONE: return None
                icona = ICONE[mi.group(1)]
                f = mi.group(2)
            if not f.strip(): continue
            r = frasi(f, q, c.get("tipo", ""), blocco, icona)
            if r is None: return None
            blocco += r
        fx += blocco
    if any(e["op"] == "da_boost" and not e.get("effetto") for e in fx): return None
    return fx

if __name__ == "__main__":
    path = next((a for a in sys.argv[1:] if not a.startswith("--")), "contenuti/unmatchedtts/espansione.json")
    d = json.load(open(path, encoding="utf-8"))
    nuove = 0; non = collections.Counter()
    for k, c in d["carte"].items():
        if c.get("fx") or not c.get("testo_en", "").strip(): continue
        fx = compila(c)
        mg = re.search(r"\b([A-Z]{4,}) card", c["testo_en"])
        if fx and mg and "each other" in c["testo_en"] or fx and mg and "Take all other" in c["testo_en"]:
            c["gruppo"] = mg.group(1)
        if fx:
            c["fx"] = fx; c["solo_valori"] = False; c["effetti_compilati"] = True; c["effetti_da_inglese"] = True
            nuove += 1
        else:
            non[c["testo_en"][:70]] += 1
    json.dump(d, open(path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    tot = len(d["carte"]); con = sum(1 for c in d["carte"].values() if c.get("fx"))
    print("carte con effetti nuovi:", nuove, "| in tutto con effetti:", con, "su", tot)
