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

OM, IN, SC = "ombra", "intuizione", "sciagura"
def su(t, chi, assente=False):
    d = {"tipo": t, "chi": chi}
    if assente: d["assente"] = True
    return {"su_segnalino": d}
FX.update({
 "spike_00": [{"quando": "durante", "op": "imposta", "n": 5, "se": su(OM, "uno")}],
 "spike_02": [{"quando": "dopo", "op": "danno", "n": 1, "a": "avv"}, {"quando": "dopo", "op": "danno", "n": 1, "a": "avv", "per": "segn_adiacenti_avv", "tipo": OM}],
 "spike_03": [{"quando": "durante", "op": "potenzia_attacco", "se": su(OM, "uno")}],
 "spike_04": [{"quando": "dopo", "op": "pesca", "n": 1}, {"quando": "dopo", "op": "pesca", "n": 2, "se": su(OM, "avv")}],
 "spike_10": [{"quando": "gioco", "op": "pesca", "n": 2}, {"quando": "gioco", "op": "segnalino_metti", "tipo": OM, "dove": "io_e_adiacenti"}],
 "dr_sattler_00": [{"quando": "durante", "op": "valore", "n": 1, "per": "segnalini", "tipo": IN}, {"quando": "durante", "op": "segnalino_togli_tutti", "tipo": IN}],
 "dr_sattler_02": [{"quando": "dopo", "op": "facoltativo", "msg": "Piazzare il tuo combattente su uno spazio con un segnalino Intuizione?", "fai": [{"op": "piazza", "a": "io", "dove": "segn:" + IN}]}],
 "dr_sattler_03": [{"quando": "subito", "op": "pesca", "n": 1}, {"quando": "subito", "op": "cura", "n": 1, "per": "segnalini", "tipo": IN, "a": "io"}, {"quando": "subito", "op": "segnalino_togli_tutti", "tipo": IN}],
 "dr_sattler_04": [{"quando": "dopo", "op": "danno", "n": 2, "a": "nemici_segn:" + IN}],
 "dr_sattler_07": [{"quando": "dopo", "op": "segnalino_metti", "tipo": IN, "dove": "scelta_qualsiasi", "riserva": IN}],
 "dr_sattler_13": [{"quando": "gioco", "op": "pesca", "n": 2}, {"quando": "gioco", "op": "segnalino_metti", "tipo": IN, "dove": "alleato_gregario", "riserva": IN}, {"quando": "gioco", "op": "azione", "n": 1}],
 "mothman_00": [{"quando": "subito", "op": "azzera_avv", "se": {"val_avv_min": 4}}, {"quando": "dopo", "op": "segnalino_metti", "tipo": SC, "dove": "scelta_zona_io"}],
 "mothman_01": [{"quando": "durante", "op": "imposta", "n": 5, "se": su(SC, "avv")}],
 "mothman_06": [{"quando": "dopo", "op": "facoltativo", "msg": "Piazzare l'avversario su uno spazio con un segnalino Sciagura?", "fai": [{"op": "piazza", "a": "avv", "dove": "segn:" + SC}]}],
 "mothman_07": [{"quando": "dopo", "op": "danno", "n": 1, "a": "scelta_nemico_adiacente", "se": su(SC, "io", True)},
                {"quando": "dopo", "op": "danno", "n": 1, "a": "nemici_adiacenti", "se": su(SC, "io")}],
 "mothman_08": [{"quando": "dopo", "op": "scarta", "n": 1, "chi": "avv", "modo": "scelta", "se": su(SC, "io", True)},
                {"quando": "dopo", "op": "scarta", "n": 1, "chi": "avv", "modo": "caso", "se": su(SC, "io")}],
})

FX.update({
 "geralt_of_rivia_00": [{"quando": "subito", "op": "pesca", "n": 1}, {"quando": "subito", "op": "muovi", "n": 3, "a": "io"}],
 "geralt_of_rivia_02": [{"quando": "dopo", "op": "azione", "n": 1}, {"quando": "dopo", "op": "azione", "n": 1, "se": {"avv_pv_min": 8}}],
 "geralt_of_rivia_06": [{"quando": "dopo", "op": "muovi", "n": 2, "a": "io"}],
 "geralt_of_rivia_07": [{"quando": "dopo", "op": "danno", "n": 1, "a": "scelta_nemico_adiacente"}],
 "geralt_of_rivia_09": [opz("dopo", "ge9", "Pescare 1 carta (valore stampato 2)?", [{"nome": "Pesca 1", "fai": [{"op": "pesca", "n": 1}]}]) | {"se": {"val_avv_is": 2}},
                        {"quando": "dopo", "op": "danno", "n": 1, "a": "avv", "se": {"val_avv_is": 3}},
                        {"quando": "dopo", "op": "scarta", "n": 1, "chi": "avv", "modo": "scelta", "se": {"val_avv_is": 4}}],
 "geralt_of_rivia_11": [{"quando": "dopo", "op": "danno", "n": 2, "a": "avv"}],
 "pandora_00": [{"quando": "subito", "op": "annulla"}],
 "pandora_01": [{"quando": "dopo", "op": "danno", "n": 2, "a": "avv", "se": {"vinto": True}}],
 "pandora_03": [{"quando": "gioco", "op": "piazza", "a": "io", "dove": "ovunque"}, {"quando": "gioco", "op": "azione", "n": 1}],
 "pandora_04": [{"quando": "subito", "op": "annulla"}],
 "pandora_05": [{"quando": "dopo", "op": "scarta", "n": 1, "chi": "avv", "modo": "scelta"}],
 "pandora_09": [{"quando": "dopo", "op": "danno", "n": 1, "a": "nemici_adiacenti"}],
 "pandora_10": [{"quando": "dopo", "op": "muovi", "n": 5, "a": "io"}],
})

def D(op, **k): return dict({"quando": "dopo", "op": op}, **k)
def Du(op, **k): return dict({"quando": "durante", "op": op}, **k)
def Su(op, **k): return dict({"quando": "subito", "op": op}, **k)
def Gi(op, **k): return dict({"quando": "gioco", "op": op}, **k)
FX.update({
 "chupacabra_00": [Du("potenzia_attacco", se={"vinto_turno": True})],
 "chupacabra_01": [D("danno", n=1, a="scelta_nemico_adiacente"), D("danno", n=1, a="scelta_nemico_adiacente"), D("cura", n=1, a="io")],
 "chupacabra_02": [Gi("muovi", n=4, a="io"), Gi("azione", n=1)],
 "chupacabra_03": [Du("valore", n=2, per="val_avv")],
 "chupacabra_04": [Du("da_boost", fonte="mano_avv_caso", effetto="valore")],
 "chupacabra_05": [D("cura", n=1, a="io"), D("cura", n=1, a="io", se={"vinto": True})],
 "chupacabra_06": [D("azione", n=1, se={"pv_max": 7}), D("cura", n=1, a="io", se={"pv_max": 7})],
 "chupacabra_07": [Su("annulla")],
 "chupacabra_09": [Du("imposta", n=5, se={"pv_max": 7})],
 "chupacabra_10": [Gi("scarta", n=1, chi="avv", modo="scelta")],
 "yennenga_03": [D("danno", n=2, a="avv", se={"adiacente": True})],
 "yennenga_05": [D("muovi", n=5, a="io")],
 "yennenga_06": [D("muovi", n=4, a="avv"), D("scarta", n=1, chi="avv", modo="scelta")],
 "yennenga_10": [Gi("muovi", n=2, a="io"), Gi("cura", n=1, a="io"), Gi("pesca", n=1)],
 "yennenga_11": [Gi("azione", n=2)],
 "sun_wukong_00": [Du("valore", n=1, per="alleati_adiacenti")],
 "sun_wukong_09": [D("danno", n=1, a="nemici_adiacenti")],
 "sun_wukong_10": [Gi("pesca", n=1), Gi("pesca", n=1, chi="avv")],
 "sun_wukong_11": [Gi("cura", n=1, a="io")],
 "invisible_man_00": [Su("annulla")],
 "invisible_man_02": [Du("imposta", n=5, se=su("nebbia", "io"))],
 "invisible_man_06": [D("pesca", n=1)],
 "invisible_man_10": [Gi("danno", n=2, a="scelta_nemico", se=su("nebbia", "io"))],
 "invisible_man_12": [Gi("danno", n=1, a="scelta_nemico_adiacente", se=su("nebbia", "io", True)), Gi("danno", n=3, a="scelta_nemico_adiacente", se=su("nebbia", "io"))],
 "invisible_man_13": [Gi("azione", n=1)],
 "blackbeard_02": [D("cura", n=2, a="io", se={"nemico_adiacente": True})],
 "blackbeard_06": [D("muovi", n=2, a="io"), D("danno", n=1, a="nemici_adiacenti")],
 "blackbeard_07": [Du("potenzia_attacco"), D("pesca", n=1, se={"vinto": True})],
 "blackbeard_08": [D("evoca", n=1, dove="adiacente")],
 "loki_01": [D("cura", n=3, a="io")],
 "loki_04": [Gi("pesca", n=1), D("danno", n=2, a="io")],
 "loki_06": [D("pesca", n=1)],
})

FL = {"avv_accerchiato": True}
FX.update({
 "pandora_11": [Du("azzera_avv")],
 "sun_wukong_02": [Su("azzera_avv")],
 "oda_nobunaga_00": [Gi("danno", n=2, a="scelta_nemico_accerchiato:2")],
 "oda_nobunaga_02": [D("danno", n=1, a="avv")],
 "oda_nobunaga_04": [D("cura", n=2, a="io", se=FL)],
 "oda_nobunaga_07": [Du("imposta", n=5, se=FL)],
 "oda_nobunaga_08": [Du("azzera_avv", se=FL)],
 "oda_nobunaga_09": [Su("annulla", se=FL), D("muovi", n=2, a="io")],
 "oda_nobunaga_10": [D("pesca", n=1, per="danno")],
 "ciri_00": [Gi("cura", n=2, a="io")],
 "eredin_01": [Gi("pesca", n=1), Gi("azione", n=1)],
 "annie_christmas_05": [D("cura", n=1, a="io", se={"alleato_adiacente": True})],
 "annie_christmas_09": [D("danno", n=1, a="avv"), D("danno", n=1, a="avv", se={"vinto": True})],
 "annie_christmas_11": [Gi("azione", n=1)],
 "she_hulk_02": [D("scarta", n=2, chi="avv", modo="caso", se={"danno_min": 2})],
 "she_hulk_03": [Du("da_boost", fonte="mazzo_avv_scarta", effetto="valore", mult=2)],
 "she_hulk_04": [D("pesca", n=1, per="danno")],
 "she_hulk_05": [Su("annulla")],
 "she_hulk_08": [D("danno", n=1, a="nemici_adiacenti", se={"vinto": True})],
 "she_hulk_10": [Gi("pesca", n=1), Gi("azione", n=1)],
 "dr_strange_01": [D("azione", n=1, se={"vinto": True})],
 "dr_strange_02": [D("cura", n=1, a="io", per="danno", se={"vinto": True})],
 "dr_strange_05": [Du("azzera_avv", se={"adiacente": True})],
})

M4 = {"mano_min": 4}
FX.update({
 "winter_soldier_10": [Gi("azione", n=1)],
 "ms_marvel_03": [D("piazza", a="io", dove="zona")],
 "ms_marvel_04": [D("pesca", n=1), D("danno", n=1, a="scelta_nemico_adiacente", se=M4)],
 "ms_marvel_09": [Gi("pesca", n=2)],
 "ms_marvel_10": [Gi("cura", n=2, a="io"), Gi("azione", n=1, se=M4)],
 "the_genie_02": [D("piazza", a="io", dove="ovunque"), D("danno", n=1, a="nemici_adiacenti")],
 "the_genie_03": [D("danno", n=1, a="scelta_nemico_adiacente", se={"combattimento_perso": True})],
 "the_genie_09": [D("danno", n=1, a="scelta_nemico_adiacente")],
 "the_genie_11": [Gi("azione", n=1), opz("gioco", "gn11", "Scegli un effetto.", [{"nome": "Pesca 5 carte", "fai": [{"op": "pesca", "n": 5}]},
                                                                           {"nome": "Ogni avversario scarta 2 carte", "fai": [{"op": "scarta", "n": 2, "chi": "avv", "modo": "scelta"}]}], False)],
 "t_rex_00": [D("danno", n=3, a="avv"), D("danno", n=3, a="io")],
 "t_rex_01": [D("pesca", n=1, se={"vinto": True}), D("azione", n=1, se={"vinto": True}), D("danno", n=2, a="io", se={"vinto": True})],
 "t_rex_02": [Du("azzera_avv"), D("danno", n=2, a="io")],
 "t_rex_05": [D("danno", n=1, a="nemici_zona", se={"vinto": True})],
 "t_rex_08": [Gi("muovi", n=1, a="io"), Gi("pesca", n=1), Gi("azione", n=1)],
 "t_rex_10": [Gi("piazza", a="io", dove="zona"), Gi("scarta", n=1, chi="avv", modo="caso", se={"nemico_adiacente": True})],
 "bloody_mary_04": [Du("valore", n=1, per="val_avv")],
 "bloody_mary_12": [Gi("muovi", n=1, a="io"), Gi("pesca", n=1)],
 "achilles_00": [D("danno", n=2, a="avv"), D("danno", n=2, a="io")],
 "achilles_03": [D("azione", n=1, se={"gregari_min": 1})],
 "achilles_08": [D("danno", n=1, a="nemici_adiacenti")],
 "achilles_11": [Gi("danno", n=2, a="scelta_nemico_zona")],
 "little_red_03": [D("danno", n=1, per="val_avv", a="avv")],
 "little_red_05": [Su("annulla"), Du("azzera_avv")],
 "little_red_09": [Gi("piazza", a="io", dove="ovunque"), Gi("azione", n=1), Gi("danno", n=2, a="nemici_zona"), Gi("pesca", n=3)],
 "little_red_10": [Gi("muovi", n=3, a="io"), Gi("azione", n=1)],
 "dracula_07": [D("muovi", n=3, a="io")],
 "dracula_10": [Gi("piazza", a="io", dove="ovunque"), Gi("azione", n=1)],
 "dracula_11": [Gi("danno", n=1, a="nemici_adiacenti"), Gi("cura", n=1, a="io")],
 "dracula_12": [Gi("cura", n=2, a="io")],
})

def AT(c): return {"ris_min": {"risorsa": c, "n": 1}}
FX.update({
 "martian_invader_01": [D("evoca", n=2, dove="zona", se=AT("giallo"))],
 "martian_invader_02": [D("pesca", n=2), opz("dopo", "mi2", "Piazzare l'Invasore in qualsiasi spazio?", [{"nome": "Piazza", "fai": [{"op": "piazza", "a": "io", "dove": "ovunque"}]}]) | {"se": AT("blu")}],
 "martian_invader_03": [D("cura", n=2, a="io", se=AT("blu"))],
 "martian_invader_04": [Su("annulla", se=AT("blu"))],
 "martian_invader_05": [D("muovi", n=5, a="io")],
 "martian_invader_06": [opz("gioco", "mi6", "Scegli un effetto.", [{"nome": "2 danni a un nemico nella zona", "fai": [{"op": "danno", "n": 2, "a": "scelta_nemico_zona"}]},
                                                               {"nome": "1 danno a ogni nemico nella zona", "fai": [{"op": "danno", "n": 1, "a": "nemici_zona"}]}], False)],
 "martian_invader_07": [Du("da_boost", fonte="mano_avv_caso", effetto="valore", se=AT("verde"))],
 "martian_invader_09": [Gi("pesca", n=1)],
 "martian_invader_10": [D("pesca", n=1)],
 "martian_invader_11": [D("guarda_mano", se=dict(AT("verde"), vinto=True))],
 "black_widow_06": [Du("annulla")],
 "wyatt_earp_04": [D("pesca", n=1)],
 "wyatt_earp_11": [Gi("pesca", n=2)],
 "muhammad_ali_00": [D("azione", n=2, se={"mosso_turno": True})],
 "muhammad_ali_04": [Du("imposta", n=5, se={"mosso_turno": True})],
 "muhammad_ali_11": [Gi("cura", n=1, a="io"), Gi("pesca", n=2), Gi("scarta", n=1, chi="avv", modo="caso", se={"vinto_turno": True})],
 "dr_jekyll_mr_hyde_03": [D("pesca", n=1, per="danno")],
 "dr_jekyll_mr_hyde_05": [D("cura", n=2, a="io", se={"vinto": True})],
 "dr_jekyll_mr_hyde_06": [D("muovi", n=2, a="io"), D("postura", nome="hyde")],
 "dr_jekyll_mr_hyde_04": [D("postura", nome="jekyll")],
 "dr_jekyll_mr_hyde_12": [Gi("cura", n=2, a="io"), Gi("pesca", n=1)],
 "willow_06": [D("recupera", modo="caso", se={"vinto": True})],
 "willow_11": [Gi("pesca", n=2)],
 "sherlock_holmes_04": [D("danno", n=2, a="avv", se={"adiacente": True})],
 "sherlock_holmes_07": [D("pesca", n=1, chi="avv", se={"vinto": True}), D("pesca", n=2, se={"combattimento_perso": True})],
 "sherlock_holmes_10": [Gi("scarta", n=1, chi="avv", modo="scelta")],
 "sherlock_holmes_12": [Gi("cura", n=1, a="io"), Gi("pesca", n=1)],
})

FX.update({
 "harry_houdini_04": [D("muovi", n=1, a="io"), D("pesca", n=1), D("azione", n=1)],
 "harry_houdini_05": [D("piazza", a="io", dove="ovunque", se={"vinto": True})],
 "harry_houdini_07": [D("muovi", n=3, a="io")],
 "harry_houdini_11": [Gi("pesca", n=2), Gi("azione", n=1)],
 "harry_houdini_12": [Gi("pesca", n=2)],
 "elektra_06": [Su("annulla")],
 "elektra_08": [D("piazza", a="io", dove="ovunque")],
 "elektra_09": [Gi("guarda_mano"), Gi("azione", n=1)],
 "dr_jill_trent_04": [opz("dopo", "jt4", "Scegli un effetto.", [{"nome": "Recupera 1 salute", "fai": [{"op": "cura", "n": 1, "a": "io"}]},
                                                             {"nome": "Muovi di 1 spazio", "fai": [{"op": "muovi", "n": 1, "a": "io"}]},
                                                             {"nome": "Pesca 1 carta", "fai": [{"op": "pesca", "n": 1}]}], False)],
 "dr_jill_trent_11": [D("scarta", n=1, chi="avv", modo="scelta"), D("scarta", n=1, chi="avv", modo="scelta", se={"vinto": True})],
 "dr_jill_trent_12": [Gi("pesca", n=1)],
 "cloak_dagger_00": [D("danno", n=1, a="io", per="danno", se={"vinto": True})],
 "cloak_dagger_01": [D("piazza", a="avv", dove="ovunque"), D("scarta", n=1, chi="avv", modo="scelta")],
 "cloak_dagger_11": [Gi("pesca", n=2)],
 "daredevil_02": [D("danno", n=2, a="scelta_nemico_adiacente", se={"combattimento_perso": True})],
 "luke_cage_06": [D("danno", n=1, per="danno", a="avv", se={"combattimento_perso": True})],
 "luke_cage_08": [Su("annulla")],
 "luke_cage_12": [Gi("azione", n=1)],
 "raptors_10": [Gi("azione", n=1)],
 "robin_hood_01": [D("pesca", n=1, per="danno")],
 "robin_hood_03": [Su("annulla")],
 "robin_hood_05": [D("pesca", n=1)],
 "robin_hood_06": [D("pesca", n=1, se={"adiacente": True})],
 "robin_hood_10": [Gi("pesca", n=1)],
 "king_arthur_12": [Gi("pesca", n=2)],
 "king_arthur_14": [Gi("muovi", n=3, a="io")],
 "moon_knight_03": [opz("dopo", "mk3", "Pescare 2 carte e subire 2 danni?", [{"nome": "Pesca 2, subisci 2", "fai": [{"op": "pesca", "n": 2}, {"op": "danno", "n": 2, "a": "io"}]}])],
 "moon_knight_05": [D("muovi", n=4, a="avv", se={"vinto": True})],
 "moon_knight_10": [Gi("cura", n=2, a="io"), Gi("azione", n=1, se={"mosso_turno": True})],
 "black_panther_04": [D("cura", n=1, a="io")],
})

# ── Cappuccetto Rosso: cestino (regolamento Little Red vs Beowulf) ──
PE, CO, BE = "pelle", "coltello", "belladonna"
def ces(x): return {"cestino": x}
SIMB = {"little_red_00": BE, "little_red_01": CO, "little_red_03": PE, "little_red_04": PE, "little_red_05": BE,
        "little_red_06": "jolly", "little_red_07": CO, "little_red_08": CO, "little_red_11": PE}
FX.update({
 "little_red_00": [opz("dopo", "lr0", "Scegli un effetto.", [
        {"nome": "Riprendi questa carta in mano", "fai": [{"op": "riprendi_carta", "che": "questa"}]},
        {"nome": "Riprendi la carta in cima agli scarti", "se": ces(BE), "fai": [{"op": "riprendi_carta", "che": "cima_scarti"}]}])],
 "little_red_02": [Du("imposta", n=6, se={"gregario_adiacente_avv": True})],
 "little_red_03": [D("danno", n=1, per="val_avv", a="avv", se=ces(PE))],
 "little_red_04": [D("pesca", n=2, se=ces(PE))],
 "little_red_05": [Su("annulla"), Du("azzera_avv", se=ces(BE))],
 "little_red_08": [D("danno", n=3, a="avv", se=ces(CO))],
 "little_red_09": [opz("gioco", "lr9", "Scegli un effetto (secondo l'oggetto nel cestino).", [
        {"nome": "Pelle: piazza Cappuccetto Rosso ovunque, 1 azione", "se": ces(PE), "fai": [{"op": "piazza", "a": "io", "dove": "ovunque"}, {"op": "azione", "n": 1}]},
        {"nome": "Coltello: 2 danni ai nemici nella zona", "se": ces(CO), "fai": [{"op": "danno", "n": 2, "a": "nemici_zona"}]},
        {"nome": "Belladonna: pesca 3 carte", "se": ces(BE), "fai": [{"op": "pesca", "n": 3}]}], False)],
 "little_red_11": [opz("gioco", "lr11", "Scegli un effetto.", [
        {"nome": "Cappuccetto Rosso recupera 2 salute", "fai": [{"op": "cura", "n": 2, "a": "io"}]},
        {"nome": "Pelle: recupera 4 salute", "se": ces(PE), "fai": [{"op": "cura", "n": 4, "a": "io"}]}], False)],
})
FX["little_red_07"] = None  # esistente: si aggiunge la condizione dopo

if __name__ == "__main__":
    path = next((a for a in sys.argv[1:] if not a.startswith("--")), "contenuti/unmatchedtts/espansione.json")
    d = json.load(open(path, encoding="utf-8"))
    n = 0
    for k, fx in FX.items():
        nome, _, num = k.rpartition("_")
        mz = d["combattenti"].get("unmatchedt_" + nome, {}).get("mazzo", [])
        cid = next((x["c"] for x in mz if x["c"].endswith("_" + num)), None)
        c = d["carte"].get(cid) if cid else (d["carte"].get("unmatchedt_en_" + k) or d["carte"].get("unmatchedt_it_" + k))
        if c is None: print("manca", k); continue
        if fx is None: continue
        c["fx"] = json.loads(json.dumps(fx)); c["solo_valori"] = False; c["effetti_a_mano"] = True; n += 1
    for k, sy in SIMB.items():
        nome, _, num = k.rpartition("_")
        mz = d["combattenti"].get("unmatchedt_" + nome, {}).get("mazzo", [])
        cid = next((x["c"] for x in mz if x["c"].endswith("_" + num)), None)
        if cid: d["carte"][cid]["simb"] = sy
    for num, sy in (("01", CO),):
        d["carte"]["unmatchedt_en_little_red_" + num]["difesa_se"] = sy
    # Pietre nella pancia (07): l'effetto vale solo con il coltello nel cestino
    c7 = d["carte"]["unmatchedt_en_little_red_07"]
    for e in c7.get("fx", []):
        e["se"] = ces(CO)
    json.dump(d, open(path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("carte con effetti scritti a mano:", n)
