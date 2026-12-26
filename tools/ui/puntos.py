#!/usr/bin/env python3
"""Baja los puntos suspensivos de Shippori Mincho al renglon: la letra es japonesa y los dibuja a media altura, que en español queda mal.
Los arma con tres puntos finales de la misma letra. Necesita fonttools y brotli. Uso: puntos.py (se puede correr de nuevo sin efecto)."""
import os
from fontTools.ttLib import TTFont
from fontTools.pens.ttGlyphPen import TTGlyphPen
P = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "fonts", "shippori-mincho-600.woff2")
t = TTFont(P); c = t.getBestCmap(); g = t.getGlyphSet(); punto, tres = c[0x2E], c[0x2026]
paso = round(t["hmtx"][punto][0] * 1.02); pen = TTGlyphPen(g)
for i in range(3): pen.addComponent(punto, (1, 0, 0, 1, i * paso, 0))
n = pen.glyph(); n.recalcBounds(t["glyf"]); t["glyf"][tres] = n; t["hmtx"][tres] = (paso * 3, n.xMin)
if "GSUB" in t:      # que ninguna variante automatica lo cambie por el del medio
    for l in t["GSUB"].table.LookupList.Lookup:
        for s in l.SubTable:
            m = getattr(getattr(s, "ExtSubTable", s), "mapping", None)
            if m: m.pop(tres, None)
t.save(P + ".n"); os.replace(P + ".n", P); print("listo", paso * 3)
