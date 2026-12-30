SOGLIA = 0.66
import json, sys, math
import cv2, numpy as np
from scipy import ndimage as ndi

def cerchi(img):
    H, W = img.shape[:2]
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    buio = (gray < 52).astype(np.float32)
    def risp(RR, sp=4):
        lato = int(2 * RR + 11)
        anello = np.zeros((lato, lato), np.float32)
        cv2.circle(anello, (lato // 2, lato // 2), int(round(RR)), 1.0, sp)
        anello /= anello.sum()
        return cv2.filter2D(buio, -1, anello, borderType=cv2.BORDER_CONSTANT)
    def contr(RR):
        return risp(RR) - 0.5 * (risp(RR * 0.72, 3) + risp(RR * 1.3, 3))
    punt = {}
    for RR in np.arange(0.016 * W, 0.05 * W, 2.0):
        r_ = contr(RR)
        mx = cv2.dilate(r_, np.ones((int(RR), int(RR)), np.uint8))
        pk = (r_ >= mx) & (r_ > 0.35)
        punt[RR] = float(r_[pk].sum())
    R = max(punt, key=punt.get)
    finer = {}
    for RR in np.arange(R - 2, R + 2.1, 1.0):
        r_ = contr(RR); mx = cv2.dilate(r_, np.ones((int(RR), int(RR)), np.uint8)); finer[RR] = float(r_[(r_ >= mx) & (r_ > 0.35)].sum())
    R = max(finer, key=finer.get)
    resp_tot = None
    for RR in (R - 1, R, R + 1):
        r_ = contr(RR)
        resp_tot = r_ if resp_tot is None else np.maximum(resp_tot, r_)
    resp = resp_tot.copy()
    m = int(R * 0.5)
    resp[:m] = 0; resp[-m:] = 0; resp[:, :m] = 0; resp[:, -m:] = 0
    fin = []
    while True:
        y, x = np.unravel_index(np.argmax(resp), resp.shape)
        if resp[y, x] < 0.30: break
        fin.append([float(x), float(y), R, float(resp[y, x])])
        cv2.circle(resp, (int(x), int(y)), int(1.6 * R), 0.0, -1)
    # completezza dell'anello: quasi tutti gli angoli devono avere un pixel scuro sul bordo
    ang = np.linspace(0, 2 * math.pi, 90, endpoint=False)
    buoni = []
    for cx, cy, r, q in fin:
        # affina il centro di +-3 px
        best = None
        for dx in (-3, 0, 3):
            for dy in (-3, 0, 3):
                hit = 0
                for a in ang:
                    ok_ = False
                    for rr in (r - 3, r - 1.5, r, r + 1.5, r + 3):
                        x, y = int(cx + dx + rr * math.cos(a)), int(cy + dy + rr * math.sin(a))
                        if 0 <= x < W and 0 <= y < H and gray[y, x] < 60: ok_ = True; break
                    hit += ok_
                if best is None or hit > best[0]: best = (hit, dx, dy)
        if best[0] / len(ang) >= SOGLIA:
            buoni.append([cx + best[1], cy + best[2], r, best[0] / len(ang)])
    # seconda passata: Hough a raggio bloccato per i cerchi scuri su fondo scuro
    blur = cv2.GaussianBlur(gray, (5, 5), 1.5)
    hc = cv2.HoughCircles(blur, cv2.HOUGH_GRADIENT, dp=1.1, minDist=int(1.5 * R), param1=60, param2=22, minRadius=int(R * 0.93), maxRadius=int(R * 1.07))
    if hc is not None:
        for cx, cy, r in hc[0]:
            if any(math.hypot(cx - b[0], cy - b[1]) < 1.5 * R for b in buoni): continue
            hit = 0; diff = 0
            for a in ang:
                best_ = 255
                for rr in (r - 3, r - 1.5, r, r + 1.5, r + 3):
                    x, y = int(cx + rr * math.cos(a)), int(cy + rr * math.sin(a))
                    if 0 <= x < W and 0 <= y < H: best_ = min(best_, int(gray[y, x]))
                xi, yi = int(cx + 0.78 * r * math.cos(a)), int(cy + 0.78 * r * math.sin(a))
                inn = int(gray[yi, xi]) if 0 <= xi < W and 0 <= yi < H else 0
                if best_ < 62 and inn - best_ > 10: hit += 1
            if hit / len(ang) >= 0.80:
                buoni.append([float(cx), float(cy), R, hit / len(ang)])
    return buoni, gray, R

def analizza(percorso, soglia=0.5):
    orig = cv2.imread(percorso); H0, W0 = orig.shape[:2]
    img = orig
    H, W = img.shape[:2]
    fin, gray, R = cerchi(img)
    lab = cv2.cvtColor(img, cv2.COLOR_BGR2LAB).astype(np.float32)
    # validazione: l'interno non deve essere scuro/nero né contenere molti pixel neri
    ok = []
    for c in fin:
        cx, cy, r, q = c
        m = np.zeros(gray.shape, np.uint8); cv2.circle(m, (int(cx), int(cy)), int(r * 0.75), 1, -1)
        g = gray[m > 0]
        if (g < 40).mean() < 0.35:
            ok.append(c)
    return ok, img, gray, R, lab

if __name__ == "__main__":
    ok, img, gray, R, lab = analizza(sys.argv[1])
    c = img.copy()
    for cx, cy, r, q in ok: cv2.circle(c, (int(cx), int(cy)), int(r), (0, 255, 255), 2)
    cv2.imwrite(sys.argv[2], c); print(len(ok), "cerchi R=", R)


def completa(percorso):
    ok, img, gray, R, lab = analizza(percorso)
    H, W = gray.shape
    n = len(ok)
    # ---- collegamenti
    mask = (gray < 80).astype(np.uint8)
    for cx, cy, r, q in ok:
        cv2.circle(mask, (int(cx), int(cy)), int(r * 1.07), 0, -1)
    dt = cv2.distanceTransform(mask, cv2.DIST_L2, 3)
    spesso = (dt > 0.30 * R).astype(np.uint8)
    spesso = cv2.dilate(spesso, np.ones((int(0.2 * R) | 1, int(0.2 * R) | 1), np.uint8))
    mask[spesso > 0] = 0
    lbl, nl = ndi.label(mask, structure=np.ones((3, 3)))
    area = np.bincount(lbl.ravel(), minlength=nl + 1)
    tocca = {}
    yy, xx = np.mgrid[0:H, 0:W]
    for i, (cx, cy, r, q) in enumerate(ok):
        x0, x1, y0, y1 = int(cx - 1.4 * r), int(cx + 1.4 * r), int(cy - 1.4 * r), int(cy + 1.4 * r)
        x0, y0 = max(0, x0), max(0, y0); x1, y1 = min(W, x1), min(H, y1)
        sub = lbl[y0:y1, x0:x1]
        d = np.hypot(xx[y0:y1, x0:x1] - cx, yy[y0:y1, x0:x1] - cy)
        zona = (d > 1.05 * r) & (d < 1.28 * r)
        for l, cnt in zip(*np.unique(sub[zona], return_counts=True)):
            if l and cnt >= 4 and area[l] >= 12:
                tocca.setdefault(int(l), []).append(i)
    vic = [set() for _ in range(n)]
    info = {}
    TOL = max(4, int(0.09 * R))
    def retta(i, j):
        a = np.array(ok[i][:2]); b = np.array(ok[j][:2]); d = np.linalg.norm(b - a)
        u = (b - a) / d; p = np.array([-u[1], u[0]])
        sc = 0; tot = 0
        for t in np.linspace(R * 1.1, d - R * 1.1, 20):
            base = a + u * t; m = 255
            for s in range(-TOL, TOL + 1):
                q = base + p * s; x, y = int(q[0]), int(q[1])
                if 0 <= x < W and 0 <= y < H: m = min(m, int(gray[y, x]))
            tot += 1; sc += m < 80
        return tot == 0 or sc / tot >= 0.8
    objs = ndi.find_objects(lbl)
    def estensione(l):
        sl = objs[l - 1]
        pts = np.argwhere(lbl[sl] == l).astype(np.float32)
        if len(pts) < 3: return 0.0, 1.0
        pts -= pts.mean(0)
        w, v = np.linalg.eigh(np.cov(pts.T))
        proj = pts @ v[:, 1]
        e = float(proj.max() - proj.min())
        return e, len(pts) / max(e, 1.0)
    wl = max(3.0, 2 * float(np.median(dt[(dt > 0.5)][::7])) if (dt > 0.5).any() else 6.0)
    def libero(i, j):
        a = np.array(ok[i][:2]); b = np.array(ok[j][:2]); d = np.linalg.norm(b - a); u = (b - a) / d
        for k in range(n):
            if k in (i, j): continue
            c = np.array(ok[k][:2]); t = float(np.dot(c - a, u))
            if 0 < t < d and abs(float(u[0] * (c - a)[1] - u[1] * (c - a)[0])) < 0.95 * R: return False
        return True
    for l, cs in tocca.items():
        cs = sorted(set(cs))
        if len(cs) == 2:
            i, j = cs; d = math.hypot(ok[i][0] - ok[j][0], ok[i][1] - ok[j][1]); gap = max(d - 2 * R, 0.2 * R)
            lung, spess = estensione(l)
            if d < 5.0 * R and lung <= 1.5 * gap + 0.6 * R and lung >= 0.5 * gap and spess <= 0.55 * R and libero(i, j) and retta(i, j):
                vic[i].add(j); vic[j].add(i); info[(min(i,j),max(i,j))] = ('c2', round(d/R,2), round(lung/gap,2), int(area[l]))
        elif len(cs) > 2:
            for a_ in range(len(cs)):
                for b_ in range(a_ + 1, len(cs)):
                    i, j = cs[a_], cs[b_]; d = math.hypot(ok[i][0] - ok[j][0], ok[i][1] - ok[j][1])
                    if d < 3.6 * R and libero(i, j) and retta(i, j): vic[i].add(j); vic[j].add(i); info[(min(i,j),max(i,j))] = ('cN', round(d/R,2), len(cs), int(area[l]))
    # ---- zone (colori)
    camp = []
    for cx, cy, r, q in ok:
        pts = []
        for a in np.linspace(0, 2 * math.pi, 16, endpoint=False):
            x, y = int(cx + 0.58 * r * math.cos(a)), int(cy + 0.58 * r * math.sin(a))
            pts.append(np.median(lab[max(0, y - 3):y + 4, max(0, x - 3):x + 4].reshape(-1, 3), 0))
        camp.append(np.array(pts))
    centri = []
    for P in camp:
        if P.std(0).max() < 11:
            col = P.mean(0)
            for i, c in enumerate(centri):
                if np.linalg.norm(c[0] / c[1] - col) < 24:
                    centri[i] = (c[0] + col, c[1] + 1); break
            else: centri.append((col.copy(), 1))
    pal = [c[0] / c[1] for c in centri]
    zone_nodo = []
    for P in camp:
        z = []
        for p in P:
            d = [np.linalg.norm(c - p) for c in pal]
            z.append(int(np.argmin(d)) if d and min(d) < 40 else -1)
        cn = {i: z.count(i) for i in set(z) if i >= 0}
        zone_nodo.append(sorted(i for i, k in cn.items() if k >= 3))
    colori = []
    for c in pal:
        bgr = cv2.cvtColor(np.uint8([[c]]), cv2.COLOR_LAB2BGR)[0][0]
        colori.append("#%02x%02x%02x" % (int(bgr[2]), int(bgr[1]), int(bgr[0])))
    return {"dim": [W, H], "R": R, "nodi": [{"x": c[0], "y": c[1], "r": c[2], "zone": zone_nodo[i], "vicini": sorted(vic[i])} for i, c in enumerate(ok)], "colori": colori, "info": {"%d-%d" % k: v for k, v in info.items()}}, img


def anteprima(d, img, dest):
    c = img.copy()
    for i, n in enumerate(d["nodi"]):
        for j in n["vicini"]:
            m = d["nodi"][j]; cv2.line(c, (int(n["x"]), int(n["y"])), (int(m["x"]), int(m["y"])), (255, 0, 255), 5)
    for i, n in enumerate(d["nodi"]):
        cv2.circle(c, (int(n["x"]), int(n["y"])), int(n["r"]), (0, 255, 255) if n["zone"] else (0, 0, 255), 3)
        t = "%d:%s" % (i, ",".join(map(str, n["zone"])))
        cv2.putText(c, t, (int(n["x"] - n["r"] * .5), int(n["y"])), cv2.FONT_HERSHEY_SIMPLEX, 1.0, (255, 255, 255), 5)
        cv2.putText(c, t, (int(n["x"] - n["r"] * .5), int(n["y"])), cv2.FONT_HERSHEY_SIMPLEX, 1.0, (0, 0, 0), 2)
    cv2.imwrite(dest, c)
