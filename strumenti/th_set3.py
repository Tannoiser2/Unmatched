#!/usr/bin/env python3
"""Regole speciali del volume 3 (Barbanera, Pandora, Loki) e TMNT (Donatello): carte e abilita.
Idempotente: si puo rilanciare."""
import json, sys
P = 'contenuti/unmatchedtts/espansione.json'
d = json.load(open(P))
C, K = d['combattenti'], d['carte']

def carta(cid, fx=None, **kv):
    c = K[cid]
    if fx is not None:
        c['fx'] = fx
    for k, v in kv.items():
        c[k] = v
    c['da_completare'] = False

# ---------------- Barbanera ----------------
b = 'unmatchedt_it_barbanera_%02d'
carta(b % 0, [{"quando": "gioco", "op": "muovi", "n": 3, "a": "alleati", "attraversa": True},
              {"quando": "gioco", "op": "ruba_dobloni", "n": 1}])
carta(b % 1, [{"quando": "durante", "op": "valore", "n": -2, "per": "dobloni_pagati"}], inannullabile=True)
carta(b % 3, [{"quando": "subito", "op": "riscatto", "n": 2, "fai": [{"op": "annulla"}]}])
carta(b % 4, [{"quando": "subito", "op": "riscatto", "n": 1, "fai": [{"op": "guarda_mano", "scarta": True}]}])
carta(b % 5, [{"quando": "dopo", "op": "riscatto", "n": 2, "fai": [{"op": "danno", "n": 3, "a": "scelta_nemico_zona"}]}])
carta(b % 9, [{"quando": "durante", "op": "imposta", "n": 5, "se": {"alleati_adiacenti_avv_min": 1}},
              {"quando": "dopo", "op": "riscatto", "n": 1, "fai": [{"op": "azione", "n": 1}]}])
carta(b % 10, [{"quando": "gioco", "op": "riscatto", "n": 1, "fai": [{"op": "cura", "n": 2, "a": "io"}]},
               {"quando": "gioco", "op": "riscatto", "n": 1, "fai": [{"op": "evoca", "n": 1, "dove": "ovunque"}]},
               {"quando": "gioco", "op": "riscatto", "n": 1, "fai": [{"op": "azione", "n": 1}]}])
carta(b % 11, [{"quando": "subito", "op": "riscatto", "n": 1, "fai": [{"op": "scarta", "n": 1, "chi": "avv"}]},
               {"quando": "dopo", "op": "riscatto", "n": 1, "fai": [{"op": "danno", "n": 1, "a": "nemici_zona"}]}])
for ab in C['unmatchedt_blackbeard']['abilita']:
    ab['auto'] = 'si'
    ab['ris_su_danno']['solo_comb'] = True

# ---------------- Pandora ----------------
pa = 'unmatchedt_it_pandora_%02d'
carta(pa % 0, [{"quando": "subito", "op": "annulla"},
               {"quando": "dopo", "op": "cura", "n": 1, "per": "sciagure_rivelate", "a": "io"}])
carta(pa % 2, [{"quando": "dopo", "op": "recupera", "dove": "cima", "se": {"vinto": True}}])
carta(pa % 6, [{"quando": "durante", "op": "scarta_mazzo_valore", "da": "cima"},
               {"quando": "dopo", "op": "cura", "n": 2, "a": "io", "se": {"vinto": True}}])
carta(pa % 7, [{"quando": "durante", "op": "valore", "n": 1, "per": "sciagure_rivelate"},
               {"quando": "dopo", "op": "guarda_mano"}])
carta(pa % 8, [{"quando": "gioco", "op": "pesca", "n": 1, "per": "sciagure_rivelate"},
               {"quando": "gioco", "op": "muovi", "n": 1, "a": "scelta_nemico"},
               {"quando": "gioco", "op": "azione", "n": 1}])
pv = C['unmatchedt_pandora']
for gr in pv['gregari']:
    gr['riserva'] = True
pv['abilita'] = [{
    "nome": "Vaso di Pandora", "quando": "inizio_turno", "auto": "si",
    "testo": "Inizi senza Cacodemoni sul tabellone. All'inizio del tuo turno apri il Vaso di Pandora: rivela 1 sciagura e risolvila, poi puoi rivelarne altre una alla volta. Se le piume arrivano a 3 o più ti fermi e Pandora subisce 1 danno per ogni sciagura rivelata. A fine turno rimescoli tutto.",
    "fai": [{"op": "apri_vaso"}],
    "sciagure": [
        {"nome": "Sfortuna", "piume": 2, "fx": []},
        {"nome": "Avidità", "piume": 1, "fx": [{"op": "pesca", "n": 1}]},
        {"nome": "Speranza", "piume": 0, "fx": [{"op": "vaso_speranza"}]},
        {"nome": "Sventura", "piume": 0, "fx": [{"op": "evoca", "n": 1, "dove": "zona"}]},
        {"nome": "Confusione", "piume": 0, "fx": [{"op": "muovi", "n": 1, "a": "io"}]},
        {"nome": "Dolore", "piume": 1, "fx": [{"op": "danno", "n": 1, "a": "nemici_adiacenti"}]},
        {"nome": "Fatica", "piume": 1, "fx": [{"op": "fatica", "n": 1}]},
    ]}]

# ---------------- Loki ----------------
lk = 'unmatchedt_it_loki_%02d'
LOKI = {"combattente": "unmatchedt_loki"}
NONL = {"non_combattente": "unmatchedt_loki"}
for i in (0, 1, 4, 10):
    K[lk % i]['tranello'] = True
carta(lk % 0, [{"quando": "gioco", "op": "piazza", "dove": "adiacente_io", "a": "scelta_nemico", "se": LOKI},
               {"quando": "gioco", "op": "avv_guarda_mia", "se": NONL}])
carta(lk % 1, [{"quando": "durante", "op": "scambia_valori", "se": LOKI},
               {"quando": "dopo", "op": "cura", "n": 3, "a": "eroe_avv", "se": NONL}])
carta(lk % 2, [{"quando": "durante", "op": "valore", "n": 3, "per": "tranelli_mano_avv"}], inannullabile=True)
carta(lk % 3, [{"quando": "durante", "op": "imposta", "n": 6, "se": {"mano_avv_maggiore": True}}])
carta(lk % 4, [{"quando": "dopo", "op": "pesca", "n": 1, "se": LOKI},
               {"quando": "dopo", "op": "danno", "n": 2, "a": "eroe", "se": NONL}])
carta(lk % 5, [{"quando": "durante", "op": "rivela_mano_valore"}])
carta(lk % 6, [{"quando": "dopo", "op": "pesca", "n": 1},
               {"quando": "dopo", "op": "pesca", "n": 1, "se": {"avv_giocato": "Tranello"}}])
carta(lk % 7, [{"quando": "subito", "op": "azzera_avv", "se": {"avv_giocato": "Tranello"}},
               {"quando": "subito", "op": "annulla", "se": {"avv_giocato_non": "Tranello"}}])
carta(lk % 9, [{"quando": "durante", "op": "scegli_fx", "chiave": "muta", "msg": "Scegli l'effetto di Mutaforma.", "opzioni": [
                {"nome": "+1 per ogni carta nella mano avversaria", "fai": [{"op": "valore", "n": 1, "per": "carte_mano_avv"}]},
                {"nome": "Ottieni 1 azione", "fai": [{"op": "azione", "n": 1}]}]}])
carta(lk % 10, [{"quando": "durante", "op": "sindri", "se": LOKI},
                {"quando": "dopo", "op": "loki_riprende_scarto", "se": NONL}])
for ab in C['unmatchedt_loki']['abilita']:
    ab['dispettoso'] = True
    ab['auto'] = 'si'

# ---------------- Donatello ----------------
dn = 'unmatchedt_th_donatello_%02d'
carta(dn % 0, [{"quando": "gioco", "op": "muovi", "n": 5, "a": "scelta_alleato", "attraversa": True}])
carta(dn % 1, [{"quando": "gioco", "op": "rimuovi_scarti", "tipi": ["stratagemma"], "max": 4, "dà": "azioni"}], invenzione="strat_azione")
carta(dn % 2, [{"quando": "dopo", "op": "rimuovi_scarti", "tipi": ["difesa", "versatile"], "max": 4, "dà": "cura"}], invenzione="dif_piu1")
carta(dn % 3, [{"quando": "durante", "op": "rimuovi_scarti", "tipi": ["attacco", "versatile"], "max": 4, "dà": "valore"}], invenzione="att_piu1")
carta(dn % 4, [{"quando": "gioco", "op": "pesca", "n": 1}, {"quando": "gioco", "op": "azione", "n": 1}])
carta(dn % 5, [{"quando": "gioco", "op": "recupera", "dove": "mano"}, {"quando": "gioco", "op": "pesca", "n": 1}])
carta(dn % 8, [{"quando": "durante", "op": "scarta_mazzo_valore", "da": "fondo"}])
carta(dn % 9, [{"quando": "dopo", "op": "muovi", "n": 3, "a": "scelta_alleato", "attraversa": True}])
carta(dn % 10, [{"quando": "subito", "op": "annulla_dopo"}])
carta(dn % 13, [{"quando": "dopo", "op": "scarti_in_fondo", "se": {"vinto": True}}])
for ab in C['unmatchedt_donatello']['abilita']:
    ab['auto'] = 'parziale'

json.dump(d, open(P, 'w'), ensure_ascii=False, indent=1)
print('ok')
