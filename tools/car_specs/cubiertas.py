"""Rehace las cubiertas del Veneno: la reducción de triángulos las dejó con picos. Uso: python3 tools/car_specs/cubiertas.py <model.glb> <geometry.json> <salida.glb>"""
import json, math, os, struct, sys
import numpy as np

src, geo, dst = sys.argv[1:4]
b = open(src, "rb").read()
n = struct.unpack("<I", b[12:16])[0]
j, d = json.loads(b[20:20 + n]), bytearray(b[28 + n:])
g = json.load(open(geo))
DT = {5123: np.dtype("<u2"), 5125: np.dtype("<u4"), 5126: np.dtype("<f4")}


def lee(i, c):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; t = DT[a["componentType"]]
    o = v.get("byteOffset", 0) + a.get("byteOffset", 0); s = v.get("byteStride") or t.itemsize * c
    return np.ndarray((a["count"], c), t, bytes(d), o, (s, t.itemsize)).copy()


def guarda(x, tipo, blanco):
    while len(d) % 4: d.append(0)
    raw = x.tobytes()
    j["bufferViews"].append({"buffer": 0, "byteOffset": len(d), "byteLength": len(raw), "target": blanco}); d.extend(raw)
    a = {"bufferView": len(j["bufferViews"]) - 1, "componentType": 5126 if x.dtype == np.dtype("<f4") else 5125, "count": len(x), "type": tipo}
    if tipo == "VEC3": a |= {"min": x.min(0).tolist(), "max": x.max(0).tolist()}
    j["accessors"].append(a)
    return len(j["accessors"]) - 1


goma = next((i for i, m in enumerate(j["materials"]) if m["name"] == "LR_rubber"), None)
if goma is None:
    j["materials"].append({"name": "LR_rubber", "doubleSided": True, "pbrMetallicRoughness": {"baseColorFactor": [0.03, 0.03, 0.035, 1], "metallicFactor": 0, "roughnessFactor": 0.9}})
    goma = len(j["materials"]) - 1

for m in j["meshes"]:
    if not m["name"].startswith("Wheel"): continue
    t = "f" if "_F" in m["name"] else "r"
    R, w = g["radius_" + t], g["width_" + t] / 2
    pr = m["primitives"][0]
    p = lee(pr["attributes"]["POSITION"], 3)
    f = lee(pr["indices"], 1).reshape(-1, 3).astype("<u4")
    malo = ((np.hypot(p[:, 1], p[:, 2]) > R * 0.9) | (p[:, 0] > w * 1.08))[f].any(1)
    pr["indices"] = guarda(f[~malo].reshape(-1, 1), "SCALAR", 34963)
    seg = 40 if "LOD1" in m["name"] else 72
    per = [(-.80, .775), (-.95, .82), (-1, .89), (-.95, .955), (-.80, 1), (-.34, 1), (-.33, .982), (-.27, .982), (-.26, 1), (.26, 1), (.27, .982), (.33, .982), (.34, 1), (.80, 1), (.95, .955), (1, .89), (.95, .82), (.80, .775)]
    if seg == 40: per = [q for q in per if q[1] != .982]
    P, N, F = [], [], []
    for a, c in zip(per[:-1], per[1:]):      # cada franja con su normal, suave en los hombros
        k = len(P)
        for e in (a, c):
            nx, nr = -(c[1] - a[1]) * R, (c[0] - a[0]) * w
            i = per.index(e)
            if abs(e[0]) > .7:
                l, u = per[max(i - 1, 0)], per[min(i + 1, len(per) - 1)]
                nx, nr = -(u[1] - l[1]) * R, (u[0] - l[0]) * w
            h = math.hypot(nx, nr) or 1
            for s in range(seg + 1):
                q = s * math.tau / seg
                P.append((e[0] * w, e[1] * R * math.cos(q), e[1] * R * math.sin(q)))
                N.append((nx / h, nr / h * math.cos(q), nr / h * math.sin(q)))
        for s in range(seg):
            x, y = k + s, k + seg + 1 + s
            F += [x, x + 1, y, y, x + 1, y + 1]
    P, N, F = np.array(P, "<f4"), np.array(N, "<f4"), np.array(F, "<u4")
    v = P[F.reshape(-1, 3)]; cr = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0])
    if (cr * N[F.reshape(-1, 3)[:, 0]]).sum(1).mean() < 0: F = F.reshape(-1, 3)[:, ::-1].reshape(-1)
    m["primitives"] = [q for q in m["primitives"] if q["material"] != goma] + [{"attributes": {"POSITION": guarda(P, "VEC3", 34962), "NORMAL": guarda(N, "VEC3", 34962), "TEXCOORD_0": guarda(np.zeros((len(P), 2), "<f4"), "VEC2", 34962)}, "indices": guarda(F.reshape(-1, 1), "SCALAR", 34963), "material": goma}]
    print(m["name"], "sacados", int(malo.sum()), "goma", len(F) // 3)

while len(d) % 4: d.append(0)
j["buffers"][0]["byteLength"] = len(d)
h = json.dumps(j, separators=(",", ":")).encode(); h += b" " * (-len(h) % 4)
open(dst, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(h) + len(d)) + struct.pack("<I4s", len(h), b"JSON") + h + struct.pack("<I4s", len(d), b"BIN\0") + d)
