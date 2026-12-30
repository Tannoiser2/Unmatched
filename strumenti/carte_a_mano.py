#!/usr/bin/env python3
"""Effetti scritti a mano per le carte con risorse (Furia di Beowulf, Fuoco infernale di Ghost Rider, bobine di Tesla).
Idempotente. uso: python3 strumenti/carte_a_mano.py [contenuti/unmatchedtts/espansione.json]"""
import json, sys

def sp(nome, costo_ris, n, fai):
    return {"nome": nome, "costo": {"risorsa": costo_ris, "n": n}, "fai": fai}

def opz(q, chiave, msg, opzioni, opzionale=True):
    return {"quando": q, "op": "scegli_fx", "chiave": chiave, "msg": msg, "opzionale": opzionale, "opzioni": opzioni}

F, H, B = "furia", "fuoco", "bobine"
def gain(r, n, mx=99, q="dopo"): return {"quando": q, "op": "ris_guadagna", "risorsa": r, "n": n, "max": mx}

FX = {
 "beowulf_01": [gain(F, 1, 3, "subito"), {"quando": "durante", "op": "valore", "n": 1, "per": "risorsa", "risorsa": F}],
 "beowulf_02": [opz("durante", "b2a", "Spendere 2 Furia: il valore della carta diventa 5?", [sp("Spendi 2 Furia: valore 5", F, 2, [{"op": "imposta", "n": 5}])]),
                opz("durante", "b2b", "Spendere 1 Furia per potenziare la carta?", [sp("Spendi 1 Furia: potenzia", F, 1, [{"op": "potenzia_attacco"}])])],
 "beowulf_05": [opz("subito", "b5", "Spendere 2 Furia per infliggere danni pari al valore stampato della carta avversaria?",
                    [sp("Spendi 2 Furia", F, 2, [{"op": "danno", "n": 1, "per": "val_avv", "a": "avv"}])])],
 "beowulf_06": [{"quando": "durante", "op": "spendi_quanti", "risorsa": F, "fai": [{"op": "valore", "n": 2}]}],
 "beowulf_10": [{"quando": "gioco", "op": "ris_guadagna_boost", "risorsa": F, "max": 3}],
 "ghost_rider_00": [opz("dopo", "g0", "Spendere 1 Fuoco infernale per pescare 2 carte?", [sp("Spendi 1 Fuoco: pesca 2", H, 1, [{"op": "pesca", "n": 2}])])],
 "ghost_rider_01": [opz("dopo", "g1", "Spendere 2 Fuoco infernale per ottenere 1 azione?", [sp("Spendi 2 Fuoco: 1 azione", H, 2, [{"op": "azione", "n": 1}])])],
 "ghost_rider_03": [{"quando": "dopo", "op": "ris_guadagna", "risorsa": H, "n": 1, "per": "danno", "se": {"vinto": False}}],
 "ghost_rider_04": [{"quando": "durante", "op": "spendi_quanti", "risorsa": H, "fai": [{"op": "valore", "n": 1}]}],
 "ghost_rider_05": [opz("dopo", "g5", "Spendere 1 Fuoco infernale per muoverti di 2 spazi?", [sp("Spendi 1 Fuoco: muovi 2", H, 1, [{"op": "muovi", "n": 2, "a": "io"}])])],
 "ghost_rider_07": [{"quando": "durante", "op": "valore", "n": 1, "per": "risorsa", "risorsa": H}],
 "ghost_rider_08": [{"quando": "durante", "op": "da_boost", "fonte": "carta_avv", "effetto": "valore"},
                    opz("durante", "g8", "Spendere 2 Fuoco infernale per ripetere l'effetto?", [sp("Spendi 2 Fuoco: ancora una volta", H, 2, [{"op": "da_boost", "fonte": "carta_avv", "effetto": "valore"}])])],
 "ghost_rider_09": [{"quando": "dopo", "op": "ris_guadagna", "risorsa": H, "n": 2, "se": {"mosso_turno": True}}],
 "ghost_rider_11": [{"quando": "gioco", "op": "ris_imposta", "risorsa": H, "n": 5}],
 "nikola_tesla_00": [opz("dopo", "t0", "Scaricare le bobine?", [sp("1 bobina: 1 azione", B, 1, [{"op": "azione", "n": 1}]),
                                                              sp("2 bobine: 1 azione e pesca 1", B, 2, [{"op": "azione", "n": 1}, {"op": "pesca", "n": 1}])])],
 "nikola_tesla_01": [opz("dopo", "t1", "Scegli un effetto.", [{"nome": "Carica entrambe le bobine", "fai": [{"op": "ris_imposta", "risorsa": B, "n": 2}]},
                                                             sp("Scarica entrambe: Tesla recupera 2", B, 2, [{"op": "cura", "n": 2, "a": "io"}])], False)],
 "nikola_tesla_02": [opz("durante", "t2", "Scaricare le bobine?", [sp("1 bobina: valore 5", B, 1, [{"op": "imposta", "n": 5}]),
                                                                 sp("2 bobine: valore 7", B, 2, [{"op": "imposta", "n": 7}])])],
 "nikola_tesla_03": [{"quando": "dopo", "op": "pesca", "n": 1},
                     opz("dopo", "t3", "Scaricare le bobine per pescare di più?", [sp("1 bobina: pesca 1 in più", B, 1, [{"op": "pesca", "n": 1}]),
                                                                                  sp("2 bobine: pesca 2 in più e recupera 1", B, 2, [{"op": "pesca", "n": 2}, {"op": "cura", "n": 1, "a": "io"}])])],
 "nikola_tesla_04": [gain(B, 1, 2), {"quando": "dopo", "op": "ris_imposta", "risorsa": B, "n": 2, "se": {"vinto": True}}],
 "nikola_tesla_05": [opz("dopo", "t5", "Scaricare le bobine?", [sp("1 bobina: 1 danno ai nemici nella zona", B, 1, [{"op": "danno", "n": 1, "a": "nemici_zona"}]),
                                                              sp("2 bobine: 2 danni ai nemici nella zona", B, 2, [{"op": "danno", "n": 2, "a": "nemici_zona"}])])],
 "nikola_tesla_06": [opz("subito", "t6", "Scaricare 1 bobina per annullare gli effetti della carta avversaria?", [sp("1 bobina: annulla gli effetti", B, 1, [{"op": "annulla"}])])],
 "nikola_tesla_07": [{"quando": "dopo", "op": "muovi", "n": 2, "a": "avv"},
                     opz("dopo", "t7", "Scaricare le bobine?", [sp("1 bobina: muovi Tesla di 2", B, 1, [{"op": "muovi", "n": 2, "a": "io"}]),
                                                              sp("2 bobine: muovi Tesla di 2 e l'avversario scarta a caso", B, 2, [{"op": "muovi", "n": 2, "a": "io"}, {"op": "scarta", "n": 1, "chi": "avv", "modo": "caso"}])])],
 "nikola_tesla_09": [{"quando": "gioco", "op": "ris_imposta", "risorsa": B, "n": 2}, {"quando": "gioco", "op": "azione", "n": 1}],
}

if __name__ == "__main__":
    path = next((a for a in sys.argv[1:] if not a.startswith("--")), "contenuti/unmatchedtts/espansione.json")
    d = json.load(open(path, encoding="utf-8"))
    n = 0
    for k, fx in FX.items():
        c = d["carte"].get("unmatchedt_en_" + k)
        if c is None: print("manca", k); continue
        c["fx"] = json.loads(json.dumps(fx)); c["solo_valori"] = False; c["effetti_a_mano"] = True; n += 1
    json.dump(d, open(path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("carte con effetti scritti a mano:", n)
