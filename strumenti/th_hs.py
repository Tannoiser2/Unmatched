#!/usr/bin/env python3
"""Ricompone i mazzi di Hamlet, William Shakespeare e The Wayward Sisters con le carte vere del modulo TH.
Le immagini (560x782) arrivano da un tar creato dal modulo: python3 strumenti/th_hs.py <cartella con hamlet_426.webp ...>"""
import json, os, shutil, sys
PATH = "contenuti/unmatchedtts/espansione.json"
DIR = "contenuti/unmatchedtts"
def C(i, nome, tipo, val, sl, chi, n, testo, fx=None): return dict(i=i, nome=nome, tipo=tipo, val=val, slancio=sl, chi=chi, n=n, testo=testo, fx=fx or [])
PESCA = lambda n=1: {"quando": "dopo", "op": "pesca", "n": n}
AZIONE = lambda n=1: {"quando": "dopo", "op": "azione", "n": n}
POT = {"quando": "durante", "op": "potenzia_attacco"}
ANN = {"quando": "subito", "op": "annulla"}
V, A, D, S = "versatile", "attacco", "difesa", "stratagemma"
H = "DURANTE IL COMBATTIMENTO: "; DC = "DOPO IL COMBATTIMENTO: "; IM = "IMMEDIATAMENTE: "
D_ = {}
D_["hamlet"] = [
 C(426, "Il sangue chiama sangue", V, 2, 1, "eroe", 3, DC + "se Hamlet ha subito danni in questo turno, infliggi 1 danno al combattente avversario."),
 C(427, "Crudele per essere buono", A, 2, 4, "eroe", 2, H + "puoi POTENZIARE questa carta.", [POT]),
 C(428, "Intuizione folle", D, 0, 1, "tutti", 2, H + "il valore di questa carta è pari al numero di carte nella tua mano. " + DC + "se hai vinto il combattimento, il tuo avversario scarta 1 carta."),
 C(429, "Metodo nella follia", S, 0, 3, "eroe", 3, "Metti un numero qualsiasi di carte della tua mano in fondo al mazzo. Poi pesca fino a quel numero di carte. Guadagni 1 azione.", [AZIONE()]),
 C(430, "Né bene né male", D, 2, 1, "tutti", 3, DC + "se il tuo avversario ha giocato una carta versatile, infliggi 2 danni al combattente avversario."),
 C(431, "Oltraggiosa fortuna", V, 1, 2, "eroe", 2, H + "scarta la prima carta del tuo mazzo e aggiungi il suo valore di POTENZIAMENTO al valore di questa carta. " + DC + "se hai perso il combattimento, rimetti nella tua mano la carta scartata."),
 C(432, "Il fantasma", S, 0, 1, "eroe", 2, "Scegli uno: Hamlet recupera 2 salute; piazza Hamlet in qualsiasi spazio della sua zona e guadagni 1 azione."),
 C(433, "La commedia è la cosa", V, 3, 2, "tutti", 3, DC + "il tuo avversario scarta 1 carta a caso. Se hai vinto il combattimento, Hamlet recupera salute pari al suo valore di POTENZIAMENTO."),
 C(434, "La prontezza è tutto", V, 2, 2, "tutti", 2, DC + "piazza uno dei combattenti del combattimento in qualsiasi spazio. Non può lasciare quello spazio in questo turno."),
 C(435, "Il resto è silenzio", D, 2, 3, "eroe", 2, DC + "termina il turno."),
 C(436, "Dormire, forse sognare", A, 3, 2, "tutti", 3, DC + "se hai vinto il combattimento, muovi il combattente avversario di un numero di spazi fino al danno da combattimento inflitto. Se hai perso, Hamlet recupera 1 salute."),
 C(437, "Destino incerto", A, 2, 3, "tutti", 3, H + "se il tuo avversario ha giocato una carta versatile, ignora il suo valore."),
]
SIL = "Sillabe: %d. "
COMP = "Completamento: "
def SH(i, nome, tipo, val, sl, chi, n, sil, testo, comp=None, fx=None):
    t = (SIL % sil) + (testo + " " if testo else "") + (COMP + comp if comp else "")
    return C(i, nome, tipo, val, sl, chi, n, t.strip(), fx)
D_["william_shakespeare"] = [
 SH(413, "Ancora", V, 3, 2, "gregario", 3, 2, DC + "puoi rimettere nella tua mano la prima carta del tuo verso (prima di aggiungere questa).", "pesca 1 carta."),
 SH(414, "Ahimè", V, 2, 2, "eroe", 2, 2, DC + "se hai perso il combattimento, Shakespeare recupera 1 salute.", "pesca 2 carte; Shakespeare recupera 2 salute."),
 SH(415, "Tutti puniti", A, 4, 2, "tutti", 2, 4, DC + "infliggi 1 danno a ogni altro combattente nella zona di Shakespeare.", "pesca 1 carta."),
 SH(416, "Inganna", V, 2, 1, "tutti", 3, 2, IM + "annulla tutti gli effetti sulla carta del tuo avversario.", "rimetti questa carta nella tua mano.", [ANN]),
 SH(417, "Anche tu, Bruto?", V, 3, 3, "tutti", 2, 4, H + "aumenta di +1 il valore di questa carta per ogni tuo combattente adiacente al combattente avversario.", "piazza ognuno dei tuoi combattenti in qualsiasi spazio."),
]
for k, i in enumerate(range(418, 423)):
    D_["william_shakespeare"].append(SH(i, "Orrore", A, 4, 3, "eroe", 1, 2, H + "aumenta di +1 il valore di questa carta per ogni carta ORRORE nel tuo verso.", "infliggi 1 danno al combattente avversario per ogni altra carta del tuo verso."))
D_["william_shakespeare"] += [
 SH(423, "Il mio regno per un cavallo", A, 5, 3, "eroe", 3, 6, "", "guadagni 2 azioni.", [AZIONE(2)]),
 SH(424, "Ancora una volta all'assalto", V, 3, 2, "eroe", 2, 6, DC + "riporta un Attore sconfitto in qualsiasi spazio della zona di Shakespeare.", "riporta tutti gli Attori sconfitti in spazi della zona di Shakespeare."),
 SH(425, "Ai vostri posti!", A, 3, 1, "tutti", 2, 4, DC + "muovi ogni Attore fino a 3 spazi.", "piazza Shakespeare in una zona senza Attori."),
 SH(426, "Rivedi", V, 1, 2, "tutti", 2, 2, DC + "pesca 1 carta. Se hai vinto il combattimento, pesca invece 2 carte.", "muovi ogni combattente fino a 2 spazi (compresi i combattenti avversari)."),
 SH(427, "Un dolce dolore", V, 4, 2, "gregario", 2, 4, DC + "muovi il tuo combattente fino a 2 spazi.", "pesca 1 carta."),
 SH(428, "Le idi di marzo", V, 2, 2, "eroe", 2, 4, "", "infliggi 2 danni a un qualsiasi combattente avversario."),
]
ING = {"r": "Ingrediente: rosso (becco/artiglio). ", "v": "Ingrediente: viola (pipistrello). ", "g": "Ingrediente: verde (serpente). "}
def WS(i, nome, tipo, val, sl, n, ing, testo, fx=None): return C(i, nome, tipo, val, sl, "tutti", n, ING[ing] + testo, fx)
D_["the_wayward_sisters"] = [
 WS(413, "Famiglio onniveggente", A, 4, 2, 2, "r", IM + "rimetti nel tuo calderone una carta dei tuoi scarti. " + DC + "se hai vinto il combattimento, guarda la prima carta del tuo mazzo e mettila nella tua mano o nel tuo calderone."),
 WS(414, "Famiglio curioso", V, 2, 3, 2, "v", DC + "rimetti nella tua mano una carta del tuo calderone."),
 WS(415, "Doppio, doppio", A, 3, 2, 3, "r", H + "aumenta di +1 il valore di questa carta per ogni diverso simbolo ingrediente nel tuo calderone."),
 WS(416, "Fuoco ardi e calderone bolli", V, 3, 2, 3, "v", IM + "rimetti nel tuo calderone una carta dei tuoi scarti."),
 WS(417, "Trambusto e confusione", A, 3, 1, 3, "g", H + "rivela la prima carta del tuo mazzo. Il tuo avversario sceglie uno: la metti nella tua mano; la metti nel tuo calderone e aggiungi il suo valore di POTENZIAMENTO al valore di questa carta."),
 WS(418, "Il prurito dei miei pollici", D, 2, 1, 2, "g", DC + "infliggi al combattente avversario un numero di danni pari ai danni da combattimento subiti dal tuo combattente."),
 WS(419, "Profezia", S, 0, 2, 2, "r", "Guarda le prime 4 carte del tuo mazzo. Mettine 2 nella tua mano e le altre 2 in cima al mazzo in qualsiasi ordine."),
 WS(420, "Qualcosa di malvagio ci attende", S, 0, 3, 2, "v", "Lancia un incantesimo qualsiasi. Poi lanciane un altro, diverso. (Non scartare carte dal calderone per lanciarli.)"),
 WS(421, "Allineamento degli astri", V, 0, 1, 3, "r", H + "il valore di questa carta è pari al numero di zone diverse in cui si trovano tutti i tuoi combattenti."),
 WS(422, "Fatica e travaglio", D, 2, 3, 3, "g", H + "aumenta di +1 il valore di questa carta per ogni diverso simbolo ingrediente nel tuo calderone."),
 WS(423, "Rimedio innaturale", D, 1, 2, 2, "g", IM + "scarta fino a 3 carte dal tuo calderone. Per ognuna, scegli un combattente che recupera 1 salute. (Puoi scegliere più volte lo stesso combattente.)"),
 WS(424, "Difesa magica", V, 3, 2, 3, "v", DC + "piazza il combattente avversario in qualsiasi spazio della zona del tuo combattente."),
]
def applica(sorg):
    d = json.load(open(PATH, encoding="utf-8"))
    for k, lista in D_.items():
        c = d["combattenti"]["unmatchedt_" + k]
        dorso = d["carte"][c["mazzo"][0]["c"]].get("dorso")
        mz = []
        for x in lista:
            idc = "unmatchedt_hs_%s_%d" % (k, x["i"])
            src = os.path.join(sorg, "%s_%d.webp" % (k, x["i"]))
            dst = os.path.join(DIR, "carte", idc + ".dat")
            if os.path.exists(src): shutil.copyfile(src, dst)
            assert os.path.exists(dst), dst
            cd = {"nome": x["nome"], "tipo": x["tipo"], "val": x["val"], "slancio": x["slancio"], "chi": x["chi"], "testo": x["testo"], "fx": json.loads(json.dumps(x["fx"])), "da_completare": False, "immagine": "carte/%s.dat" % idc}
            # nessun dorso: il vecchio era una faccia di un altro mazzo, l interfaccia disegna un dorso colorato
            d["carte"][idc] = cd
            mz.append({"c": idc, "n": x["n"]})
        assert sum(m["n"] for m in mz) == 30, k
        c["mazzo"] = mz
        c["solo_valori"] = False
    d["combattenti"]["unmatchedt_william_shakespeare"]["da_completare"] = False
    json.dump(d, open(PATH, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("ok")
if __name__ == "__main__": applica(sys.argv[1])
