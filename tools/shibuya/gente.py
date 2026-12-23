"""Etapa 8. Multitud: una lamina por persona (ropa, cara y pelo ya tenidos) para la version liviana que se anima en la placa.
Uso: python3 tools/shibuya/gente.py    La malla y los huesos los hornea despues tests/dev/bake_people.tscn."""
import json, numpy as np
from PIL import Image
D, O = 'assets/people/', 'assets/shibuya/gente/'
SK = {'claro': (0.72, 0.42, 0.29), 'medio': (0.62, 0.33, 0.21), 'tostado': (0.54, 0.27, 0.16)}
H = {'negro': (0.008, 0.007, 0.007), 'castano': (0.030, 0.014, 0.008), 'te': (0.075, 0.032, 0.014), 'miel': (0.17, 0.080, 0.030), 'rosa': (0.55, 0.06, 0.22), 'plata': (0.45, 0.45, 0.5), 'azul': (0.03, 0.09, 0.45), 'gris': (0.28, 0.28, 0.29)}
# ropa, cara, piel, pelo
P = [('Male_Adult_01', 'Male_Adult_01', 'claro', 'negro'), ('Male_Adult_04', 'Male_Adult_09', 'claro', 'te'), ('Male_Adult_06', 'Male_Adult_06', 'medio', 'negro'), ('Business_Male_01', 'Business_Male_01', 'claro', 'negro'), ('Male_Adult_12', 'Male_Adult_08', 'medio', 'castano'), ('Male_Adult_17', 'Male_Adult_04', 'claro', 'plata'),
     ('Female_Adult_01', 'Female_Adult_01', 'claro', 'negro'), ('Female_Adult_07', 'Female_Adult_08', 'claro', 'miel'), ('Female_Adult_09', 'Female_Adult_09', 'medio', 'castano'), ('Business_Female_01', 'Business_Female_01', 'claro', 'negro'), ('Female_Adult_13', 'Female_Adult_13', 'claro', 'rosa'), ('Female_Adult_15', 'Female_Adult_17', 'claro', 'te')]
lin = lambda a: np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4)
srgb = lambda a: np.where(a <= .0031308, a * 12.92, 1.055 * np.clip(a, 1e-9, None) ** (1 / 2.4) - .055)
L = np.array([.3, .59, .11])


def img(n, s, mode='RGB'):
    return np.asarray(Image.open(D + n).convert(mode).resize((s, s), Image.LANCZOS), float) / 255


def dye(c, ref, to, k):
    l = (c @ L) / max(np.dot(ref, L), .012)
    return c * (1 - k[..., None]) + np.array(to) * np.clip(.2 + .8 * l, .15, 2.4)[..., None] * k[..., None]


out = []
for i, (o, f, sk, hr) in enumerate(P):
    jo, jf = json.load(open(D + o + '.json')), json.load(open(D + f + '.json'))
    skin, hair = np.array(SK[sk]), np.array(H[hr])
    A = np.zeros((512, 768, 4)); A[..., 3] = 1
    c, m = lin(img(o + '_body_c.jpg', 512)), img(o + '_body_m.png', 512, 'RGBA')
    c = c + (c / np.array(jo['bskin']) * skin - c) * m[..., :1]
    A[:512, :512, :3] = c; A[:512, :512, 3] = 1 - .4 * m[..., 1]          # el alfa lleva la zona de la ropa de arriba
    c, m = lin(img(f + '_head_c.jpg', 256)), img(f + '_head_m.png', 256, 'RGBA')
    c = c + (c / np.array(jf['skin']) * skin - c) * m[..., :1]
    A[:256, 512:, :3] = dye(c, jf['hair'], hair, m[..., 1])
    try:
        h = img(f + '_hair_c.png', 256, 'RGBA'); l = (lin(h[..., :3]) @ L) / max(np.dot(jf['hair'], L), .012)
        A[256:, 512:, :3] = hair * np.clip(l, .3, 2.2)[..., None]; A[256:, 512:, 3] = h[..., 3]
    except FileNotFoundError: A[256:, 512:, 3] = 0
    A[..., :3] = srgb(np.clip(A[..., :3], 0, 1))
    Image.fromarray((np.clip(A, 0, 1) * 255 + .5).astype(np.uint8)).save(f'{O}{i:02d}.png')
    out.append(dict(outfit=o, face=f, sex='m' if i < 6 else 'f', hair=f if A[256:, 512:, 3].max() > 0 else ''))
json.dump(out, open(O + 'gente.json', 'w'), indent=1)
print(len(out))
