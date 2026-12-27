#!/usr/bin/env python3
"""Effetti completi delle carte e abilità degli eroi per i combattenti originali finiti.
Ogni voce traduce in effetti del motore il testo stampato sulla carta (campo "testo").
uso: effetti_completi.py contenuti/unmatchedtts/espansione.json"""
import json, sys

G = lambda op, **k: dict({"quando": "gioco", "op": op}, **k)
DU = lambda op, **k: dict({"quando": "durante", "op": op}, **k)
DO = lambda op, **k: dict({"quando": "dopo", "op": op}, **k)
SU = lambda op, **k: dict({"quando": "subito", "op": op}, **k)
VINTO = {"vinto": True}
SKIRMISH = [DO("muovi", n=2, a="scelta_combattenti", se=VINTO)]
MOMENTOUS = [DU("imposta", n=5, se={"mosso_turno": True})]
FEINT = [SU("annulla")]

EFFETTI = {
    # ── Spider-Man ──
    301: [DO("pesca", n=1, per="danno")],
    307: [DO("muovi", n=1, per="danno", a="avv")],
    308: [DO("piazza", a="io", dove="zona", se=VINTO)],
    300: [DO("danno", n=2, a="avv", se={"val_avv_min": 4})],
    310: [DU("tetto", n=2)],
    303: MOMENTOUS,
    304: [SU("no_pesca", chi="avv")],
    306: [DO("pesca", n=2, se={"val_avv_min": 4})],
    309: [DO("piazza", a="io", dove="zona")],
    305: [DO("pesca", n=1, se={"adiacente": True})],
    302: [G("cura", n=3, a="io"), G("piazza", a="io", dove="zona")],
    311: [G("stato", nome="potenza", n=1, a="io"), G("pesca", n=1), G("azione", n=1)],
    # ── Golden Bat ──
    712: [DO("danno", n=1, a="nemici_zona"), DO("danno", n=1, a="nemici_zona", se=VINTO)],
    715: [DO("scarta", n=1, chi="avv")],
    695: FEINT,
    699: [DO("recupera", modo="caso", se=VINTO)],
    701: [DU("imposta", n=4, se={"fuori_zona_partenza": True}), DO("muovi", n=5, a="io")],
    704: [DO("guarda_mazzo")],
    706: SKIRMISH,
    709: [SU("fermi")],
    693: [G("recupera", dove="mazzo"), G("pesca", n=2), G("muovi", n=4, a="io")],
    690: [G("piazza", a="io", dove="ovunque")],
    # ── Bullseye ──
    514: [DU("imposta", n=5, se={"mosso_turno": False})],
    513: [DU("potenzia_attacco", pesca_se_no=True)],
    512: [DO("muovi", n=1, a="io"), DO("pesca", n=1), DO("azione", n=1)],
    521: [SU("azzera_avv", se={"vinto_turno": True})],
    520: [DO("piazza", a="io", dove="fuori_zona")],
    516: [DO("muovi", n=4, a="io", esatto=True, attraversa=True)],
    511: FEINT,
    510: [DO("vinci"), DO("muovi", n=2, a="io")],
    518: [SU("scarta", n=1, chi="avv", modo="scelta", se={"vinto_turno": True})],
    517: [DO("danno", n=1, a="scelta_zona_avv", se={"avv_vivo": True})],
    515: [DU("imposta", n=6, se={"vinto_turno": True})],
    519: [G("pesca", n=2), G("pesca", n=1, se={"vinto_turno": True}), G("azione", n=1, se={"vinto_turno": True})],
    # ── Bruce Lee ──
    918: [DU("imposta", n=5, se={"uno_mosso_turno": True}), DO("azione", n=1)],
    919: [DO("scarta", n=1, chi="avv"), DO("azione", n=1)],
    915: [DO("pesca", n=1), DO("azione", n=1)],
    917: [SU("annulla"), DO("azione", n=1)],
    920: [DO("danno", n=1, a="avv"), DO("azione", n=1)],
    916: [DO("facoltativo", msg="Vuoi scambiare di posto con il combattente avversario?", fai=[{"op": "scambia_avv"}]), DO("azione", n=1)],
    925: [DO("pesca", n=3, se={"pv_max": 5})],
    924: [DO("recupera", filtro="Jeet Kune Do")],
    909: SKIRMISH,
    914: [DU("imposta", n=6, se={"mano_max": 0}), DO("pesca", n=2)],
    913: MOMENTOUS,
    922: FEINT,
    910: [DO("pesca", n=1), DO("pesca", n=1, se=VINTO)],
    921: [G("recupera", filtro="Jeet Kune Do"), G("azione", n=1)],
    923: [G("piazza", a="scelta_nemico_zona", dove="adiacente_io"), G("azione", n=1)],
    911: [G("danno", n=2, a="scelta_nemico_adiacente", torna_se_ko=True)],
    912: [G("stato", nome="potenza", n=1, a="io"), G("azione", n=1)],
}
# effetti che il motore applica solo in parte (detto nella scheda del combattente)
PARZIALI = {704: "guarda le carte ma non le riordina"}

EROI = {
    "unmatchedt_squirrel_girl": {},
    "unmatchedt_spider_man": {
        "eroe": {"rivela_attacco": True},
        "abilita": [{"nome": "Senso di ragno", "quando": "passiva", "fai": [],
                     "testo": "Quando un avversario attacca Spider-Man, prima che tu scelga la difesa deve dichiararti il valore stampato della sua carta."}],
        "stile": "Combattente completo: carte, abilità, punti vita e movimento dalle carte originali.",
    },
    "unmatchedt_golden_bat": {
        "abilita": [{"nome": "Il primo supereroe", "quando": "attacca", "se": {"senza_manovra": True}, "fai": [{"op": "valore", "n": 2}],
                     "testo": "Se in questo turno non hai fatto l'azione Manovra, gli attacchi di Golden Bat hanno +2."}],
        "stile": "Combattente completo: carte, abilità, punti vita e movimento dalle carte originali. «Sight Beyond Sight» guarda le carte ma non le riordina.",
    },
    "unmatchedt_bullseye": {
        "stile": "Tutte le carte sono attive. Manca l'abilità speciale: il cartoncino dell'eroe non è nel modulo.",
        "abilita_mancante": True,
    },
    "unmatchedt_bruce_lee": {
        "stile": "Tutte le carte sono attive. Manca l'abilità speciale: il cartoncino dell'eroe non è nel modulo.",
        "abilita_mancante": True,
    },
}

if __name__ == "__main__":
    p = sys.argv[1]
    d = json.load(open(p))
    n = 0
    for num, fx in EFFETTI.items():
        c = d["carte"].get("unmatchedt_%d_00" % num)
        if not c:
            print("manca la carta", num)
            continue
        c["fx"] = json.loads(json.dumps(fx))
        c["effetti_compilati"] = True
        c.pop("effetti_parziali", None)
        if num in PARZIALI:
            c["effetti_parziali"] = PARZIALI[num]
        n += 1
    for k, v in EROI.items():
        f = d["combattenti"][k]
        for kk, vv in v.items():
            if kk == "eroe":
                f["eroe"].update(vv)
            else:
                f[kk] = vv
        f.pop("solo_valori", None)
        f["da_completare"] = False
        f["effetti_completi"] = True
    json.dump(d, open(p, "w"), ensure_ascii=False, indent=1)
    print("carte con effetti:", n)
