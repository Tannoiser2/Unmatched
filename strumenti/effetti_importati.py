#!/usr/bin/env python3
"""Effetti compilati a mano per le carte importate (numero carta -> elenco fx). Solo quelli che il motore sa eseguire.
Le carte "parziali" hanno solo una parte dell'effetto scritto (la parte che il motore non conosce resta fuori).
uso: effetti_importati.py espansione.json"""
import json, sys
D = lambda n, **k: dict({"quando": "dopo", "op": "danno", "n": n}, **k)
EFFETTI = {
 # Leonardo
 842: [{"quando": "dopo", "op": "muovi", "n": 1, "a": "io"}],                      # parziale: manca l'azione scartando una carta
 841: [{"quando": "durante", "op": "valore", "n": 2, "per": "alleati_adiacenti"}],
 848: [{"quando": "dopo", "op": "pesca", "n": 1}],
 846: [{"quando": "gioco", "op": "muovi", "n": 3, "a": "alleati"}, {"quando": "gioco", "op": "pesca", "n": 1}],
 847: [{"quando": "gioco", "op": "cura", "n": 2, "a": "io"}, {"quando": "gioco", "op": "azione", "n": 1}],  # parziale: manca lo scambio di posto
 # Spider-Man
 311: [{"quando": "gioco", "op": "stato", "nome": "furia", "n": 1, "a": "io"}, {"quando": "gioco", "op": "pesca", "n": 1}, {"quando": "gioco", "op": "azione", "n": 1}],  # parziale: +1 solo al prossimo attacco
 305: [{"quando": "dopo", "op": "pesca", "n": 1, "se": {"adiacente": True}}],
 # Tomoe Gozen
 381: [{"quando": "subito", "op": "annulla", "se": {"avv_tipo": "eroe"}}, D(1, a="avv", se={"adiacente": True})],
 376: [{"quando": "durante", "op": "imposta", "n": 5, "se": {"avv_tipo": "eroe"}}],
 383: [{"quando": "dopo", "op": "pesca", "n": 2}],
 # Golden Bat
 694: [{"quando": "subito", "op": "annulla"}], 695: [{"quando": "subito", "op": "annulla"}],
 710: [D(1, a="nemici_zona"), D(1, a="nemici_zona", se={"vinto": True})],
 711: [D(1, a="nemici_zona"), D(1, a="nemici_zona", se={"vinto": True})],
 712: [D(1, a="nemici_zona"), D(1, a="nemici_zona", se={"vinto": True})],
 713: [{"quando": "dopo", "op": "scarta", "n": 1, "chi": "avv"}], 714: [{"quando": "dopo", "op": "scarta", "n": 1, "chi": "avv"}],
 715: [{"quando": "dopo", "op": "scarta", "n": 1, "chi": "avv"}],
 # Bullseye
 519: [{"quando": "gioco", "op": "pesca", "n": 2}],
 511: [{"quando": "subito", "op": "annulla"}],
 512: [{"quando": "dopo", "op": "muovi", "n": 1, "a": "io"}, {"quando": "dopo", "op": "pesca", "n": 1}, {"quando": "dopo", "op": "azione", "n": 1}],
 517: [{"quando": "dopo", "op": "danno", "n": 1, "a": "scelta_nemico_zona"}],
 # Bruce Lee
 912: [{"quando": "gioco", "op": "azione", "n": 1}],
 910: [{"quando": "dopo", "op": "pesca", "n": 1}, {"quando": "dopo", "op": "pesca", "n": 1, "se": {"vinto": True}}],
 922: [{"quando": "subito", "op": "annulla"}],
 925: [{"quando": "dopo", "op": "pesca", "n": 3, "se": {"pv_max": 5}}],
 914: [{"quando": "durante", "op": "imposta", "n": 6, "se": {"mano_max": 0}}, {"quando": "dopo", "op": "pesca", "n": 2}],
 917: [{"quando": "subito", "op": "annulla"}, {"quando": "dopo", "op": "azione", "n": 1}],
 920: [{"quando": "dopo", "op": "danno", "n": 1, "a": "avv"}, {"quando": "dopo", "op": "azione", "n": 1}],
 915: [{"quando": "dopo", "op": "pesca", "n": 1}, {"quando": "dopo", "op": "azione", "n": 1}],
 918: [{"quando": "dopo", "op": "azione", "n": 1}],
 919: [{"quando": "dopo", "op": "scarta", "n": 1, "chi": "avv"}, {"quando": "dopo", "op": "azione", "n": 1}],
 916: [{"quando": "dopo", "op": "azione", "n": 1}],
 # Sinbad
 198: [{"quando": "gioco", "op": "pesca", "n": 3}],
 197: [{"quando": "dopo", "op": "pesca", "n": 1}, {"quando": "dopo", "op": "pesca", "n": 1, "se": {"vinto": True}}],
 194: [{"quando": "subito", "op": "annulla"}],
 199: [{"quando": "dopo", "op": "muovi", "n": 3, "a": "io"}],
}
PARZIALI = {842, 847, 311, 519, 517, 912, 914, 918, 916}
if __name__ == "__main__":
    p = sys.argv[1]; d = json.load(open(p)); n = 0
    for num, fx in EFFETTI.items():
        c = d["carte"].get("unmatchedt_%d_00" % num)
        if not c: continue
        c["fx"] = fx; c["effetti_compilati"] = True
        if num in PARZIALI: c["effetti_parziali"] = True
        n += 1
    json.dump(d, open(p, "w"), ensure_ascii=False, indent=1); print("carte con effetti:", n)
