#!/usr/bin/env python3
"""Corregge/aggiunge tipo, valori, testi ed effetti delle carte dei combattenti del modulo TH letti a mano dalle immagini.
Idempotente. Uso: python3 strumenti/th_testi.py   (dalla radice del progetto)"""
import json
PATH = "contenuti/unmatchedtts/espansione.json"
def C(i, nome, tipo, val, sl, chi, testo, fx=None): return {"i": i, "nome": nome, "tipo": tipo, "val": val, "slancio": sl, "chi": chi, "testo": testo, "fx": fx or []}
PESCA = lambda n=1, q="dopo": {"quando": q, "op": "pesca", "n": n}
AZIONE = lambda n=1: {"quando": "dopo", "op": "azione", "n": n}
POT = {"quando": "durante", "op": "potenzia_attacco"}
T = {}
T["leonardo"] = {"toglli_eroe": True, "carte": [
 C(0, "Katana", "attacco", 6, 2, "eroe", ""),
 C(1, "Potere delle tartarughe!", "attacco", 3, 2, "eroe", "DURANTE IL COMBATTIMENTO: puoi POTENZIARE questa carta.", [POT]),
 C(2, "Per il Maestro!", "attacco", 4, 1, "tutti", "DOPO IL COMBATTIMENTO: muovi entrambi i combattenti nel combattimento fino a 1 spazio ciascuno. Puoi scartare 1 carta per guadagnare 1 azione."),
 C(3, "Capo senza paura", "attacco", 3, 2, "tutti", "DURANTE IL COMBATTIMENTO: aggiungi +2 al valore di questa carta per ogni altro combattente alleato adiacente al combattente avversario."),
 C(4, "Colpo rapido", "versatile", 3, 3, "tutti", "DOPO IL COMBATTIMENTO: pesca 1 carta.", [PESCA()]),
 C(5, "Vivi, dormi e respira ninjutsu", "versatile", 3, 1, "tutti", "DOPO IL COMBATTIMENTO: piazza ogni combattente adiacente al tuo combattente in un altro spazio della sua zona."),
 C(6, "Ho un piano", "versatile", 2, 1, "tutti", "IMMEDIATAMENTE: puoi scartare 1 carta. Se lo fai, annulla tutti gli effetti sulla carta del tuo avversario e ignora il suo valore."),
 C(7, "Saggio oltre i suoi anni", "versatile", 2, 2, "eroe", "DOPO IL COMBATTIMENTO: se il combattente avversario è in meno zone di Leonardo, infliggigli 2 danni."),
 C(8, "Consapevolezza spaziale", "versatile", 3, 3, "gregario", "DOPO IL COMBATTIMENTO: se il combattente avversario è in meno zone di Splinter, infliggigli 1 danno e pesca 1 carta."),
 C(9, "Eroi in mezzo guscio", "difesa", 5, 3, "eroe", ""),
 C(10, "Leonardo guida", "stratagemma", 0, 4, "eroe", "Muovi ogni combattente alleato fino a 3 spazi. Pesca 1 carta.", [PESCA(1, "gioco")]),
 C(11, "Padre protettivo", "stratagemma", 0, 2, "gregario", "Splinter può scambiare il suo spazio con un altro combattente alleato. Se lo fa, entrambi recuperano 2 salute. Guadagni 1 azione.", [AZIONE()]),
]}
T["tomoe_gozen"] = {"toglie_eroe": True, "carte": [
 C(0, "L'ultima resistenza di Lord Kiso", "stratagemma", 0, 2, "eroe", "Muovi Tomoe Gozen fino a 3 spazi. Può attraversare i gregari. Poi scegli uno: Tomoe Gozen recupera 2 salute; guadagni 1 azione."),
 C(1, "Gesta di valore", "difesa", 2, 2, "eroe", "DURANTE IL COMBATTIMENTO: Tomoe Gozen non può subire più di 2 danni da combattimento in questo combattimento."),
 C(2, "Rifiuto di ritirarmi", "difesa", 3, 2, "eroe", "IMMEDIATAMENTE: Tomoe Gozen non può lasciare il suo spazio per il resto del turno. DOPO IL COMBATTIMENTO: se il combattente avversario è adiacente, il tuo avversario scarta 1 carta."),
 C(3, "Lampo d'acciaio", "versatile", 2, 1, "eroe", "IMMEDIATAMENTE: se il combattente avversario è un eroe, annulla tutti gli effetti sulla carta del tuo avversario. DOPO IL COMBATTIMENTO: se il combattente avversario è adiacente, infliggigli 1 danno."),
 C(4, "Sfidare qualsiasi demone o dio", "versatile", 3, 3, "eroe", "DOPO IL COMBATTIMENTO: pesca 1 carta. Poi, se hai perso il combattimento, guarda la mano del tuo avversario e scegli 1 carta che deve scartare."),
 C(5, "Un avversario degno", "versatile", 3, 3, "eroe", "DURANTE IL COMBATTIMENTO: se il combattente avversario è un eroe, il valore di questa carta è 5."),
 C(6, "Schermaglia", "versatile", 4, 1, "eroe", "DOPO IL COMBATTIMENTO: se hai vinto il combattimento, muovi un combattente nel combattimento fino a 2 spazi."),
 C(7, "La via del guerriero", "attacco", 2, 1, "eroe", "DOPO IL COMBATTIMENTO: muovi il combattente avversario fino a 3 spazi. Poi, se è un eroe, piazza Tomoe Gozen in uno spazio adiacente a lui."),
 C(8, "Colpo perforante", "attacco", 2, 1, "eroe", "DOPO IL COMBATTIMENTO: pesca 2 carte.", [PESCA(2)]),
 C(9, "Forza spaventosa", "attacco", 3, 1, "eroe", "IMMEDIATAMENTE: Tomoe Gozen può scambiare il suo spazio con un combattente adiacente. DOPO IL COMBATTIMENTO: infliggi 1 danno a un combattente adiacente."),
 C(10, "Cinque contro mille", "attacco", 4, 1, "eroe", "DOPO IL COMBATTIMENTO: se Tomoe Gozen è adiacente al combattente avversario, puoi scartare una carta per rimettere questa carta nella tua mano."),
 C(11, "Siate testimoni della mia ultima battaglia", "attacco", 7, 4, "eroe", "Questo attacco può bersagliare solo un combattente adiacente a Tomoe Gozen. Giocala scoperta. DOPO IL COMBATTIMENTO: termina il turno."),
]}
T["philippa"] = {"toglie_eroe": True, "gruppi": True, "carte": [
 C([0,1], "Stratagemma della spia", "stratagemma", 0, 2, "gregario", "Scegli un avversario. Rivela 4 carte dalla sua mano. Scegline 2 che deve scartare. Poi pesca 2 carte."),
 C([2,3], "Polimorfia", "stratagemma", 0, 3, "eroe", "Piazza Philippa in qualsiasi spazio. IN CORSO: il movimento di Philippa è 5. Scarta questa carta alla fine del tuo turno se Philippa non è in una zona con un combattente avversario."),
 C([4,5], "Piano di riserva", "stratagemma", 0, 2, "eroe", "Scegli uno: porta a 5 la salute di Philippa; pesca 3 carte."),
 C([6,7], "Polvere accecante", "difesa", 2, 2, "eroe", "DOPO IL COMBATTIMENTO: puoi scartare 1 carta. Se lo fai, infliggi al combattente avversario un numero di danni pari al suo valore di SLANCIO."),
 C([8,9], "Fai il mio volere", "difesa", 3, 3, "tutti", "IMMEDIATAMENTE: rimetti la carta del tuo avversario nella sua mano. Guarda la sua mano e scegli una carta che deve giocare. (Può essere la stessa carta.)"),
 C([10,11], "Catene paralizzanti", "difesa", 2, 3, "eroe", "IMMEDIATAMENTE: il valore della carta del tuo avversario è uguale al suo valore stampato e non può essere modificato."),
 C([12,13,14], "Complotto di Redania", "versatile", 2, 1, "tutti", "IMMEDIATAMENTE: il tuo avversario può scartare 1 carta. Se non lo fa, ignora il valore della sua carta."),
 C([15,16,17], "Spezzaincantesimi", "versatile", 2, 2, "eroe", "IMMEDIATAMENTE: annulla tutti gli effetti sulla carta del tuo avversario. DOPO IL COMBATTIMENTO: termina il turno.", [{"quando": "subito", "op": "annulla"}]),
 C([18,19], "Astuzia", "versatile", 4, 1, "tutti", "DOPO IL COMBATTIMENTO: il tuo avversario può scartare 1 carta. Se non lo fa, infliggi 2 danni al combattente avversario."),
 C([20,21], "Fulmine a catena", "attacco", 2, 3, "eroe", "DOPO IL COMBATTIMENTO: scegli una zona in cui si trova Philippa. Infliggi 1 danno a ogni combattente avversario in quella zona."),
 C([22,23,24], "Saetta", "attacco", 3, 1, "eroe", "DOPO IL COMBATTIMENTO: se in questo turno non hai fatto un'azione di manovra, infliggi 1 danno a ogni combattente avversario nella zona di Philippa."),
 C([25,26], "Regicidio", "attacco", 4, 2, "tutti", "DURANTE IL COMBATTIMENTO: se il combattente avversario è un eroe, il valore di questa carta è 6."),
 C([27,28,29], "Forma di gufo", "attacco", 3, 3, "eroe", "DURANTE IL COMBATTIMENTO: scarta un numero qualsiasi di carte dalla tua mano. Aggiungi +1 al valore di questa carta per ogni carta scartata."),
]}
def applica():
    d = json.load(open(PATH, encoding="utf-8"))
    for k, t in T.items():
        c = d["combattenti"]["unmatchedt_" + k]
        mz = c["mazzo"]
        for x in t["carte"]:
          for ii in (x["i"] if isinstance(x["i"], list) else [x["i"]]):
            cid = mz[ii]["c"]; cd = d["carte"][cid]
            cd.update({"nome": x["nome"], "tipo": x["tipo"], "val": x["val"], "slancio": x["slancio"], "chi": x["chi"], "testo": x["testo"], "fx": json.loads(json.dumps(x["fx"]))})
            cd.pop("solo_valori", None); cd["da_completare"] = False
        if t.get("toglli_eroe") or t.get("toglie_eroe"):
            n = 30 if t.get("gruppi") else len(t["carte"]); c["mazzo"] = mz[:n]
        c["solo_valori"] = False
        assert sum(m["n"] for m in c["mazzo"]) in (30,), (k, sum(m["n"] for m in c["mazzo"]))
        print(k, "ok", len(c["mazzo"]))
    json.dump(d, open(PATH, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
if __name__ == "__main__": applica()
