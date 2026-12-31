"""Chiave (tipo, valore, slancio) di una faccia carta dalle immagini TTS 560x782: colore del nastro, cifre via OCR."""
import pytesseract, numpy as np
from PIL import Image, ImageOps
def cifra(im, box):
    c = np.asarray(im.crop(box).convert("RGB")).astype(int)
    bianco = (c.min(2) > 205)
    if bianco.sum() < 25: return None
    m = Image.fromarray(np.where(bianco, 0, 255).astype("uint8")).resize(((box[2]-box[0])*3, (box[3]-box[1])*3), Image.LANCZOS)
    m = ImageOps.expand(m, 30, 255)
    t = pytesseract.image_to_string(m, config="--psm 10 -c tessedit_char_whitelist=0123456789").strip()
    return int(t) if t.isdigit() else None
def tipo(im):
    r, g, b = [int(x) for x in np.asarray(im.convert("RGB").crop((34, 100, 46, 112))).reshape(-1, 3).mean(0)]
    if r > 200 and g > 150 and b < 140: return "str"
    if r > 150 and g < 90 and b < 100: return "att"
    if b > 140 and r < 90: return "dif"
    if b > 120 and r > 80 and g < 100: return "ver"
    return "?"
def chiave(path):
    im = Image.open(path).convert("RGB")
    return tipo(im), cifra(im, (55, 100, 100, 158)), cifra(im, (448, 462, 504, 518))
if __name__ == "__main__":
    import sys
    for p in sys.argv[1:]: print(p.split("/")[-1], chiave(p))
