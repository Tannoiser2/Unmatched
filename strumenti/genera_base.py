#!/usr/bin/env python3
"""Genera contenuti/base/espansione.json: i combattenti, le carte e le arene originali del gioco.
È solo una comodità per scrivere i dati in modo compatto: il motore legge il JSON, e lo stesso
JSON si può modificare dall'editor del gioco senza passare da qui."""
import json, math, os

carte = {}


def carta(id, nome, tipo, val, slancio, chi, testo, fx=()):
    carte[id] = {"id": id, "nome": nome, "tipo": tipo, "val": val, "slancio": slancio, "chi": chi,
                 "testo": testo, "fx": list(fx)}


def fx(quando, op, **k):
    d = {"quando": quando, "op": op}
    d.update(k)
    return d


# ── carte comuni a tutti i mazzi ──
carta("finta", "Finta", "versatile", 2, 2, "tutti", "Subito: annulla gli effetti della carta avversaria.",
      [fx("subito", "annulla")])
carta("passo_laterale", "Passo laterale", "versatile", 3, 3, "tutti", "Dopo il combattimento: muovi il tuo combattente fino a 2 passi.",
      [fx("dopo", "muovi", n=2, a="io")])
carta("sangue_freddo", "Sangue freddo", "versatile", 3, 1, "tutti", "Dopo il combattimento: se hai vinto, pesca 1 carta.",
      [fx("dopo", "pesca", n=1, se={"vinto": True})])
COMUNI = [("finta", 3), ("passo_laterale", 3), ("sangue_freddo", 3)]

# ── Brunilde la Fabbra ──
carta("maglio", "Colpo di maglio", "attacco", 5, 1, "eroe", "Un colpo solo, ma pesante.")
carta("incudine", "Tra martello e incudine", "attacco", 4, 1, "eroe", "Dopo il combattimento: se hai vinto, l'avversario resta immobile nel suo prossimo turno.",
      [fx("dopo", "stato", nome="immobile", n=1, a="avv", se={"vinto": True})])
carta("scudo_rovente", "Scudo rovente", "difesa", 4, 1, "tutti", "Dopo il combattimento: se hai vinto, infliggi 1 danno all'attaccante.",
      [fx("dopo", "danno", n=1, a="avv", se={"vinto": True})])
carta("tempra", "Tempra", "stratagemma", 0, 2, "eroe", "Recupera 2 punti vita e mettiti in guardia (+1 alla difesa fino al tuo prossimo turno).",
      [fx("gioco", "cura", n=2, a="io"), fx("gioco", "stato", nome="guardia", n=1, a="io")])
carta("pugno_ottone", "Pugno d'ottone", "attacco", 3, 1, "gregario", "Durante il combattimento: +1 per ogni tuo alleato adiacente al bersaglio.",
      [fx("durante", "valore", n=1, per="alleati_adiacenti")])
carta("corazza", "Corazza a piastre", "difesa", 3, 2, "gregario", "Solida e senza sorprese.")
carta("mantice", "Soffio del mantice", "stratagemma", 0, 2, "tutti", "Pesca 2 carte. Il tuo eroe prepara il prossimo colpo: +1 al prossimo attacco.",
      [fx("gioco", "pesca", n=2), fx("gioco", "stato", nome="furia", n=1, a="eroe")])
carta("scintille", "Pioggia di scintille", "attacco", 3, 2, "tutti", "Dopo il combattimento: l'avversario scarta 1 carta a caso.",
      [fx("dopo", "scarta", n=1, chi="avv")])

# ── Corvo, Maestro di Lama ──
carta("stoccata", "Stoccata", "attacco", 4, 2, "tutti", "Dopo il combattimento: muoviti fino a 2 passi.",
      [fx("dopo", "muovi", n=2, a="io")])
carta("lama_danzante", "Lama danzante", "attacco", 3, 2, "tutti", "Durante il combattimento: +1 ogni 3 carte che hai in mano (massimo +2).",
      [fx("durante", "valore", n=1, per="carte_mano", ogni=3, max=2)])
carta("risposta", "Risposta fulminea", "difesa", 3, 1, "tutti", "Dopo il combattimento: se hai vinto, infliggi 2 danni all'attaccante.",
      [fx("dopo", "danno", n=2, a="avv", se={"vinto": True})])
carta("schivata", "Schivata", "difesa", 2, 3, "tutti", "Dopo il combattimento: muoviti fino a 3 passi.",
      [fx("dopo", "muovi", n=3, a="io")])
carta("colpo_doppio", "Colpo doppio", "attacco", 3, 1, "tutti", "Dopo il combattimento: se hai vinto, guadagni 1 azione.",
      [fx("dopo", "azione", n=1, se={"vinto": True})])
carta("provocazione", "Provocazione", "stratagemma", 0, 2, "tutti", "L'avversario scarta 1 carta a caso. Pesca 1 carta.",
      [fx("gioco", "scarta", n=1, chi="avv"), fx("gioco", "pesca", n=1)])
carta("fiato", "Riprendere fiato", "stratagemma", 0, 1, "tutti", "Pesca 3 carte.", [fx("gioco", "pesca", n=3)])
carta("affondo_finale", "Affondo finale", "attacco", 5, 1, "tutti", "Durante il combattimento: +2 se il bersaglio ha 5 punti vita o meno.",
      [fx("durante", "valore", n=2, se={"avv_pv_max": 5})])

# ── Dama Vesper, l'Arciera delle Brume ──
carta("freccia_precisa", "Freccia precisa", "attacco", 4, 1, "eroe", "Dritta al bersaglio.")
carta("pioggia_frecce", "Pioggia di frecce", "stratagemma", 0, 2, "eroe", "Infliggi 1 danno a ogni nemico nella tua zona.",
      [fx("gioco", "danno", n=1, a="nemici_zona")])
carta("tiro_teso", "Tiro teso", "attacco", 3, 1, "eroe", "Durante il combattimento: +2 se il bersaglio non ti è adiacente.",
      [fx("durante", "valore", n=2, se={"adiacente": False})])
carta("velo_bruma", "Velo di bruma", "difesa", 3, 2, "tutti", "Dopo il combattimento: muovi il tuo combattente fino a 2 passi.",
      [fx("dopo", "muovi", n=2, a="io")])
carta("morso", "Morso", "attacco", 2, 2, "gregario", "Dopo il combattimento: se hai vinto, il bersaglio diventa vulnerabile (+1 ai danni che subisce fino al suo turno).",
      [fx("dopo", "stato", nome="vulnerabile", n=1, a="avv", se={"vinto": True})])
carta("muta", "La muta si muove", "stratagemma", 0, 2, "tutti", "Muovi ogni tuo combattente fino a 2 passi.",
      [fx("gioco", "muovi", n=2, a="alleati")])
carta("sguardo", "Sguardo nella nebbia", "stratagemma", 0, 1, "eroe", "Scegli un nemico nella tua zona: diventa vulnerabile (+2). Pesca 1 carta.",
      [fx("gioco", "stato", nome="vulnerabile", n=2, a="scelta_nemico_zona"), fx("gioco", "pesca", n=1)])
carta("balzo_indietro", "Balzo indietro", "difesa", 2, 2, "eroe", "Dopo il combattimento: muoviti fino a 3 passi.",
      [fx("dopo", "muovi", n=3, a="io")])

# ── Dottor Malachia, l'Alchimista ──
carta("fiala", "Fiala corrosiva", "stratagemma", 0, 2, "tutti", "Infliggi 3 danni a un nemico nella tua zona.",
      [fx("gioco", "danno", n=3, a="scelta_nemico_zona")])
carta("miasma", "Miasma", "stratagemma", 0, 1, "eroe", "L'avversario scarta 2 carte a caso.", [fx("gioco", "scarta", n=2, chi="avv")])
carta("bisturi", "Bisturi", "attacco", 3, 2, "tutti", "Dopo il combattimento: se hai vinto, pesca 1 carta.",
      [fx("dopo", "pesca", n=1, se={"vinto": True})])
carta("elisir", "Elisir", "stratagemma", 0, 2, "tutti", "Un tuo combattente recupera 3 punti vita.", [fx("gioco", "cura", n=3, a="scelta_alleato")])
carta("fumo", "Cortina di fumo", "difesa", 3, 2, "tutti", "Dopo il combattimento: l'attaccante scarta 1 carta a caso.",
      [fx("dopo", "scarta", n=1, chi="avv")])
carta("reagente", "Reagente instabile", "attacco", 4, 1, "eroe", "Dopo il combattimento: infliggi 1 danno a ogni nemico adiacente a te.",
      [fx("dopo", "danno", n=1, a="nemici_adiacenti")])
carta("artigli", "Artigli", "attacco", 3, 2, "gregario", "Rapido e cattivo.")
carta("trasmutazione", "Trasmutazione", "stratagemma", 0, 1, "eroe", "Rimescola i tuoi scarti nel mazzo. Pesca 1 carta.",
      [fx("gioco", "rimescola"), fx("gioco", "pesca", n=1)])

# ── Capitana Riva Tempesta ──
carta("sciabolata", "Sciabolata", "attacco", 5, 1, "eroe", "Larga, rumorosa, efficace.")
carta("pistola", "Colpo di pistola", "attacco", 3, 1, "gregario", "Un colpo da lontano.")
carta("abbordaggio", "All'abbordaggio!", "stratagemma", 0, 2, "tutti", "Muovi il combattente fino a 3 passi: avrà +2 al prossimo attacco.",
      [fx("gioco", "muovi", n=3, a="io"), fx("gioco", "stato", nome="furia", n=2, a="io")])
carta("rollio", "Rollio", "difesa", 3, 2, "tutti", "Dopo il combattimento: sposta l'attaccante di 1 passo.",
      [fx("dopo", "muovi", n=1, a="avv")])
carta("bottino", "Bottino", "attacco", 3, 2, "tutti", "Dopo il combattimento: se hai vinto, pesca 2 carte.",
      [fx("dopo", "pesca", n=2, se={"vinto": True})])
carta("grido", "Grido di battaglia", "stratagemma", 0, 1, "eroe", "Pesca 1 carta e guadagni 1 azione.",
      [fx("gioco", "pesca", n=1), fx("gioco", "azione", n=1)])
carta("barile", "Barile di polvere", "stratagemma", 0, 2, "tutti", "Infliggi 2 danni a ogni nemico adiacente al combattente.",
      [fx("gioco", "danno", n=2, a="nemici_adiacenti")])
carta("gancio", "Parata di gancio", "difesa", 4, 1, "eroe", "Ferro contro ferro.")

# ── Il Monaco Senzanome ──
carta("palmo", "Palmo aperto", "attacco", 4, 1, "tutti", "Dopo il combattimento: sposta il bersaglio di 1 passo.",
      [fx("dopo", "muovi", n=1, a="avv")])
carta("guardia_ferma", "Guardia ferma", "difesa", 4, 1, "tutti", "Dopo il combattimento: resti in guardia (+1 alla difesa fino al tuo turno).",
      [fx("dopo", "stato", nome="guardia", n=1, a="io")])
carta("contrattacco", "Contrattacco", "difesa", 3, 2, "tutti", "Dopo il combattimento: se hai vinto, infliggi 2 danni all'attaccante.",
      [fx("dopo", "danno", n=2, a="avv", se={"vinto": True})])
carta("respiro", "Respiro profondo", "stratagemma", 0, 2, "tutti", "Recupera 2 punti vita. Pesca 1 carta.",
      [fx("gioco", "cura", n=2, a="io"), fx("gioco", "pesca", n=1)])
carta("calcio_rotante", "Calcio rotante", "attacco", 3, 2, "tutti", "Dopo il combattimento: infliggi 1 danno a ogni nemico adiacente a te.",
      [fx("dopo", "danno", n=1, a="nemici_adiacenti")])
carta("meditazione", "Meditazione", "stratagemma", 0, 1, "tutti", "Mettiti in guardia (+2 alla difesa fino al tuo turno). Pesca 2 carte.",
      [fx("gioco", "stato", nome="guardia", n=2, a="io"), fx("gioco", "pesca", n=2)])
carta("colpo_cuore", "Colpo al cuore", "attacco", 5, 1, "tutti", "Durante il combattimento: +1 ogni 5 punti vita che hai perso.",
      [fx("durante", "valore", n=1, per="pv_persi", ogni=5)])
carta("flusso", "Flusso", "versatile", 3, 3, "tutti", "Dopo il combattimento: se hai vinto, guadagni 1 azione.",
      [fx("dopo", "azione", n=1, se={"vinto": True})])


def mazzo(*voci):
    v = [{"c": c, "n": n} for c, n in COMUNI] + [{"c": c, "n": n} for c, n in voci]
    assert sum(x["n"] for x in v) == 30, sum(x["n"] for x in v)
    for x in v:
        assert x["c"] in carte, x["c"]
    return v


combattenti = {
    "brunilde": {
        "id": "brunilde", "nome": "Brunilde la Fabbra", "motto": "Il ferro non mente.", "colore": "#c8642a", "emblema": "martello",
        "difficolta": 1, "stile": "Picchia forte da vicino e incassa bene. Il Golem le apre la strada e blocca gli avversari.",
        "ia": {"aggressivita": 1.3, "prudenza": 0.8, "distanza": 0},
        "mov": 2, "eroe": {"nome": "Brunilde", "pv": 14}, "gregari": [{"nome": "Golem d'ottone", "pv": 5, "n": 1}],
        "abilita": [{"nome": "Forgiata nel fuoco", "testo": "Quando vinci un combattimento, il combattente si mette in guardia (+1 alla difesa fino al tuo prossimo turno).",
                     "quando": "combattimento_vinto", "fai": [{"op": "stato", "nome": "guardia", "n": 1, "a": "io"}]}],
        "mazzo": mazzo(("maglio", 3), ("incudine", 3), ("scudo_rovente", 3), ("tempra", 2), ("pugno_ottone", 3), ("corazza", 3), ("mantice", 2), ("scintille", 2)),
    },
    "corvo": {
        "id": "corvo", "nome": "Corvo, Maestro di Lama", "motto": "Un passo, un colpo.", "colore": "#3d4a66", "emblema": "piuma",
        "difficolta": 2, "stile": "Solo e velocissimo: colpisce, si sposta, colpisce ancora. Vive di carte in mano e di posizione.",
        "ia": {"aggressivita": 1.1, "prudenza": 1.0, "distanza": 0},
        "mov": 3, "eroe": {"nome": "Corvo", "pv": 16}, "gregari": [],
        "abilita": [{"nome": "Slancio", "testo": "Dopo una manovra, il tuo prossimo attacco ha +1.",
                     "quando": "dopo_manovra", "fai": [{"op": "stato", "nome": "furia", "n": 1, "a": "eroe"}]}],
        "mazzo": mazzo(("stoccata", 3), ("lama_danzante", 3), ("risposta", 3), ("schivata", 3), ("colpo_doppio", 3), ("provocazione", 2), ("fiato", 2), ("affondo_finale", 2)),
    },
    "vesper": {
        "id": "vesper", "nome": "Dama Vesper, Arciera delle Brume", "motto": "Non mi vedrai arrivare.", "colore": "#3f7f72", "emblema": "arco",
        "difficolta": 2, "stile": "Colpisce da lontano dentro la sua zona e non si fa prendere. I due segugi rendono vulnerabili i bersagli.",
        "ia": {"aggressivita": 1.0, "prudenza": 1.2, "distanza": 1},
        "mov": 2, "eroe": {"nome": "Dama Vesper", "pv": 13, "distanza": True}, "gregari": [{"nome": "Segugio di nebbia", "pv": 3, "n": 2}],
        "abilita": [{"nome": "Occhio di falco", "testo": "Quando Dama Vesper attacca un bersaglio non adiacente, +1 all'attacco.",
                     "quando": "attacca", "se": {"adiacente": False, "io_tipo": "eroe"}, "fai": [{"op": "valore", "n": 1}]}],
        "mazzo": mazzo(("freccia_precisa", 3), ("pioggia_frecce", 2), ("tiro_teso", 3), ("velo_bruma", 3), ("morso", 3), ("muta", 2), ("sguardo", 2), ("balzo_indietro", 3)),
    },
    "malachia": {
        "id": "malachia", "nome": "Dottor Malachia, l'Alchimista", "motto": "Tutto è veleno, dipende dalla dose.", "colore": "#6b4a8a", "emblema": "ampolla",
        "difficolta": 3, "stile": "Logora l'avversario con stratagemmi, scarti forzati e danni che nessuna difesa ferma. Va giocato con pazienza.",
        "ia": {"aggressivita": 0.9, "prudenza": 1.2, "distanza": 0},
        "mov": 2, "eroe": {"nome": "Dottor Malachia", "pv": 15}, "gregari": [{"nome": "Omuncolo", "pv": 6, "n": 1}],
        "abilita": [{"nome": "Esperimento", "testo": "Una volta per turno, senza spendere azioni: scarta 1 carta per infliggere 1 danno a un nemico nella zona di Malachia.",
                     "quando": "attiva", "costo_azioni": 0, "scarta": 1, "fai": [{"op": "danno", "n": 1, "a": "scelta_nemico_zona"}]}],
        "mazzo": mazzo(("fiala", 3), ("miasma", 2), ("bisturi", 3), ("elisir", 2), ("fumo", 3), ("reagente", 3), ("artigli", 3), ("trasmutazione", 2)),
    },
    "riva": {
        "id": "riva", "nome": "Capitana Riva Tempesta", "motto": "Vento in poppa e lame fuori.", "colore": "#a8323a", "emblema": "ancora",
        "difficolta": 1, "stile": "Lei entra in mischia, i due marinai sparano da lontano. Più la ciurma è vicina al bersaglio, più fa male.",
        "ia": {"aggressivita": 1.2, "prudenza": 0.9, "distanza": 0},
        "mov": 2, "eroe": {"nome": "Capitana Riva", "pv": 14}, "gregari": [{"nome": "Marinaio", "pv": 2, "n": 2, "distanza": True}],
        "abilita": [{"nome": "Ciurma", "testo": "Quando attacchi un bersaglio che ha accanto un altro tuo combattente, +1 all'attacco.",
                     "quando": "attacca", "se": {"alleato_vicino": True}, "fai": [{"op": "valore", "n": 1}]}],
        "mazzo": mazzo(("sciabolata", 3), ("pistola", 3), ("abbordaggio", 3), ("rollio", 3), ("bottino", 3), ("grido", 2), ("barile", 2), ("gancio", 2)),
    },
    "monaco": {
        "id": "monaco", "nome": "Il Monaco Senzanome", "motto": "Chi attacca per primo ha già perso.", "colore": "#b08a2e", "emblema": "loto",
        "difficolta": 3, "stile": "Aspetta, para e restituisce il colpo. Più è ferito, più diventa pericoloso.",
        "ia": {"aggressivita": 0.8, "prudenza": 1.4, "distanza": 0},
        "mov": 2, "eroe": {"nome": "Il Monaco", "pv": 15}, "gregari": [],
        "abilita": [{"nome": "Mente quieta", "testo": "Alla fine del tuo turno, se hai 3 carte o meno in mano, pesca 1 carta.",
                     "quando": "fine_turno", "se": {"mano_max": 3}, "fai": [{"op": "pesca", "n": 1}]}],
        "mazzo": mazzo(("palmo", 3), ("guardia_ferma", 3), ("contrattacco", 3), ("respiro", 3), ("calcio_rotante", 3), ("meditazione", 2), ("colpo_cuore", 2), ("flusso", 2)),
    },
}


# ── arene: nodi con coordinate in un rettangolo 1000 x 620, zone e collegamenti ──
def arena(id, nome, descr, zone, nodi, soglia, partenze, extra=(), tolti=(), tema="fucina"):
    ids = [n[0] for n in nodi]
    vic = {i: set() for i in ids}
    for a in nodi:
        for b in nodi:
            if a[0] < b[0] and math.dist(a[1:3], b[1:3]) <= soglia and (a[0], b[0]) not in tolti:
                vic[a[0]].add(b[0]); vic[b[0]].add(a[0])
    for a, b in extra:
        vic[a].add(b); vic[b].add(a)
    out = {}
    for n in nodi:
        out[n[0]] = {"x": n[1], "y": n[2], "zone": list(n[3]), "vicini": sorted(vic[n[0]])}
        assert out[n[0]]["vicini"], n[0]
    for p in partenze:
        assert p in out
    return {"id": id, "nome": nome, "descrizione": descr, "tema": tema, "zone": zone, "nodi": out, "partenze": partenze}


mappe = {}
# 1) La Fucina Spenta: griglia 5x4, quattro quartieri e il crogiolo al centro
nodi = []
for r in range(4):
    for c in range(5):
        x = 140 + c * 180 + (30 if r % 2 else 0)
        y = 90 + r * 145
        z = []
        if c <= 2 and r <= 1: z.append("mantici")
        if c >= 2 and r <= 1: z.append("magli")
        if c <= 2 and r >= 2: z.append("carbonaia")
        if c >= 2 and r >= 2: z.append("tempra")
        if c == 2 and r in (1, 2): z = ["mantici", "magli", "carbonaia", "tempra"]
        nodi.append(("f%d%d" % (r, c), x, y, z))
mappe["fucina"] = arena("fucina", "La Fucina Spenta", "Un'officina enorme e buia: quattro reparti attorno al grande crogiolo. Arena compatta, si arriva presto alle mani.",
    {"mantici": {"nome": "I mantici", "colore": "#b5562a"}, "magli": {"nome": "I magli", "colore": "#8a8f98"},
     "carbonaia": {"nome": "La carbonaia", "colore": "#4a4038"}, "tempra": {"nome": "Le vasche di tempra", "colore": "#3d7f8f"}},
    nodi, 200, ["f00", "f34", "f04", "f30"], tema="fucina")

# 2) Il Ponte delle Nebbie: due rive, un ponte stretto e un guado più lungo
nodi = [("o1", 90, 150, ["riva_ovest"]), ("o2", 90, 310, ["riva_ovest"]), ("o3", 90, 470, ["riva_ovest"]),
        ("o4", 240, 230, ["riva_ovest"]), ("o5", 240, 390, ["riva_ovest"]), ("o6", 360, 310, ["riva_ovest", "ponte"]),
        ("p1", 460, 310, ["ponte"]), ("p2", 540, 310, ["ponte"]), ("e6", 640, 310, ["riva_est", "ponte"]),
        ("e4", 760, 230, ["riva_est"]), ("e5", 760, 390, ["riva_est"]), ("e1", 910, 150, ["riva_est"]),
        ("e2", 910, 310, ["riva_est"]), ("e3", 910, 470, ["riva_est"]),
        ("g1", 330, 520, ["guado", "riva_ovest"]), ("g2", 500, 560, ["guado"]), ("g3", 670, 520, ["guado", "riva_est"]),
        ("t1", 330, 100, ["torri", "riva_ovest"]), ("t2", 500, 70, ["torri"]), ("t3", 670, 100, ["torri", "riva_est"])]
mappe["ponte"] = arena("ponte", "Il Ponte delle Nebbie", "Due rive e tre passaggi: il ponte al centro, il guado in basso, il camminamento delle torri in alto. Chi tira da lontano qui comanda.",
    {"riva_ovest": {"nome": "Riva di ponente", "colore": "#5b7a4a"}, "riva_est": {"nome": "Riva di levante", "colore": "#7a5b4a"},
     "ponte": {"nome": "Il ponte", "colore": "#8a8f98"}, "guado": {"nome": "Il guado", "colore": "#3d6f9f"},
     "torri": {"nome": "Le torri", "colore": "#6b4a8a"}},
    nodi, 185, ["o2", "e2", "o1", "e3"], tema="ponte")

# 3) Il Giardino degli Specchi: anello esterno, anello interno e fontana
nodi = []
for i in range(10):
    a = -math.pi / 2 + i * 2 * math.pi / 10
    z = ["rose"] if i in (0, 1, 2) else ["labirinto"] if i in (3, 4) else ["serra"] if i in (5, 6, 7) else ["statue"]
    if i == 2: z = ["rose", "labirinto"]
    if i == 5: z = ["labirinto", "serra"]
    if i == 7: z = ["serra", "statue"]
    if i == 0: z = ["statue", "rose"]
    nodi.append(("a%d" % i, round(500 + 400 * math.cos(a)), round(310 + 250 * math.sin(a)), z))
for i in range(5):
    a = -math.pi / 2 + i * 2 * math.pi / 5 + math.pi / 5
    z = [["rose", "fontana"], ["labirinto", "fontana"], ["serra", "fontana"], ["serra", "fontana"], ["statue", "fontana"]][i]
    nodi.append(("b%d" % i, round(500 + 200 * math.cos(a)), round(310 + 125 * math.sin(a)), z))
nodi.append(("c0", 500, 310, ["fontana"]))
extra = [("a%d" % i, "a%d" % ((i + 1) % 10)) for i in range(10)] + [("b%d" % i, "b%d" % ((i + 1) % 5)) for i in range(5)] \
    + [("b%d" % i, "c0") for i in range(5)] + [("b0", "a1"), ("b0", "a2"), ("b1", "a3"), ("b1", "a4"), ("b2", "a5"), ("b3", "a6"), ("b3", "a7"), ("b4", "a8"), ("b4", "a9"), ("b2", "a4")]
mappe["giardino"] = arena("giardino", "Il Giardino degli Specchi", "Un viale ad anello attorno alla fontana. Tanti giri possibili: ottimo per chi sa muoversi e per le partite a squadre.",
    {"rose": {"nome": "Il roseto", "colore": "#a8323a"}, "labirinto": {"nome": "Il labirinto", "colore": "#3f7f4a"},
     "serra": {"nome": "La serra", "colore": "#3d7f8f"}, "statue": {"nome": "Il viale delle statue", "colore": "#8a8f98"},
     "fontana": {"nome": "La fontana", "colore": "#b08a2e"}},
    nodi, 0, ["a0", "a5", "a3", "a8"], extra=extra, tema="giardino")

esp = {"id": "base", "nome": "Arena dei Duellanti: i primi sei", "autore": "Ludoteca digitale", "versione": 1,
       "descrizione": "Sei combattenti originali e tre arene: tutto ciò che serve per giocare.",
       "carte": carte, "combattenti": combattenti, "mappe": mappe}
dove = os.path.join(os.path.dirname(__file__), "..", "contenuti", "base", "espansione.json")
json.dump(esp, open(dove, "w"), ensure_ascii=False, indent=1)
print("carte", len(carte), "combattenti", len(combattenti), "mappe", {k: len(v["nodi"]) for k, v in mappe.items()})
