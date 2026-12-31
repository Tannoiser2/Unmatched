#!/usr/bin/env python3
"""Importa i 9 combattenti nuovi del modulo TTS «Unmatched TH» (dati in th9_dati.py).
Idempotente. Uso (dalla radice del progetto):
  python3 strumenti/importa_th9.py CARTELLA_TH
dove CARTELLA_TH contiene nuovi.json, carte_web.tar e la cartella eroi/ (da importato_th)."""
import json, os, shutil, sys, tarfile, tempfile
sys.path.insert(0, os.path.dirname(__file__))
from th9_dati import D
BASE = sys.argv[1]
PATH = "contenuti/unmatchedtts/espansione.json"
CART = "contenuti/unmatchedtts/carte"
EROI = "contenuti/unmatchedtts/eroi_th"
EROE_PNG = {"titania": "Titania", "donatello": "Donatello", "michelangelo": "Michelangelo", "raphael": "Raphael",
            "ancient_leshen": "Ancient_Leshen", "robert_muldoon": "Robert_Muldoon", "shredder": "Shredder",
            "krang": "Krang", "yennefer_triss": "Yennefer_Triss"}
COLORI = {"donatello": "#6f2176", "michelangelo": "#e77204", "raphael": "#a32135", "ancient_leshen": "#7d9a4a",
          "krang": "#ef619e", "yennefer_triss": "#384a60"}
PEDINE = {"titania": "oberon", "donatello": "metalhead", "michelangelo": None, "raphael": "casey_jones",
          "shredder": "bebop_rocksteady", "yennefer_triss": None, "robert_muldoon": "ingen_worker_darius"}
nuovi = json.load(open(os.path.join(BASE, "nuovi.json"), encoding="utf-8"))
d = json.load(open(PATH, encoding="utf-8"))
tmp = tempfile.mkdtemp()
tarfile.open(os.path.join(BASE, "carte_web.tar")).extractall(tmp)
os.makedirs(CART, exist_ok=True); os.makedirs(EROI, exist_ok=True)
for slug, f in D.items():
    cid = "unmatchedt_" + slug
    copie = [c["n"] for c in nuovi[slug]["carte"]]
    mazzo = []; tot = 0
    for c in f["carte"]:
        nn = c["nn"]; n = copie[nn]; tot += n
        idc = "unmatchedt_th_%s_%02d" % (slug, nn)
        src = os.path.join(tmp, "%s_%02d.dat" % (slug, nn))
        shutil.copyfile(src, os.path.join(CART, idc + ".dat"))
        d["carte"][idc] = {"nome": c["nome"], "tipo": c["tipo"], "val": c["val"], "slancio": c["slancio"], "chi": c["chi"],
                           "testo": c["testo"], "fx": json.loads(json.dumps(c["fx"])), "da_completare": False,
                           "immagine": "carte/%s.dat" % idc}
        mazzo.append({"c": idc, "n": n})
    assert tot == 30, (slug, tot)
    shutil.copyfile(os.path.join(BASE, "eroi", EROE_PNG[slug] + ".png"), os.path.join(EROI, EROE_PNG[slug] + ".png"))
    ranged = f["distanza"]
    eroe = {"nome": f["nome"], "pv": f["pv"]}
    if ranged: eroe["distanza"] = True
    greg = [dict(g) for g in f["gregari"]]
    nome_ab, testo_ab = f["abilita_testo"]
    c = {"nome": f["nome"], "motto": "", "colore": COLORI.get(slug, f["colore"]), "emblema": "scudo", "difficolta": 2, "mov": f["mov"],
         "stile": "Carte e abilità trascritte a mano dalle schede del modulo TTS; gli effetti non ancora automatici sono scritti sulla carta.",
         "ia": {"aggressivita": 1.0, "prudenza": 1.0, "distanza": 1 if ranged else 0},
         "eroe": eroe, "gregari": greg,
         "abilita": [{"nome": nome_ab, "quando": "passiva", "fai": [], "testo": testo_ab}],
         "mazzo": mazzo, "da_completare": False, "solo_valori": False, "pv_verificato": True, "scheda_eroe_th": True}
    p = PEDINE.get(slug)
    if p and os.path.exists("contenuti/unmatchedtts/pedine/%s.dat" % p):
        c["ritratto_gregario"] = "pedine/%s.dat" % p
    d["combattenti"][cid] = c
    print(cid, len(mazzo), "carte uniche")
json.dump(d, open(PATH, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
shutil.rmtree(tmp)
