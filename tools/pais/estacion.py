"""Estacion de servicio de los paradores: toma el modelo «Gas station» de Elbolilloduro (Sketchfab, CC BY 4.0) y escribe
assets/pais/estacion.glb y assets/pais/estacion_c.webp (una foto por capa). Saca el paisaje, separa techo, tienda, baños y cartel,
abre las puertas, pone los carteles en japones y borronea los envases.   python3 -I tools/pais/estacion.py <modelo.glb> <NotoSansJP-Bold.otf>
La fuente (Noto Sans JP, OFL) es solo para dibujar los carteles; la recortada del juego no trae todas las letras."""
import io, json, os, struct, sys
import numpy as np
from collections import defaultdict
from PIL import Image, ImageDraw, ImageFont, ImageOps, ImageFilter
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
b = open(sys.argv[1], "rb").read(); n = struct.unpack("<I", b[12:16])[0]; d = json.loads(b[20:20 + n]); bb = b[28 + n:]
CT = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}; NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
LADO = 384; COLS = 8
FUERA = {"Tree_01", "Tree", "Bush", "Background", "Background_01", "Ground", "Road", "AsphaltDamaged", "Checker", "Fusible"}
PUERTAS = {"Door_03", "Door_01", "Dispenser", "Management_008"}
BORRAR = {"Foods_01", "Foods_02", "Foods_03", "Foods_04", "Foods_07", "Sweets_others", "Deposit", "Others", "Refrigerador", "Refrigerador_01", "Refrigerador_02", "Trash"}
BRILLA = {"Light": 1.0, "Sign": 0.35, "6twelve.001": 0.6, "6twelve_Sign": 0.3, "Refrigerador": 0.45, "Refrigerador_01": 0.45, "Refrigerador_02": 0.45, "Toilets_Sing": 0.4}
MURO = {"Plaster", "BrickSmallPainted", "Concrete", "Concrete_01", "Brick", "TilesPlain", "Refrigerador", "Refrigerador_01", "Refrigerador_02", "Asphalt", "Glass", "Bathrooms", "Metal_01", "Roof_tiles"}
CAJA = {"Shelving", "Fuel_pump", "Fridge", "material", "Trash", "Marble", "Metal"}

def acc(i):
    a = d["accessors"][i]; v = d["bufferViews"][a["bufferView"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    t = np.dtype(CT[a["componentType"]]); c = NC[a["type"]]
    return np.ndarray((a["count"], c), t, bb, o, (v.get("byteStride", t.itemsize * c), t.itemsize)).copy()

def mat(x):
    if "matrix" in x: return np.array(x["matrix"]).reshape(4, 4).T
    m = np.eye(4); X, Y, Z, W = x.get("rotation", [0, 0, 0, 1])
    m[:3, :3] = np.array([[1 - 2 * (Y * Y + Z * Z), 2 * (X * Y - Z * W), 2 * (X * Z + Y * W)], [2 * (X * Y + Z * W), 1 - 2 * (X * X + Z * Z), 2 * (Y * Z - X * W)], [2 * (X * Z - Y * W), 2 * (Y * Z + X * W), 1 - 2 * (X * X + Y * Y)]]) * np.array(x.get("scale", [1, 1, 1]))
    m[:3, 3] = x.get("translation", [0, 0, 0]); return m

piezas = []
def rec(i, p, nm):
    x = d["nodes"][i]; m = p @ mat(x)
    if "mesh" in x:
        for pr in d["meshes"][x["mesh"]]["primitives"]:
            at = pr["attributes"]; P = acc(at["POSITION"]) @ m[:3, :3].T + m[:3, 3]; N = acc(at["NORMAL"]) @ np.linalg.inv(m[:3, :3]); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
            U = acc(at["TEXCOORD_0"]) if "TEXCOORD_0" in at else np.zeros((len(P), 2)); I = acc(pr["indices"]).reshape(-1, 3).astype(np.int64)
            if np.linalg.det(m[:3, :3]) < 0: I = I[:, ::-1]
            piezas.append((nm, d["materials"][pr["material"]]["name"], P, N, U, I))
    for c in x.get("children", []): rec(c, m, x.get("name") or nm)
for r in d["scenes"][d.get("scene", 0)]["nodes"]: rec(r, np.eye(4), "")

# ------------------------------------------------------------ fotos
def letra(t, s, c, al, fondo=None):      # texto centrado en un cuadro
    im = Image.new("RGBA", al, fondo or (0, 0, 0, 0)); f = ImageFont.truetype(sys.argv[2], s)
    ImageDraw.Draw(im).text((al[0] / 2, al[1] / 2), t, font=f, fill=c, anchor="mm"); return im

def foto(m):
    t = m.get("pbrMetallicRoughness", {}).get("baseColorTexture"); v = d["bufferViews"][d["images"][d["textures"][t["index"]]["source"]]["bufferView"]]
    im = Image.open(io.BytesIO(bb[v["byteOffset"]:v["byteOffset"] + v["byteLength"]])).convert("RGB"); k = m["name"]
    if k in BORRAR: im = im.resize((max(64, im.width // 3), max(64, im.height // 3)), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.7))
    if k.startswith("Refrigerador"):      # las etiquetas se parecian a gaseosas de verdad: otro color y sin letras
        h, q, v = im.resize((64, 170), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.8)).convert("HSV").split()
        im = Image.merge("HSV", (h.point(lambda t: (t + 78) % 256), q.point(lambda t: int(t * 0.8)), v)).convert("RGB")
    if k == "6twelve.001":
        im = Image.new("RGB", (512, 512), "#1f5fae"); q = ImageDraw.Draw(im); q.rounded_rectangle((38, 38, 474, 474), 40, outline="white", width=14)
        for t, s, y in [("道の駅", 132, 200), ("営業中", 74, 350)]: im.paste(l := letra(t, s, "white", (420, 150)), (46, y - 75), l)
        im = ImageOps.flip(im)
    if k == "6twelve_Sign":
        im = im.resize((1024, 1024)); im = ImageOps.flip(im); q = ImageDraw.Draw(im)      # en la hoja va cabeza abajo
        q.rectangle((376, 376, 652, 648), fill="#1f5fae"); im.paste(l := letra("道の駅", 82, "white", (276, 120)), (376, 400), l); im.paste(l := letra("24h", 74, "white", (276, 110)), (376, 520), l)
        q.rectangle((376, 648, 652, 720), fill="#2b2c30")
        for i, (t, p) in enumerate([("ガソリン", "168"), ("ハイオク", "179"), ("軽油", "148")]):
            y = 722 + i * 96; q.rectangle((376, y, 652, y + 88), fill="#0f97a6"); q.rectangle((520, y + 8, 644, y + 80), fill="#1a1a1c")
            im.paste(l := letra(t, 34, "white", (144, 80)), (376, y + 4), l); im.paste(l := letra(p, 60, "#ff6a2a", (124, 72)), (520, y + 8), l)
        im = ImageOps.flip(im)
    if k == "material":
        im = im.resize((512, 512)); q = ImageDraw.Draw(im); c = im.getpixel((200, 200)); q.rectangle((290, 0, 410, 48), fill=c); q.rectangle((90, 290, 150, 474), fill=c)
        im.paste(l := letra("氷", 44, "#c0202c", (120, 48)), (290, 0), l); im.paste(l := letra("氷", 60, "#c0202c", (70, 90)), (86, 330), l)
    if k == "Toilets_Sing":
        im = im.resize((256, 512)); q = ImageDraw.Draw(im); q.rectangle((40, 216, 216, 276), fill=im.getpixel((20, 250))); im.paste(l := ImageOps.flip(letra("お手洗い", 46, "white", (220, 60))), (18, 216), l)
    if k == "Management": im = im.filter(ImageFilter.GaussianBlur(0.8))
    return im.resize((LADO, LADO), Image.LANCZOS)

usa = [m for m in d["materials"] if m["name"] not in FUERA | {"Glass", "Emissor_Verde"}]
capa = {m["name"]: i for i, m in enumerate(usa)}; filas = (len(usa) + COLS - 1) // COLS
hoja = Image.new("RGB", (LADO * COLS, LADO * filas))
for i, m in enumerate(usa): hoja.paste(foto(m), (LADO * (i % COLS), LADO * (i // COLS)))
hoja.save(R + "/assets/pais/estacion_c.webp", quality=88, method=6)

# ------------------------------------------------------------ malla
CORRE = {"techo": (-20.25, -18.85), "tienda": (1.5, -4.0), "banos": (-1.7, -7.0), "cartel": (9.8, -16.55)}
def grupo(P):
    c = (P.min(0) + P.max(0)) / 2
    return "cartel" if c[2] > 14 else "techo" if c[2] > -8 else "banos" if c[0] > 19 else "tienda"
g = defaultdict(list); choque = []
CUBO = np.array([[0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7], [0, 1, 5], [0, 5, 4], [2, 3, 7], [2, 7, 6], [1, 2, 6], [1, 6, 5], [0, 4, 7], [0, 7, 3]])
for nm, mt, P, N, U, I in piezas:
    if mt in FUERA or nm in PUERTAS or mt == "Emissor_Verde": continue
    k = grupo(P); dx, dz = CORRE[k]
    ad = ((P[:, 0] > -1.36) & (P[:, 0] < 10.36) & (P[:, 2] > -28.5) & (P[:, 2] < -14.26) & (P[:, 1] < 4.02)) | ((P[:, 0] > 20.8) & (P[:, 0] < 25.1) & (P[:, 2] > -21.6) & (P[:, 2] < -14.1) & (P[:, 1] < 3.32))
    P = P + np.array([dx, 0, dz])
    if mt in MURO: choque.append(P[I].reshape(-1, 3))
    elif mt in CAJA:
        a, z = P.min(0), P.max(0); choque.append(np.array([[a[0], a[1], a[2]], [z[0], a[1], a[2]], [z[0], a[1], z[2]], [a[0], a[1], z[2]], [a[0], z[1], a[2]], [z[0], z[1], a[2]], [z[0], z[1], z[2]], [a[0], z[1], z[2]]])[CUBO].reshape(-1, 3))
    if k == "cartel":      # solo traia los precios de un lado: se repite del otro
        f = I[(P[I].mean(1)[:, 1] > 4) & (N[I].mean(1)[:, 0] > 0.9)]; o = len(P); m = f.reshape(-1); g3 = np.array([-1, 1, -1])
        P = np.concatenate([P, P[m] * g3 - [0.05, 0, 0]]); N = np.concatenate([N, N[m] * g3]); U = np.concatenate([U, U[m]]); ad = np.concatenate([ad, ad[m]]); I = np.concatenate([I, np.arange(len(m)).reshape(-1, 3) + o])
    s = "vidrio" if mt == "Glass" else k if not mt.startswith(("Foods", "Sweets", "Pack", "Others", "Sanitary", "Coffee", "ice_")) else k + "_menudo"
    C = np.zeros((len(P), 4)); C[:, 0] = BRILLA.get(mt, 0.0); C[:, 1] = ad; C[:, 3] = 1
    if s == "vidrio": C[:] = 1
    g[s].append((P, N, U, np.tile([capa.get(mt, 0) + 0.5, 0.0], (len(P), 1)), C, I))
bufs = []; vis = []; ac = []; me = []; nod = []
def pon(a, t, tipo, lim=False):
    raw = a.astype(t).tobytes(); raw += b"\0" * (-len(raw) % 4); vis.append({"buffer": 0, "byteOffset": sum(map(len, bufs)), "byteLength": len(raw)}); bufs.append(raw)
    x = {"bufferView": len(vis) - 1, "componentType": {"<f4": 5126, "<u4": 5125}[t], "count": len(a), "type": tipo}
    if lim: x["min"] = a.min(0).tolist(); x["max"] = a.max(0).tolist()
    ac.append(x); return len(ac) - 1
for k, l in sorted(g.items()):
    o = 0; ix = []
    for q in l: ix.append(q[5] + o); o += len(q[0])
    A = [np.concatenate([q[j] for q in l]).astype("f4") for j in range(5)]; I = np.concatenate(ix)
    at = {"POSITION": pon(A[0], "<f4", "VEC3", True), "NORMAL": pon(A[1], "<f4", "VEC3"), "TEXCOORD_0": pon(A[2], "<f4", "VEC2"), "TEXCOORD_1": pon(A[3], "<f4", "VEC2"), "COLOR_0": pon(A[4], "<f4", "VEC4")}
    me.append({"name": k, "primitives": [{"attributes": at, "indices": pon(I.reshape(-1), "<u4", "SCALAR")}]}); nod.append({"name": k, "mesh": len(me) - 1}); print("%-14s %6d caras %6d puntos" % (k, len(I), len(A[0])), A[0].min(0).round(1), A[0].max(0).round(1))
F = np.concatenate(choque).astype("f4"); open(R + "/assets/pais/estacion_choque.bin", "wb").write((np.round(F * 200)).astype("<i2").tobytes()); print("choque", len(F) // 3, "caras")
js = {"asset": {"version": "2.0", "copyright": "Gas station, Elbolilloduro, CC BY 4.0, modificado"}, "scene": 0, "scenes": [{"nodes": list(range(len(nod)))}], "nodes": nod, "meshes": me, "accessors": ac, "bufferViews": vis, "buffers": [{"byteLength": sum(map(len, bufs))}]}
j = json.dumps(js, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4); B = b"".join(bufs)
open(R + "/assets/pais/estacion.glb", "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(B)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(B), b"BIN\0") + B)
print("capas", len(usa), "hoja %dx%d" % hoja.size, "filas", filas)
