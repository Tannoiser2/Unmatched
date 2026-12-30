#!/usr/bin/env python3
"""Sostituisce i mazzi di 12 combattenti con le scansioni italiane nitide.
uso: importa_schede_it.py <espansione.json> <cartella_ritagli>   (ritagli = carte5/*.png gia raddrizzati)
I dati (catalogo/gruppi/schede_en) stanno in documenti/umdb/it_scansioni/."""
import json, os, re, sys
from PIL import Image
from rapidfuzz import fuzz
sys.path.insert(0, os.path.dirname(__file__))
from compila_da_testo import traduci
QUI = os.path.dirname(os.path.abspath(__file__)); DATI = os.path.join(QUI, "..", "documenti", "umdb", "it_scansioni")
esp, RIT = sys.argv[1], sys.argv[2]
d = json.load(open(esp)); cat = json.load(open(DATI + "/catalogo.json")); grp = json.load(open(DATI + "/gruppi.json"))
base = os.path.dirname(esp)

def riti(p): return os.path.join(RIT, os.path.basename(p))
corpo = {os.path.basename(m["f"]): m.get("corpo", "") for g in grp.values() for gg in g for m in gg["membri"]}
TIPI = {"ATTACK": "attacco", "DEFENSE": "difesa", "VERSATILE": "versatile", "SCHEME": "stratagemma"}
BR = {"A": "attacco", "D": "difesa", "V": "versatile", "S": "stratagemma"}
FIX = {"LA CACCIA E APERTA": "La caccia è aperta", "PIU VICINA DI QUANTO SEMBRI": "Più vicina di quanto sembri", "SUSPETTI CUNECRMATI": "Sospetti confermati",
       "GLI OCCHI": "Guardami negli occhi", "UN PUNTO FERMO IN UN'EPOCA": "Un punto fermo in un'epoca che cambia", "SLANCIO": "Scatto"}
def titolo(s):
    s = FIX.get(s, s).capitalize() if s.isupper() or s in FIX.values() else s
    return s[0].upper() + s[1:]
def pulisci(t): return re.sub(r"\s+", " ", t.replace("|", "")).strip()

# slug -> (chiave repo, nome, pv, mov, distanza, compagno (nome,pv,n,distanza) , abilita, chi per personaggio)
F = {
 "achille": ("achilles", "Achille", 18, 2, False, ("Patroclo", 6, 1, False), [("Patroclo", "Quando Patroclo viene sconfitto, scarta 2 carte a caso dalla tua mano. Da quando Patroclo è sconfitto: +2 al valore di tutti gli attacchi di Achille; quando Achille vince un combattimento, pesca 1 carta.")]),
 "barbanera": ("blackbeard", "Barbanera", 13, 2, True, ("Lupi di mare", 1, 2, False), [("Da corsaro a pirata", "Inizi la partita con 1 doblone sullo Scrigno e gli altri 2 in tuo possesso. All'inizio del tuo turno puoi pagare 1 doblone per ottenere 1 azione. Quando Barbanera subisce danni da combattimento, paga 1 doblone.")]),
 "bloody_mary": ("bloody_mary", "Bloody Mary", 16, 3, False, None, [("Specchio", "All'inizio del tuo turno, se hai esattamente 3 carte in mano, guadagna 1 azione.")]),
 "chupacapra": ("chupacabra", "Chupacabra", 14, 3, False, None, [("La fame", "Dopo che hai attaccato, puoi pescare 1 carta.")]),
 "dracula": ("dracula", "Dracula", 13, 2, False, ("Le Sorelle", 1, 3, False), [("Sete di sangue", "All'inizio del tuo turno, puoi infliggere 1 danno a un combattente adiacente a Dracula. Se lo fai, pesca 1 carta.")]),
 "jekill": ("dr_jekyll_mr_hyde", "Jekyll & Hyde", 16, 2, False, None, [("La doppia natura", "Inizia la partita come Dr. Jekyll. All'inizio del tuo turno puoi trasformarti in Dr. Jekyll o Mr. Hyde. Mentre sei Mr. Hyde: dopo la tua Manovra, subisci 1 danno.")]),
 "loki": ("loki", "Loki", 16, 2, False, None, [("Dispettoso", "Dopo che hai giocato un TRANELLO, metti quella carta nella mano del tuo avversario invece che nella pila degli scarti. Se un avversario scarta un TRANELLO dalla sua mano, rimetti quella carta nella tua mano o in cima al tuo mazzo. Aumenta di 1 il tuo movimento per ogni TRANELLO nelle mani dei tuoi avversari.")]),
 "pandora": ("pandora", "Pandora", 14, 2, False, ("Cacodemoni", 1, 2, False), [("Vaso di Pandora", "Inizi senza Cacodemoni sul tabellone. All'inizio del tuo turno, apri il Vaso di Pandora.")]),
 "sherlock_holmes": ("sherlock_holmes", "Sherlock Holmes", 16, 2, False, ("Dr. Watson", 8, 1, True), [("Mente imbattibile", "Gli effetti su Holmes e Dr. Watson non possono essere cancellati da un avversario. Gli effetti su carte CHIUNQUE possono essere cancellati.")]),
 "sun_wukong": ("sun_wukong", "Sun Wukong", 17, 2, False, ("Cloni", 1, 3, False), [("Evocazione di cloni", "All'inizio del tuo turno puoi subire 1 danno per evocare un Clone in uno spazio vuoto adiacente a Sun Wukong. A inizio partita non ci sono Cloni sul tabellone.")]),
 "uomo_invisibile": ("invisible_man", "L'Uomo Invisibile", 15, 2, False, None, [("Nebbia", "All'inizio della partita, dopo aver posizionato l'Uomo Invisibile, posiziona 3 segnalini nebbia in spazi differenti della sua zona. Quando è in uno spazio con un segnalino nebbia, aggiungi 1 al valore delle sue carte difesa. Può muoversi tra due spazi contenenti segnalini nebbia come se fossero tra loro adiacenti.")]),
 "yennenga": ("yennenga", "Yennenga", 15, 2, True, ("Arcieri", 2, 2, True), [("Scudo di frecce", "Quando Yennenga deve subire danni, puoi assegnare invece un qualsiasi numero di quei danni a uno o più Arcieri nella sua zona (non più danni della sua salute attuale).")]),
}
# carte lette a mano (nessuna scheda inglese): (titolo, tipo, val, slancio, copie, chi)
MANO = {
 "barbanera": [("Saccheggio","S",0,2,3),("Queen Anne's Revenge","V",7,3,2),("Simbolo di terrore","D",4,1,2),("Parlé","V",3,2,3),("Temibile e calcolatore","V",3,1,3),("Bandoliera di pistole cariche","A",2,2,2),("Accendere la miccia","A",2,3,3),("Niente preda, niente paga","V",2,2,3),("Giù dalle brande!","V",2,2,2),("Nessuna pietà","A",3,1,3),("Flagello dei sette mari","S",0,2,2),("Yo ho!","A",5,3,2)],
 "chupacapra": [("Odore di sangue","A",4,4,3),("Zanne e coda","V",2,2,3),("Viaggiatore notturno","S",0,3,3),("Più soffrono...","A",0,3,3),("Imboscata","A",2,3,2),("Balzo famelico","V",3,2,3),("Nutrimento","A",4,2,3),("Finta","V",2,2,3),("Resistenza naturale","D",3,3,2),("Bestia ferita","V",3,1,3),("Inquietare","S",0,2,2)],
 "loki": [("Tranello: Esca di Svaðilfari","S",0,0,2),("Tranello: Salvataggio di Freyja","V",2,0,2),("Ragnarök","A",0,3,2),("Subdolo","V",3,2,3),("Tranello: Caduta di Baldr","A",4,0,3),("Lævateinn","V",2,3,3),("Disputa crudele","V",3,3,3),("Dio dispettoso","V",2,3,3),("In cerca di guai","A",4,3,3),("Mutaforma","A",0,2,4),("Tranello: Scommessa di Sindri","D",3,0,2)],
 "pandora": [("Bellezza di Afrodite","A",0,3,3),("Offerta agli dei","D",2,1,2),("Senno di poi","A",3,2,3),("Forgiata da Efesto","S",0,1,3),("Finta","V",2,2,3),("Crudeltà","V",2,2,2),("Guidata dal fato","V",2,3,3),("Curiosità di Hera","A",3,4,3),("Inganno di Zeus","S",0,1,2),("Rancore","A",3,2,2),("Intervento divino","V",3,1,2),("Vesti celestiali","D",0,3,2)],
}
CHI_DEF = {"barbanera": "eroe", "chupacapra": "tutti", "loki": "eroe", "pandora": "eroe"}
CHI_ALTRI = {"barbanera": {"Parlé": "tutti", "Niente preda, niente paga": "tutti", "Giù dalle brande!": "tutti", "Nessuna pietà": "tutti", "Accendere la miccia": "gregario"},
             "loki": {"Tranello: Esca di Svaðilfari": "tutti", "Tranello: Salvataggio di Freyja": "tutti", "Tranello: Scommessa di Sindri": "tutti"},
             "pandora": {"Bellezza di Afrodite": "tutti", "Forgiata da Efesto": "tutti", "Finta": "tutti", "Guidata dal fato": "tutti", "Crudeltà": "gregario", "Rancore": "gregario"}}
FORZA = {("pandora", "Guidata dal fato"): "DURANTE IL COMBATTIMENTO:"}
def norm(s): return re.sub(r"[^a-z0-9 ]", "", s.lower().replace("à","a").replace("è","e").replace("é","e").replace("ì","i").replace("ò","o").replace("ù","u").replace("æ","ae").replace("ð","d").replace("ö","o"))

def salva(srcpng, cid):
    im = Image.open(srcpng).convert("RGB").resize((560, 782), Image.LANCZOS)
    im.save(os.path.join(base, "carte", cid + ".dat"), "WEBP", quality=86, method=6)

nuovi = {}; rapporto = []
for slug, (key, nome, pv, mov, dist, comp, abil) in F.items():
    fk = "unmatchedt_" + key; f = d["combattenti"][fk]
    dorso = d["carte"][f["mazzo"][0]["c"]].get("dorso")
    vecchie = [m["c"] for m in f["mazzo"]]
    mazzo = []; elenco = []   # (titolo, tipo, val, slancio, n, chi, src, fx, testo_en)
    if slug in cat:
        for e in cat[slug]:
            en = e["en"]; i = 0
            while i < len(e["cand"]) - 1 and e["tagliate"][i]: i += 1
            chi = "tutti" if en["pers"] == "ANY" else ("gregario" if (en["pers"] in ("PATROC", "SISTER", "ARCHER", "DR.") and not (slug == "jekill")) else "eroe")
            if slug == "jekill": chi = "eroe" if en["pers"] != "ANY" else "tutti"
            elenco.append((titolo(e["it_kw"]), TIPI[en["tipo"]], en["val"] or 0, en["slancio"] or 0, en["n"], chi, e["cand"][i], en["testo"], e["tagliate"][i]))
    else:
        gr = grp[slug]
        for (t, tp, v, sl, n) in MANO[slug]:
            best = None
            if (slug, t) in FORZA:
                gg = [g for g in gr if g["titolo"] == FORZA[(slug, t)]][0]
                ok = [m for m in gg["membri"] if not m["tagliata"]] or gg["membri"]
                best = (100, max(ok, key=lambda m: m["score"]))
            for g in ([] if best else gr):
                sc = fuzz.partial_ratio(norm(t), norm(g["titolo"]))
                if sc >= 80:
                    ok = [m for m in g["membri"] if not m["tagliata"]] or g["membri"]
                    m = max(ok, key=lambda m: m["score"]) 
                    if best is None or sc > best[0]: best = (sc, m)
            if not best: rapporto.append("MANCA immagine: %s / %s" % (slug, t)); continue
            elenco.append((t, BR[tp], v, sl, n, CHI_ALTRI.get(slug, {}).get(t, CHI_DEF[slug]), best[1]["f"], "", best[1]["tagliata"]))
    for k, (t, tipo, v, sl, n, chi, src, en_txt, tagl) in enumerate(elenco):
        cid = "unmatchedt_it_%s_%02d" % (slug, k)
        salva(riti(src), cid)
        c = {"nome": t, "tipo": tipo, "val": v, "slancio": sl, "chi": chi, "testo": pulisci(corpo.get(os.path.basename(src), "")), "fx": [], "da_completare": False,
             "immagine": "carte/%s.dat" % cid, "scheda_verificata": True, "solo_valori": True, "lingua": "it"}
        if dorso: c["dorso"] = dorso
        if en_txt:
            fx = traduci(en_txt)
            if fx is not None and fx != [] and "gioco" not in [x["quando"] for x in fx]:
                c["fx"] = fx; c["solo_valori"] = False; c["effetti_compilati"] = True
            elif fx == []: c["solo_valori"] = False
        if tagl: rapporto.append("carta tagliata in basso: %s / %s" % (slug, t))
        d["carte"][cid] = c; mazzo.append({"c": cid, "n": n})
    tot = sum(m["n"] for m in mazzo)
    if tot != 30: rapporto.append("ATTENZIONE %s: %d copie" % (slug, tot))
    gre = []
    if comp: gre = [{"nome": comp[0], "pv": comp[1], "n": comp[2]}] + ([{"distanza": True}] if False else [])
    if comp and comp[3]: gre[0]["distanza"] = True
    f.update({"nome": nome, "mov": mov, "eroe": {"nome": nome, "pv": pv, **({"distanza": True} if dist else {})}, "gregari": gre,
              "abilita": [{"nome": a, "quando": "passiva", "fai": [], "testo": t} for a, t in abil], "mazzo": mazzo,
              "stile": "Carte italiane dalle scansioni nitide (valori, tipo, slancio e copie letti dalle carte). Le abilità speciali sono scritte sulla scheda ma non sono ancora automatiche.",
              "da_completare": False, "pv_verificato": True, "scheda_verificata": True, "carte_it": True})
    f.pop("effetti_completi", None)
    for c in vecchie:
        if c in d["carte"] and not any(c in [m["c"] for m in x["mazzo"]] for kk, x in d["combattenti"].items()):
            os.path.exists(os.path.join(base, d["carte"][c].get("immagine", "x"))) and None
            del d["carte"][c]
    rapporto.append("%s: %d carte uniche, %d copie, fx automatici su %d" % (slug, len(mazzo), tot, sum(1 for m in mazzo if d["carte"][m["c"]]["fx"])))
json.dump(d, open(esp, "w"), ensure_ascii=False, indent=1)
print("\n".join(rapporto))
