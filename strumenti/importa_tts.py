#!/usr/bin/env python3
"""Importatore universale da Tabletop Simulator.

Legge un modulo TTS (.ttsmod, .zip, oppure il JSON di un salvataggio con accanto la cartella delle
immagini) e ne ricava un'espansione nel formato del gioco, SOLO in locale:

  python3 strumenti/importa_tts.py "modulo.ttsmod" --nome "La mia espansione"

Che cosa fa:
  - trova il JSON del modulo e scorre tutti gli oggetti, anche dentro sacchetti e stati;
  - per ogni mazzo ritaglia le singole carte dal foglio (NumWidth x NumHeight), senza ridisegnare
    né ridimensionare nulla: ogni carta conserva i pixel, le proporzioni e la risoluzione originali;
  - salva i dorsi (uno per mazzo, o uno per carta se il mazzo ha dorsi diversi);
  - salva le immagini di pedine, tessere e plance come ritratti e mappe;
  - raggruppa tutto per contenitore: ogni sacchetto di primo livello diventa un combattente
    (o un gruppo) e le sue carte ne formano il mazzo, con le copie contate;
  - scrive espansione.json con una voce per ogni carta, combattente e mappa.

Che cosa NON può fare: leggere i numeri stampati sulle carte. Le carte importate nascono con
"da_completare": true; tipo, valore, slancio ed effetti si inseriscono dall'Editor del gioco oppure
tutti insieme con un file di valori (--valori valori.json: nome della carta -> campi).

La cartella di destinazione predefinita è quella dei dati locali del gioco (user://importati):
non fa parte del repository e non viene mai pubblicata. Usa solo materiale che hai il diritto di usare.
"""
import argparse, io, json, os, re, sys, zipfile
from collections import OrderedDict

try:
    from PIL import Image
    Image.MAX_IMAGE_PIXELS = None
except ImportError:
    sys.exit("Serve Pillow: pip3 install pillow")

IMMAGINI = (".png", ".jpg", ".jpeg", ".webp", ".bmp", ".tga")


def pulisci(url):
    """TTS salva i file col nome dell'indirizzo, tolti i caratteri che non sono lettere o cifre."""
    return re.sub(r"[^A-Za-z0-9]", "", url or "")


def slug(testo, riserva="voce"):
    s = re.sub(r"[^a-z0-9]+", "_", (testo or "").lower()).strip("_")
    return s[:40] or riserva


class Sorgente:
    """Un modulo: il JSON e un modo per trovare le immagini a partire dall'indirizzo."""

    def __init__(self, percorso):
        self.zip = None
        self.file = {}
        if zipfile.is_zipfile(percorso):
            self.zip = zipfile.ZipFile(percorso)
            nomi = self.zip.namelist()
            js = [n for n in nomi if n.lower().endswith(".json")]
            if not js:
                sys.exit("Nel modulo non c'è nessun file JSON.")
            principale = max(js, key=lambda n: self.zip.getinfo(n).file_size)
            self.dati = json.loads(self.zip.read(principale).decode("utf-8-sig", "replace"))
            for n in nomi:
                if n.lower().endswith(IMMAGINI):
                    self.file[pulisci(os.path.splitext(os.path.basename(n))[0])] = n
        else:
            self.dati = json.load(open(percorso, encoding="utf-8-sig"))
            base = os.path.dirname(os.path.abspath(percorso))
            for radice, _, nomi in os.walk(base):
                for n in nomi:
                    if n.lower().endswith(IMMAGINI):
                        self.file[pulisci(os.path.splitext(n)[0])] = os.path.join(radice, n)
        self.cache = {}

    def immagine(self, url):
        k = pulisci(url)
        if not k:
            return None
        if k in self.cache:
            return self.cache[k]
        nome = self.file.get(k)
        if nome is None:  # qualche esportatore accorcia i nomi: prova con la coda dell'indirizzo
            for kk, vv in self.file.items():
                if len(kk) > 12 and (k.endswith(kk) or kk.endswith(k)):
                    nome = vv
                    break
        img = None
        if nome is not None:
            try:
                dati = self.zip.read(nome) if self.zip else open(nome, "rb").read()
                img = Image.open(io.BytesIO(dati))
                img.load()
            except Exception as e:  # immagine rovinata: si salta, non si ferma tutto
                print("  immagine illeggibile:", nome, e)
                img = None
        self.cache = {k: img}  # si tiene in memoria un solo foglio alla volta
        return img


def scorri(oggetti, percorso=(), mazzo=None):
    """Tutti gli oggetti del modulo, con i nomi dei contenitori che li racchiudono
    e, per le carte dentro un mazzo, la descrizione dei fogli del mazzo."""
    for o in oggetti or []:
        yield o, percorso, mazzo
        nome = (o.get("Nickname") or "").strip()
        dentro = percorso + ((nome,) if nome else ())
        yield from scorri(o.get("ContainedObjects"), dentro, o.get("CustomDeck") if o.get("Name", "").startswith("Deck") else None)
        stati = o.get("States")
        if isinstance(stati, dict):
            yield from scorri(list(stati.values()), percorso, mazzo)


_INIZIO = __import__("time").time()
BUDGET = float(os.environ.get("IMPORTA_BUDGET", "0"))  # secondi; 0 = nessun limite (si riprende rilanciando)


def salva(img, percorso, qualita):
    os.makedirs(os.path.dirname(percorso), exist_ok=True)
    if os.path.exists(percorso) and os.path.getsize(percorso) > 0:
        return  # già salvato in un giro precedente
    if BUDGET and __import__("time").time() - _INIZIO > BUDGET:
        sys.exit(75)  # tempo finito: rilancia lo stesso comando per riprendere
    if img.mode not in ("RGB", "RGBA"):
        img = img.convert("RGBA" if "A" in img.getbands() or img.mode == "P" else "RGB")
    tmp = percorso + ".tmp"
    img.save(tmp, "WEBP", quality=qualita, method=4)
    os.replace(tmp, percorso)


def importa(args):
    src = Sorgente(args.modulo)
    nome_esp = args.nome or src.dati.get("SaveName") or os.path.splitext(os.path.basename(args.modulo))[0]
    id_esp = slug(args.id or nome_esp, "importata")
    dest = os.path.join(args.dest, id_esp)
    valori = json.load(open(args.valori, encoding="utf-8")) if args.valori else {}
    carte, gruppi, mappe, ritratti = OrderedDict(), OrderedDict(), OrderedDict(), OrderedDict()
    fogli_visti, dorsi_salvati = {}, {}
    conta = {"carte": 0, "copie": 0, "mancanti": 0, "pedine": 0, "mappe": 0}

    def carta(o, percorso, mazzi_padre):
        cid = int(o.get("CardID", 0))
        chiave, indice = str(cid // 100), cid % 100
        cd = (o.get("CustomDeck") or mazzi_padre or {}).get(chiave)
        if cd is None:
            return
        gruppo = percorso[0] if percorso else "Senza gruppo"
        idc = "%s_%s_%02d" % (id_esp[:10], chiave, indice)
        gruppi.setdefault(gruppo, OrderedDict())
        gruppi[gruppo][idc] = gruppi[gruppo].get(idc, 0) + 1
        conta["copie"] += 1
        if idc in carte:
            return
        foglio = src.immagine(cd.get("FaceURL"))
        nome = (o.get("Nickname") or "").strip() or "Carta %s-%d" % (chiave, indice + 1)
        voce = {"nome": nome, "tipo": "attacco", "val": 0, "slancio": 0, "chi": "tutti", "testo": (o.get("Description") or "").strip(),
                "fx": [], "da_completare": True, "origine": {"mazzo": chiave, "indice": indice, "contenitore": " / ".join(percorso)}}
        if foglio is None:
            conta["mancanti"] += 1
        else:
            nw, nh = int(cd.get("NumWidth", 10)), int(cd.get("NumHeight", 7))
            w, h = foglio.width / nw, foglio.height / nh
            col, riga = indice % nw, indice // nw
            ritaglio = foglio.crop((round(col * w), round(riga * h), round((col + 1) * w), round((riga + 1) * h)))
            salva(ritaglio, os.path.join(dest, "carte", idc + ".webp"), args.qualita)
            voce["immagine"] = "carte/%s.webp" % idc
            voce["origine"]["pixel"] = [ritaglio.width, ritaglio.height]
            if cd.get("UniqueBack"):
                retro = src.immagine(cd.get("BackURL"))
                if retro is not None:
                    rb = retro.crop((round(col * retro.width / nw), round(riga * retro.height / nh), round((col + 1) * retro.width / nw), round((riga + 1) * retro.height / nh)))
                    salva(rb, os.path.join(dest, "dorsi", idc + ".webp"), args.qualita)
                    voce["dorso"] = "dorsi/%s.webp" % idc
        if "dorso" not in voce and cd.get("BackURL"):
            kb = pulisci(cd["BackURL"])
            if kb not in dorsi_salvati:
                retro = src.immagine(cd["BackURL"])
                if retro is not None:
                    salva(retro, os.path.join(dest, "dorsi", "mazzo_%s.webp" % chiave), args.qualita)
                    dorsi_salvati[kb] = "dorsi/mazzo_%s.webp" % chiave
                else:
                    dorsi_salvati[kb] = ""
            if dorsi_salvati[kb]:
                voce["dorso"] = dorsi_salvati[kb]
        voce.update(valori.get(nome, {}))
        if nome in valori:
            voce.pop("da_completare", None)
        carte[idc] = voce
        conta["carte"] += 1

    for o, percorso, mazzo_padre in scorri(src.dati.get("ObjectStates")):
        tipo = o.get("Name", "")
        if tipo in ("Card", "CardCustom"):
            carta(o, percorso, mazzo_padre)
        elif tipo.startswith("Custom_") or tipo == "Figurine_Custom":
            url = (o.get("CustomImage") or {}).get("ImageURL")
            if not url or pulisci(url) in fogli_visti:
                continue
            fogli_visti[pulisci(url)] = True
            img = src.immagine(url)
            if img is None:
                continue
            nome = (o.get("Nickname") or "").strip() or tipo
            grande = tipo == "Custom_Board" or (img.width * img.height > args.soglia_mappa and img.width >= img.height)
            if grande:
                idm = "%s_%s" % (id_esp[:10], slug(nome, "mappa%d" % (len(mappe) + 1)))
                while idm in mappe:
                    idm += "b"
                salva(img, os.path.join(dest, "mappe", idm + ".webp"), args.qualita)
                mappe[idm] = {"nome": nome, "descrizione": "Arena importata: i nodi si disegnano dall'Editor, sopra l'immagine.", "tema": "fucina",
                              "immagine": "mappe/%s.webp" % idm, "da_completare": True, "zone": {"z1": {"nome": "Zona 1", "colore": "#b5562a"}},
                              "nodi": {"n1": {"x": 300, "y": 310, "zone": ["z1"], "vicini": ["n2"]}, "n2": {"x": 700, "y": 310, "zone": ["z1"], "vicini": ["n1"]}},
                              "partenze": ["n1", "n2"], "origine": {"pixel": [img.width, img.height]}}
                conta["mappe"] += 1
            else:
                gruppo = percorso[0] if percorso else nome
                idr = slug(nome, "pedina%d" % (len(ritratti) + 1))
                salva(img, os.path.join(dest, "pedine", idr + ".webp"), args.qualita)
                ritratti.setdefault(gruppo, []).append({"nome": nome, "file": "pedine/%s.webp" % idr})
                conta["pedine"] += 1
    # un combattente per ogni gruppo che ha delle carte
    combattenti = OrderedDict()
    for gruppo, voci in gruppi.items():
        idg = "%s_%s" % (id_esp[:10], slug(gruppo, "gruppo%d" % (len(combattenti) + 1)))
        while idg in combattenti:
            idg += "b"
        pedine = ritratti.get(gruppo, [])
        c = {"nome": gruppo, "motto": "", "colore": "#557799", "emblema": "scudo", "difficolta": 2, "mov": 2,
             "stile": "Combattente importato: completa punti vita, abilità e valori delle carte dall'Editor.",
             "ia": {"aggressivita": 1.0, "prudenza": 1.0, "distanza": 0}, "eroe": {"nome": gruppo, "pv": 14}, "gregari": [], "abilita": [],
             "mazzo": [{"c": k, "n": n} for k, n in voci.items()], "da_completare": True}
        if pedine:
            c["ritratto"] = pedine[0]["file"]
            c["eroe"]["nome"] = pedine[0]["nome"]
            if len(pedine) > 1:
                c["gregari"] = [{"nome": pedine[1]["nome"], "pv": 4, "n": max(1, len(pedine) - 1)}]
                c["ritratto_gregario"] = pedine[1]["file"]
        combattenti[idg] = c
    esp = {"id": id_esp, "nome": nome_esp, "autore": "importazione locale", "versione": 1,
           "descrizione": "Importata da Tabletop Simulator su questo dispositivo. Non viene pubblicata.",
           "carte": carte, "combattenti": combattenti, "mappe": mappe}
    os.makedirs(dest, exist_ok=True)
    json.dump(esp, open(os.path.join(dest, "espansione.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    open(os.path.join(dest, ".gdignore"), "w").close()
    print("Espansione «%s» in %s" % (nome_esp, dest))
    print("  carte diverse %(carte)d (copie in tutto %(copie)d), immagini non trovate %(mancanti)d, pedine %(pedine)d, mappe %(mappe)d" % conta)
    print("  combattenti:", ", ".join("%s (%d carte)" % (v["nome"], sum(x["n"] for x in v["mazzo"])) for v in combattenti.values()) or "nessuno")
    da_fare = sum(1 for v in carte.values() if v.get("da_completare"))
    if da_fare:
        print("  %d carte da completare (tipo, valore, slancio, effetti): Editor del gioco, oppure --valori." % da_fare)
    return esp, dest


def cartella_dati():
    casa = os.path.expanduser("~")
    if sys.platform == "darwin":
        base = os.path.join(casa, "Library", "Application Support", "Godot", "app_userdata")
    elif os.name == "nt":
        base = os.path.join(os.environ.get("APPDATA", casa), "Godot", "app_userdata")
    else:
        base = os.path.join(casa, ".local", "share", "godot", "app_userdata")
    return os.path.join(base, "Arena dei Duellanti", "importati")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description="Importa in locale un modulo di Tabletop Simulator.")
    p.add_argument("modulo", help="file .ttsmod / .zip, oppure il JSON del salvataggio")
    p.add_argument("--nome", help="nome dell'espansione")
    p.add_argument("--id", help="identificativo breve (solo lettere e cifre)")
    p.add_argument("--dest", default=cartella_dati(), help="cartella di destinazione (predefinita: dati locali del gioco)")
    p.add_argument("--valori", help="JSON con i valori delle carte: {\"Nome carta\": {\"tipo\": \"attacco\", \"val\": 4, ...}}")
    p.add_argument("--qualita", type=int, default=95, help="qualità WebP delle immagini salvate (predefinita 95)")
    p.add_argument("--soglia-mappa", dest="soglia_mappa", type=int, default=2_000_000, help="sopra questi pixel un'immagine larga è una mappa")
    importa(p.parse_args())
