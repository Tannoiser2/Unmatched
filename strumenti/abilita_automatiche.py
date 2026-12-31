#!/usr/bin/env python3
"""Rende automatiche le abilità degli eroi dell'espansione unmatchedtts che il motore sa eseguire.
Idempotente: si può rilanciare. Ogni abilità riceve "auto": "completa" oppure "parziale"
(parziale = una parte del testo non è ancora eseguita dal motore; il testo resta visibile).
uso: python3 strumenti/abilita_automatiche.py [contenuti/unmatchedtts/espansione.json]
"""
import json, sys

PATH = sys.argv[1] if len(sys.argv) > 1 else "contenuti/unmatchedtts/espansione.json"
EROE = {"io_tipo": "eroe"}


def fac(msg, fai):
    return {"op": "facoltativo", "msg": msg, "fai": fai}


# id breve -> {nome abilità: (auto, campi)}
A = {
    "the_genie": {"Potere infinito": ("completa", {"quando": "inizio_turno", "se": {"mano_min": 1},
        "fai": [fac("Scartare 1 carta per guadagnare 1 azione?", [{"op": "scarta", "n": 1, "modo": "scelta"}, {"op": "azione", "n": 1}])]})},
    "bloody_mary": {"Specchio": ("completa", {"quando": "inizio_turno", "se": {"mano_min": 3, "mano_max": 3}, "fai": [{"op": "azione", "n": 1}]})},
    "golden_bat": {"Il primo supereroe": ("completa", {"quando": "attacca", "se": {**EROE, "senza_manovra": True}, "fai": [{"op": "valore", "n": 2}]})},
    "annie_christmas": {"Collana di perle": ("completa", {"quando": "attacca", "se": {**EROE, "pv_meno_avv": True}, "fai": [{"op": "valore", "n": 2}]})},
    "luke_cage": {"Pelle impenetrabile": ("completa", {"quando": "passiva", "riduci_danno": 2, "fai": []})},
    "dracula": {"Sete di sangue": ("completa", {"quando": "inizio_turno", "se": {"nemico_adiacente": True},
        "fai": [fac("Infliggere 1 danno a un nemico adiacente e pescare 1 carta?", [{"op": "danno", "n": 1, "a": "scelta_nemico_adiacente"}, {"op": "pesca", "n": 1}])]})},
    "medusa": {"Sguardo": ("completa", {"quando": "inizio_turno", "se": {"nemico_zona": True},
        "fai": [fac("Infliggere 1 danno a un nemico nella tua zona?", [{"op": "danno", "n": 1, "a": "scelta_nemico_zona"}])]})},
    "chupacabra": {"La fame": ("completa", {"quando": "dopo_attacco", "fai": [fac("Pescare 1 carta?", [{"op": "pesca", "n": 1}])]})},
    "robin_hood": {"Tiro e fuga": ("completa", {"quando": "dopo_attacco",
        "fai": [fac("Muovere il combattente che ha attaccato fino a 2 spazi?", [{"op": "muovi", "n": 2, "a": "io"}])]})},
    "angel": {"Redenzione": ("completa", {"quando": "dopo_attacco", "se": {"combattimento_perso": True}, "fai": [{"op": "pesca", "n": 1}]})},
    "bigfoot": {"Solitario": ("completa", {"quando": "fine_turno", "se": {"nemico_zona": False}, "fai": [fac("Pescare 1 carta?", [{"op": "pesca", "n": 1}])]})},
    "t_rex": {"Combattente grande": ("parziale", {"quando": "fine_turno", "fai": [{"op": "pesca", "n": 1}]})},
    "squirrel_girl": {"Go Nuts!": ("completa", {"quando": "inizio_turno", "se": {"riserva_min": 1}, "fai": [{"op": "evoca", "n": 1, "dove": "adiacente"}]})},
    "sun_wukong": {"Evocazione di cloni": ("completa", {"quando": "inizio_turno", "se": {"riserva_min": 1},
        "fai": [fac("Subire 1 danno per evocare un Clone?", [{"op": "danno", "n": 1, "a": "io"}, {"op": "evoca", "n": 1, "dove": "adiacente"}])]})},
    "eredin": {"Re della Caccia Selvaggia": ("parziale", {"quando": ["attacca", "difende"], "se": {"gregari_max": 0}, "fai": [{"op": "valore", "n": 1}]})},
    "oda_nobunaga": {"Maestro stratega": ("completa", {"quando": ["attacca", "difende"], "se": {"eroe_stessa_zona": True}, "fai": [{"op": "valore", "n": 1}]})},
    "achilles": {"Patroclo": ("parziale", {"quando": ["attacca", "combattimento_vinto"], "se": {"gregari_max": 0}, "fai": []})},
    "muhammad_ali": {"Un bellissimo montante": ("completa", {"quando": "attacca", "se": {**EROE, "postura": "ape"}, "fai": [{"op": "valore", "n": 2}],
        "portata": 2, "postura": "farfalla",
        "extra": [{"quando": "dopo_attacco", "se": {"vinto": True}, "fai": [{"op": "postura", "a": "ciclo", "fra": ["farfalla", "ape"]}]}]})},
    "moon_knight": {"Identità": ("parziale", {"quando": "inizio_turno", "fai": [{"op": "muovi", "n": 2, "a": "io"}],
        "extra": [{"quando": "attacca", "se": {**EROE, "postura": "khonshu"}, "fai": [{"op": "valore", "n": 2}]},
                  {"quando": "difende", "se": {**EROE, "postura": "mr_knight"}, "fai": [{"op": "valore", "n": 1}]},
                  {"quando": "fine_turno", "fai": [{"op": "postura", "a": "ciclo", "fra": ["moon_knight", "khonshu", "mr_knight"]}]}]})},
    "black_panther": {"Tuta di vibranio": ("parziale", {"quando": "scatto", "fai": [{"op": "pesca", "n": 1}]})},
    "ms_marvel": {"Elastica": ("completa", {"quando": "inizio_turno", "portata": 2,
        "fai": [fac("Muovere Ms. Marvel di 1 spazio?", [{"op": "muovi", "n": 1, "a": "io"}])]})},
    "buffy": {"Passo da Cacciatrice": ("completa", {"quando": "passiva", "attraversa": True, "fai": []})},
    "dr_jekyll_mr_hyde": {"La doppia natura": ("parziale", {"quando": "inizio_turno",
        "fai": [fac("Trasformarsi (Jekyll / Hyde)?", [{"op": "postura", "a": "ciclo", "fra": ["jekyll", "hyde"]}])],
        "extra": [{"quando": "dopo_manovra", "se": {**EROE, "postura": "hyde"}, "fai": [{"op": "danno", "n": 1, "a": "io"}]}]})},
    "alice": {"Grande e piccola": ("parziale", {"quando": "attacca", "se": {**EROE, "postura": "grande"}, "fai": [{"op": "valore", "n": 2}],
        "extra": [{"quando": "difende", "se": {**EROE, "postura": "piccola"}, "fai": [{"op": "valore", "n": 1}]}]})},
    "dr_strange": {"Patto oscuro": ("completa", {"quando": "dopo_combattimento",
        "fai": [fac("Subire 1 danno: la carta giocata va in fondo al mazzo e pesca 1 carta?",
                    [{"op": "danno", "n": 1, "a": "io"}, {"op": "carta_in_fondo"}, {"op": "pesca", "n": 1}])]})},
    "beowulf": {"Furia": ("parziale", {"quando": "passiva", "ris_inizio": {"furia": 1}, "ris_su_danno": {"risorsa": "furia", "n": 1, "max": 3}, "fai": []})},
    "ghost_rider": {"Fuoco infernale": ("parziale", {"quando": "passiva", "ris_inizio": {"fuoco": 5}, "fai": []})},
    "nikola_tesla": {"Sovraccarico elettrico": ("parziale", {"quando": "fine_turno", "ris_inizio": {"bobine": 1},
        "fai": [{"op": "ris_guadagna", "risorsa": "bobine", "n": 1, "max": 2}],
        "extra": [{"quando": "inizio_turno", "se": {"ris_min": {"risorsa": "bobine", "n": 2}, "nemico_adiacente": True}, "fai": [{"op": "danno", "n": 1, "a": "nemici_adiacenti"}]}]})},
    "blackbeard": {"Da corsaro a pirata": ("parziale", {"quando": "inizio_turno", "ris_inizio": {"dobloni": 2},
        "ris_su_danno": {"risorsa": "dobloni", "n": -1, "max": 99},
        "se": {"ris_min": {"risorsa": "dobloni", "n": 1}},
        "fai": [{"op": "scegli_fx", "chiave": "dobl", "msg": "Pagare 1 doblone per ottenere 1 azione?", "opzionale": True,
                 "opzioni": [{"nome": "Paga 1 doblone: 1 azione", "costo": {"risorsa": "dobloni", "n": 1}, "fai": [{"op": "azione", "n": 1}]}]}]})},
    "spike": {"Ombre": ("completa", {"quando": "inizio_turno",
        "fai": [fac("Piazzare un segnalino Ombra accanto a Spike o a Drusilla?", [{"op": "segnalino_metti", "tipo": "ombra", "dove": "scelta_adiacenti_io_o_alleato"}])]})},
    "invisible_man": {"Nebbia": ("completa", {"quando": "difende", "se": {**EROE, "su_segnalino": {"tipo": "nebbia", "chi": "io"}},
        "segn_inizio": {"tipo": "nebbia", "n": 3}, "salto_segnalini": "nebbia", "fai": [{"op": "valore", "n": 1}]})},
    "dr_sattler": {"Intuizione": ("parziale", {"quando": "dopo_manovra", "ris_inizio": {"intuizione": 5},
        "fai": [{"op": "segnalino_metti", "tipo": "intuizione", "dove": "io", "riserva": "intuizione"}]})},
    "mothman": {"L'araldo della sciagura": ("parziale", {"quando": "inizio_turno", "se": {"segn_rango": {"tipo": "sciagura", "min": 1, "max": 99}},
        "fai": [fac("Muovere Mothman di 1 spazio?", [{"op": "muovi", "n": 1, "a": "io"}])],
        "extra": [{"quando": "attacca", "se": {**EROE, "segn_rango": {"tipo": "sciagura", "min": 5, "max": 99}}, "fai": [{"op": "valore", "n": 2}]},
                  {"quando": "dopo_attacco", "se": {**EROE, "segn_rango": {"tipo": "sciagura", "min": 7, "max": 99}},
                   "fai": [fac("Piazzare un segnalino Sciagura in uno spazio della zona di Mothman?", [{"op": "segnalino_metti", "tipo": "sciagura", "dove": "scelta_zona_io"}])]}]})},
    "black_widow": {"Missione pronta": ("completa", {"quando": "passiva", "mano_inizio_carta": "_14", "fai": []})},
    "harry_houdini": {"Grande fuga": ("parziale", {"quando": "scatto", "se": EROE,
        "fai": [fac("Piazzare Houdini in qualsiasi spazio?", [{"op": "piazza", "a": "io", "dove": "ovunque"}])]})},
    "cloak_dagger": {"Umbra e Rifrazione": ("parziale", {"quando": "dopo_attacco", "se": {**EROE, "danno_min": 2},
        "fai": [{"op": "scarta", "n": 1, "chi": "avv", "modo": "scelta"}, {"op": "azione", "n": 1}]})},
    "yennenga": {"Scudo di frecce": ("completa", {"quando": "passiva", "scudo_gregari": True, "fai": []})},
    "willow": {"Dark Willow": ("parziale", {"quando": "fine_turno", "postura_su_danno": "dark_willow",
        "se": {**EROE, "postura": "dark_willow", "alleato_adiacente": True}, "fai": [{"op": "postura", "nome": "willow"}]})},
    "martian_invader": {"Ondate d'invasione": ("parziale", {"quando": "dopo_attacco", "se": {**EROE, "danno_min": 2},
        "ris_inizio": {"in_giallo": 1, "in_verde": 1, "in_blu": 1, "in_arancio": 1, "giallo": 0, "verde": 0, "blu": 0, "arancio": 0},
        "fai": [{"op": "evoca", "n": 2, "dove": "zona"},
          {"op": "scegli_fx", "chiave": "ondata", "msg": "Quale segnalino invasione attivare?", "opzionale": False, "opzioni": [
          {"nome": "Attiva il segnalino Giallo", "costo": {"risorsa": "in_giallo", "n": 1}, "fai": [{"op": "ris_imposta", "risorsa": "giallo", "n": 1}]},
          {"nome": "Attiva il segnalino Verde", "costo": {"risorsa": "in_verde", "n": 1}, "fai": [{"op": "ris_imposta", "risorsa": "verde", "n": 1}]},
          {"nome": "Attiva il segnalino Blu", "costo": {"risorsa": "in_blu", "n": 1}, "fai": [{"op": "ris_imposta", "risorsa": "blu", "n": 1}]},
          {"nome": "Attiva il segnalino Arancio", "costo": {"risorsa": "in_arancio", "n": 1}, "fai": [{"op": "ris_imposta", "risorsa": "arancio", "n": 1}]}]}]})},
    "sinbad": {"Viaggi": ("completa", {"quando": "passiva", "mov_per_carte": {"dove": "scarti", "gruppo": "VOYAGE"}, "fai": []})},
    "loki": {"Dispettoso": ("parziale", {"quando": "passiva", "mov_per_carte": {"dove": "mani_avv", "nome_inizia": "Tranello"}, "fai": []})},
    "geralt_of_rivia": {"Sempre preparato": ("completa", {"quando": "passiva", "fai": []})},
    "king_arthur": {"Scatto del re": ("parziale", {"quando": "attacca", "se": EROE, "fai": [{"op": "potenzia_attacco"}]})},
    "daredevil": {"Senso radar": ("parziale", {"quando": "passiva", "fai": [], "scatto_cieco": True})},
    "little_red": {"Cestino": ("completa", {"quando": "passiva", "fai": []})},
    "spider_man": {"Senso di ragno": ("completa", {"quando": "passiva", "fai": []})},
    "raptors": {"Branco": ("completa", {"quando": "attacca", "fai": [{"op": "valore", "n": 1, "per": "alleati_adiacenti"}]})},
    "sherlock_holmes": {"Mente imbattibile": ("parziale", {"quando": "passiva", "immune_annulla": True, "fai": []})},
    "wyatt_earp": {"Resa dei conti": ("completa", {"quando": "dopo_attacco", "se": {"vinto": True},
        "fai": [{"op": "scegli_fx", "chiave": "resa_dei_conti", "opzioni": [
            {"nome": "Pesca 1 carta", "fai": [{"op": "pesca", "n": 1}]},
            {"nome": "1 azione gratuita", "fai": [{"op": "azione", "n": 1}]},
            {"nome": "Muovi di 1 spazio", "fai": [{"op": "muovi", "n": 1, "a": "io"}]}]}]})},
    "she_hulk": {"Lancia qualcosa": ("completa", {"quando": "inizio_turno", "se": {"mano_min": 1, "nemico_zona": True}, "fai": [{"op": "lancia"}]})},
    "winter_soldier": {"Lavaggio del cervello": ("completa", {"quando": "passiva", "immune_annulla": True, "fai": []})},
}
# Achille ha due effetti diversi in due momenti: si spezzano in due abilità tecniche
ACHILLE = [
    {"quando": "attacca", "se": {**EROE, "gregari_max": 0}, "fai": [{"op": "valore", "n": 2}]},
    {"quando": "combattimento_vinto", "se": {**EROE, "gregari_max": 0}, "fai": [{"op": "pesca", "n": 1}]},
]
RISERVA = {"sun_wukong": "Cloni"}
POSTURA_INIZIALE = {"muhammad_ali": "farfalla", "moon_knight": "moon_knight", "dr_jekyll_mr_hyde": "jekyll", "willow": "willow", "alice": "grande"}

d = json.load(open(PATH, encoding="utf-8"))
fatte = {"completa": [], "parziale": []}
for k, c in d["combattenti"].items():
    key = k.replace("unmatchedt_", "")
    if key not in A:
        continue
    for ab in c["abilita"]:
        if ab["nome"] not in A[key]:
            continue
        auto, campi = A[key][ab["nome"]]
        for x in ("se", "riduci_danno", "immune_annulla", "extra", "portata", "postura", "attraversa", "ris_inizio", "ris_su_danno", "segn_inizio", "salto_segnalini", "mano_inizio_carta", "scudo_gregari", "postura_su_danno", "mov_per_carte", "scatto_cieco"):
            ab.pop(x, None)
        ab.update(campi)
        ab["auto"] = auto
        if key == "achilles":
            ab["quando"] = "attacca"
            ab["se"] = ACHILLE[0]["se"]
            ab["fai"] = ACHILLE[0]["fai"]
            ab["extra"] = [ACHILLE[1]]
        fatte[auto].append(key)
    if key == "spider_man":
        c["eroe"]["rivela_attacco"] = True
    if key in POSTURA_INIZIALE:
        c["postura_iniziale"] = POSTURA_INIZIALE[key]
    if key in RISERVA:
        for g in c["gregari"]:
            if g["nome"] == RISERVA[key]:
                g["riserva"] = True
json.dump(d, open(PATH, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("complete:", len(fatte["completa"]), " parziali:", len(fatte["parziale"]))
print("parziali:", ", ".join(fatte["parziale"]))
