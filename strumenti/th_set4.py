#!/usr/bin/env python3
"""Abilità solo testo -> automatiche (seconda tornata). Idempotente. Uso: python3 strumenti/th_set4.py"""
import json
P = 'contenuti/unmatchedtts/espansione.json'
e = json.load(open(P)); C = e['combattenti']; K = e['carte']

def ab(comb, nome):
    for a in C[comb]['abilita']:
        if a['nome'] == nome:
            return a
    raise KeyError(nome)

# Cloak & Dagger
a = ab('unmatchedt_cloak_dagger', 'Umbra')
a.update({"quando": "dopo_attacco", "se": {"vinto": True, "danno_min": 2}, "fai": [{"op": "scarta", "n": 1, "chi": "avv"}], "auto": "si"})
a = ab('unmatchedt_cloak_dagger', 'Rifrazione')
a.update({"quando": "dopo_attacco", "se": {"vinto": True, "danno_min": 2}, "fai": [{"op": "azione", "n": 1}], "auto": "si"})

# Elektra
a = ab('unmatchedt_elektra', 'Resurrezione')
a.update({"resurrezione": True, "auto": "si"})

# Ancient Leshen: +3 se ha già attaccato in questo turno; Lupi con movimento 3
a = ab('unmatchedt_ancient_leshen', 'Cuore della foresta')
a.update({"quando": "attacca", "se": {"attacchi_turno_min": 2}, "fai": [{"op": "valore", "n": 3}], "auto": "si"})
for gr in C['unmatchedt_ancient_leshen']['gregari']:
    gr['mov'] = 3

# Yennefer: se attacca può POTENZIARE l'attacco
a = ab('unmatchedt_yennefer_triss', 'Maga di Vengerberg')
a.update({"quando": "attacca", "fai": [{"op": "potenzia_attacco"}], "auto": "parziale"})

# Eredin: infuriato = movimento 3
a = ab('unmatchedt_eredin', 'Re della Caccia Selvaggia')
a.update({"mov_se": {"se": {"gregari_max": 0}, "mov": 3}, "auto": "si"})

# Tesla: i nemici colpiti vengono anche spostati di 1 spazio
a = ab('unmatchedt_nikola_tesla', 'Sovraccarico elettrico')
for ex in a['extra']:
    if ex.get('quando') == 'inizio_turno' and not any(x.get('op') == 'muovi' for x in ex['fai']):
        ex['fai'].append({"op": "muovi", "n": 1, "a": "nemici_adiacenti"})
a['auto'] = 'si'

# Houdini, Jekyll, Sherlock, Willow: già complete
for comb, nome in (('unmatchedt_harry_houdini', 'Grande fuga'), ('unmatchedt_dr_jekyll_mr_hyde', 'La doppia natura'),
                   ('unmatchedt_sherlock_holmes', 'Mente imbattibile'), ('unmatchedt_willow', 'Dark Willow'),
                   ('unmatchedt_king_arthur', 'Scatto del re')):
    ab(comb, nome)['auto'] = 'si'

# Daredevil: scatto alla cieca anche in attacco e in difesa
a = ab('unmatchedt_daredevil', 'Senso radar')
a.update({"quando": "attacca", "fai": [{"op": "potenzia_attacco", "solo_cieco": True}], "se": {"io_tipo": "eroe", "mano_max": 2}, "auto": "si",
          "extra": [{"quando": "difende", "se": {"io_tipo": "eroe", "mano_max": 2}, "fai": [{"op": "potenzia_difesa", "solo_cieco": True}]}]})

# Ghost Rider: Fuoco infernale in manovra
ab('unmatchedt_ghost_rider', 'Fuoco infernale').update({"fuoco_infernale": True, "auto": "si"})

# Achille: alla sconfitta di Patroclo scarta 2 carte a caso
ab('unmatchedt_achilles', 'Patroclo').update({"su_gregario_ko": [{"op": "scarta", "n": 2}], "auto": "si"})

# Moon Knight: Khonshu non subisce danni se non da combattimento
a = ab('unmatchedt_moon_knight', 'Identità')
if not any('immune_non_comb' in x for x in a['extra']):
    a['extra'].append({"immune_non_comb": "khonshu"})
a['auto'] = 'si'

# Sattler: un segnalino su ogni combattente alleato mosso
a = ab('unmatchedt_dr_sattler', 'Intuizione')
a['fai'] = [{"op": "segnalino_metti", "tipo": "intuizione", "dove": "alleati_mossi", "riserva": "intuizione"}]
a['auto'] = 'si'

# Donatello: Inventivo
ab('unmatchedt_donatello', 'Inventivo').update({"inventivo": True, "auto": "si"})

json.dump(e, open(P, 'w'), ensure_ascii=False, indent=1)
print('ok')
