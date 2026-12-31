#!/usr/bin/env python3
"""Eroi i cui cartoncini sono nel modulo TTS «Unmatched TH» (cartoncini in contenuti/unmatchedtts/eroi_th/).
Corregge punti vita, gregari e abilità. Idempotente. uso: python3 strumenti/eroi_modulo_th.py"""
import json, sys
PATH = "contenuti/unmatchedtts/espansione.json"
def fac(msg, fai): return {"op": "facoltativo", "msg": msg, "fai": fai}
EROE = {"io_tipo": "eroe"}
E = {
 "bruce_lee": {"mov": 3, "eroe": {"nome": "Bruce Lee", "pv": 14}, "gregari": [],
   "abilita": [{"nome": "Agile come il vento", "quando": "fine_turno", "fai": [fac("Muovere Bruce Lee di 1 spazio?", [{"op": "muovi", "n": 1, "a": "io"}])],
                "testo": "Alla fine del tuo turno puoi muovere Bruce Lee di 1 spazio.", "auto": "completa"}]},
 "bullseye": {"mov": 2, "eroe": {"nome": "Bullseye", "pv": 14, "distanza": True}, "gregari": [],
   "abilita": [{"nome": "Mira infallibile", "quando": "passiva", "fai": [], "portata": 5,
                "testo": "Bullseye può attaccare da un massimo di 5 spazi di distanza (ignorando le zone).", "auto": "completa"}]},
 "leonardo": {"mov": 2, "eroe": {"nome": "Leonardo", "pv": 16}, "gregari": [{"nome": "Splinter", "pv": 9, "n": 1}],
   "abilita": [{"nome": "Tattica di squadra", "quando": "inizio_turno", "fai": [fac("Muovere un tuo combattente di 1 spazio?", [{"op": "muovi", "n": 1, "a": "scelta_alleato"}])],
                "testo": "All'inizio del tuo turno puoi muovere un qualsiasi combattente di 1 spazio.", "auto": "completa"}]},
 "philippa": {"mov": 2, "eroe": {"nome": "Philippa", "pv": 12, "distanza": True}, "gregari": [{"nome": "Dijkstra", "pv": 6, "n": 1}],
   "abilita": [{"nome": "Due passi avanti", "quando": "fine_turno", "fai": [fac("Pescare fino ad avere 4 carte in mano?", [{"op": "pesca", "fino_a": 4}])],
                "testo": "Alla fine del tuo turno puoi pescare finché hai 4 carte in mano.", "auto": "completa"}]},
 "tomoe_gozen": {"mov": 2, "eroe": {"nome": "Tomoe Gozen", "pv": 14, "distanza": True}, "gregari": [],
   "abilita": [{"nome": "Attacco d'opportunità", "quando": "passiva", "fai": [], "opportunita": True,
                "testo": "Quando un eroe avversario lascia la zona di Tomoe Gozen, infliggigli 1 danno.", "auto": "completa"}]},
 "hamlet": {"mov": 2, "eroe": {"nome": "Hamlet", "pv": 15}, "gregari": [{"nome": "Rosencrantz & Guildenstern", "pv": 6, "n": 1}],
   "abilita": [
     {"nome": "La questione", "quando": "inizio_turno", "fai": [{"op": "scegli_fx", "chiave": "amleto", "msg": "Essere o non essere?", "opzionale": False, "opzioni": [
         {"nome": "Essere", "fai": [{"op": "postura", "nome": "essere"}]},
         {"nome": "Non essere (2 danni a un tuo combattente)", "fai": [{"op": "danno", "n": 2, "a": "scelta_alleato"}, {"op": "postura", "nome": "non_essere"}]}]}],
      "pesca_extra_manovra": "essere",
      "testo": "All'inizio del tuo turno scegli ESSERE o NON ESSERE. Se scegli NON ESSERE infliggi 2 danni a un tuo combattente. ESSERE: quando fai manovra pesca 1 carta in più. NON ESSERE: +2 al valore degli attacchi di Hamlet.", "auto": "completa"},
     {"nome": "Non essere", "quando": "attacca", "se": {**EROE, "postura": "non_essere"}, "fai": [{"op": "valore", "n": 2}], "testo": "(parte di «La questione»)", "auto": "completa"}]},
 "william_shakespeare": {"mov": 2, "eroe": {"nome": "William Shakespeare", "pv": 13}, "gregari": [{"nome": "Attori", "pv": 1, "n": 3}],
   "abilita": [{"nome": "Pentametro giambico", "quando": "passiva", "fai": [],
                "testo": "Dopo che attacchi o difendi, aggiungi la tua carta al tuo verso. Quando il verso ha 10 o più sillabe, scartalo; se sono esattamente 10, risolvi l'effetto di completamento dell'ultima carta."}]},
 "the_wayward_sisters": {"mov": 2, "eroe": {"nome": "The Wayward Sisters", "pv": 14}, "gregari": [],
   "abilita": [{"nome": "Brodo ribollente", "quando": "passiva", "fai": [],
                "testo": "Le tue carte vanno nel calderone invece che negli scarti. Dopo che attacchi puoi lanciare un incantesimo di cui hai gli ingredienti; se lo fai, scarta tutte le carte del calderone. (Sono tre eroine da 6 punti vita ciascuna.)"}]},
}
d = json.load(open(PATH, encoding="utf-8"))
for k, v in E.items():
    c = d["combattenti"]["unmatchedt_" + k]
    c["mov"] = v["mov"]; c["eroe"] = v["eroe"]; c["gregari"] = v["gregari"]; c["abilita"] = json.loads(json.dumps(v["abilita"]))
    c["scheda_eroe_th"] = True
    if k in ("william_shakespeare", "the_wayward_sisters"):
        c["da_completare"] = True
json.dump(d, open(PATH, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("eroi aggiornati:", len(E))
