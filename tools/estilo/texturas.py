"""Arma las texturas del estilo anime a partir de lo bajado de FreeStylized (ver LICENCIAS.md).
Uso: python3 tools/estilo/texturas.py CARPETA_BAJADA TRAZOS.png
  CARPETA/fs/x/<material>/*color*.png y CARPETA/sky/p/sky_<n>_2k.png
Cada canal guarda el valor de un material (0,5 = color base); el color lo pone el sombreador."""
import glob, sys
import numpy as np
from PIL import Image, ImageFilter
D, TR = sys.argv[1], sys.argv[2]
OUT = "assets/estilo/"

def src(m):
    f = [x for x in glob.glob(f"{D}/fs/x/{m}/*") if any(k in x.lower() for k in ("basecolor", "_color", "diff"))]
    return Image.open(f[0]).convert("RGB").resize((1024, 1024), Image.LANCZOS)

def val(im, contraste=1.0, plano=0.0):
    a = np.asarray(im).astype(np.float32) / 255 @ np.array([.3, .59, .11], np.float32)
    if plano > 0:      # quita manchas grandes, que delatan la repeticion
        b = np.asarray(Image.fromarray((np.tile(a, (3, 3)) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(150))).astype(np.float32)[1024:2048, 1024:2048] / 255
        a = a - (b - b.mean()) * plano
    a = (a - a.mean()) / max(a.std(), 1e-4)
    return np.clip(.5 + a * .155 * contraste, 0, 1)

def junta(nombre, c):
    im = Image.merge("RGBA", [Image.fromarray((x * 255).round().astype(np.uint8)) for x in c]); im.save(OUT + nombre + ".png"); print(nombre, [round(float(x.mean()), 3) for x in c])

tr = np.asarray(Image.open(TR).convert("RGB").resize((1024, 1024), Image.LANCZOS)).astype(np.float32) / 255
tr0 = np.clip(.5 + (tr[..., 0] - tr[..., 0].mean()) / tr[..., 0].std() * .15, 0, 1)
tr1 = np.clip(.5 + (tr[..., 1] - tr[..., 1].mean()) / tr[..., 1].std() * .15, 0, 1)
junta("pint_pared", [np.clip(tr0 * .5 + val(src("concrete_wall_02")) * .3 + val(src("plaster_wall_01"), 1, .8) * .2, 0, 1), val(src("bricks_wall_04"), 1, .8), val(src("metal_roof_01"), 1, .8), val(src("roof_tiles_02"), 1, .8)])
junta("pint_piso", [np.clip(tr1 * .5 + val(src("concrete_wall_05"), .8, 1) * .5, 0, 1), val(src("ground_tiles_02"), 1, .8), val(src("grass_06"), 1, .9), val(src("ground_tiles_09"), 1, .8)])

# Cielos: solo la mitad de arriba, estirada (la altura va con raiz) para que las nubes cercanas al horizonte tengan definicion
for nombre, n in (("cielo_dia", 101), ("cielo_tarde", 129), ("cielo_noche", 98)):
    a = np.asarray(Image.open(f"{D}/sky/p/sky_{n}_2k.png").convert("RGB")).astype(np.float32); h, w, _ = a.shape
    if nombre == "cielo_dia":      # las nubes vienen beige: a blanco
        l = (a @ np.array([.3, .55, .15], np.float32))[..., None]; k = np.clip((a[..., :1] - a[..., 2:]) / 60 + .35, 0, 1) * .75
        a = np.clip(a * (1 - k) + (l * np.array([1.12, 1.12, 1.15], np.float32) + np.array([4, 6, 14], np.float32)) * k, 0, 255)
    H = 768; v = np.arange(H) / (H - 1)            # 0 = horizonte
    fila = np.clip((.5 - .5 * v ** 1.35) * h - 1.5, 0, h / 2 - 1); i = np.floor(fila).astype(int); f = (fila - i)[:, None, None]
    b = a[i] * (1 - f) + a[np.minimum(i + 1, h // 2 - 1)] * f
    k = 64; r = np.linspace(0, 1, k)[None, :, None]; b[:, -k:] = b[:, -k:] * (1 - r) + b[:, :1] * r * .5 + b[:, -k:] * r * .5      # costura
    Image.fromarray(b[::-1].clip(0, 255).astype(np.uint8)).save(OUT + nombre + ".webp", quality=93, method=6)
