#!/usr/bin/env python3
"""Deja las grabaciones (mp3) listas para el juego: sin silencios en las puntas, todas al mismo volumen, mono y livianas.
Uso: empaca.py <carpeta de originales>. Solo hace las que faltan o cambiaron; borra las que ya nadie dice."""
import json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
AQUI = os.path.dirname(os.path.abspath(__file__)); DEST = os.path.join(AQUI, "..", "..", "assets", "voces")
orig = sys.argv[1]; os.makedirs(DEST, exist_ok=True)
vale = set()
for x in json.load(open(os.path.join(AQUI, "ja.json"), encoding="utf-8")): vale |= {x["k"], x["k"] + "f"} if x["q"] == "yo" else {x["k"]}
def uno(k):
    a, b = f"{orig}/{k}.mp3", f"{DEST}/{k}.ogg"
    if not os.path.exists(a) or os.path.exists(b) and os.path.getmtime(b) >= os.path.getmtime(a): return 0
    corta = "silenceremove=start_periods=1:start_threshold=-46dB:start_silence=0.04"
    f = f"{corta},areverse,{corta.replace('0.04', '0.18')},areverse,highpass=f=70,loudnorm=I=-17:TP=-1.5:LRA=9,aresample=32000"
    r = subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", a, "-af", f, "-ac", "1", "-c:a", "libvorbis", "-q:a", "2.2", "-map_metadata", "-1", b], capture_output=True)
    if r.returncode: print(k, r.stderr.decode()[-200:]); return 0
    return 1
with ThreadPoolExecutor(4) as p: n = sum(p.map(uno, sorted(vale)))
for f in os.listdir(DEST):
    if f != "labios.json" and f.split(".")[0] not in vale: os.remove(os.path.join(DEST, f))
L = [f for f in os.listdir(DEST) if f.endswith(".ogg")]
print("nuevas", n, "| total", len(L), "de", len(vale), "|", round(sum(os.path.getsize(os.path.join(DEST, f)) for f in L) / 1e6, 1), "MB")
