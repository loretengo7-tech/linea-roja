#!/usr/bin/env python3
"""Graba las voces japonesas de la historia con ElevenLabs (tools/voces/ja.json) y las deja livianas en assets/voces.
La clave NO va aca: en la nube la agrega el proxy; en una compu, exportar ELEVEN_KEY.
Uso: graba.py <carpeta de originales> <tope de creditos> [--solo=quien,quien] [--uno] [--hacer]
Sin --hacer solo cuenta. Lo ya grabado no se vuelve a pedir; el gasto queda en gasto.json."""
import json, os, subprocess, sys, threading, time
from concurrent.futures import ThreadPoolExecutor
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, "..", "..")
TONO = {"dulce": "gentle", "sonrisa_llorosa": "smiling through tears", "duda": "puzzled", "llanto": "crying", "melancolia": "sad",
        "sorpresa": "surprised", "vidriosos": "voice trembling", "feliz": "happy", "sereno": "calm", "serio": "serious", "risa": "laughing",
        "llanto_cerrado": "sobbing", "miedo": "scared", "picara": "playful", "verguenza": "embarrassed", "enojo": "angry", "dolor": "pained",
        "vacio": "blank", "sueno": "sleepy", "guino": "playful"}

def lista():
    voz = json.load(open(os.path.join(AQUI, "reparto.json")))
    out = []
    for x in json.load(open(os.path.join(AQUI, "ja.json"), encoding="utf-8")):
        if x["q"] not in voz: continue
        tag = TONO.get(x["a"], "")
        if x["q"] in ("narra", "voz"): tag = "soft storytelling"
        elif not tag and x["ep"].startswith("ch_"): tag = "cheerful" if x["ep"].startswith("ch_d:") else "casual"
        t = (f"[{tag}] " if tag else "") + x["ja"]
        out.append((x["k"], voz[x["q"]], t, x["q"]))
        if x["q"] == "yo": out.append((x["k"] + "f", voz["yo_f"], t, "yo_f"))
    return out

def main():
    orig, tope = sys.argv[1], int(sys.argv[2])
    solo = next((a[7:].split(",") for a in sys.argv if a.startswith("--solo=")), None)
    os.makedirs(orig, exist_ok=True)
    fg = os.path.join(orig, "gasto.json"); gasto = json.load(open(fg)) if os.path.exists(fg) else {}
    L = [x for x in lista() if (not solo or x[3] in solo) and not os.path.exists(f"{orig}/{x[0]}.mp3")]
    if "--uno" in sys.argv:
        v = set(); L = [x for x in L if x[3] not in v and not v.add(x[3])]
    print(f"faltan {len(L)}; caracteres {sum(len(x[2]) for x in L)}; gastado {sum(gasto.values())}")
    if "--hacer" not in sys.argv: return
    traba = threading.Lock(); fallos = []; alto = []
    def uno(x):
        k, v, t, q = x
        if alto: return
        for intento in range(5):
            if sum(gasto.values()) + len(t) > tope: alto.append("tope"); return
            tmp = f"{orig}/{k}.tmp"
            c = ["curl", "-s", "-m", "60", "-D", tmp + "h", "-o", tmp, "-w", "%{http_code}", "-H", "Content-Type: application/json", "--data-binary", "@-"]
            if os.environ.get("ELEVEN_KEY"): c += ["-H", "xi-api-key: " + os.environ["ELEVEN_KEY"]]
            r = subprocess.run(c + [f"https://api.elevenlabs.io/v1/text-to-speech/{v}?output_format=mp3_44100_128"],
                               input=json.dumps({"text": t, "model_id": "eleven_v4", "language_code": "ja"}).encode(), capture_output=True)
            cod = r.stdout.decode()
            if cod == "200":
                h = [l for l in open(tmp + "h").read().lower().split("\n") if l.startswith("character-cost")]
                with traba:
                    gasto[k] = int(h[0].split(":")[1]) if h else len(t); json.dump(gasto, open(fg, "w"))
                os.replace(tmp, f"{orig}/{k}.mp3"); os.remove(tmp + "h"); return
            e = open(tmp, "rb").read()[:240].decode("utf-8", "replace") if os.path.exists(tmp) else ""
            if cod in ("401", "402") or "quota" in e: alto.append(f"{cod} {q} {e}"); return
            if cod not in ("429", "500", "502", "503", "000"): break
            time.sleep(2 + 3 * intento)
        fallos.append((k, q, cod, e))
    with ThreadPoolExecutor(int(os.environ.get("HILOS", "3"))) as p: list(p.map(uno, L))
    print("gastado", sum(gasto.values()), "| fallos", len(fallos), fallos[:6], "| alto", alto[:1])

if __name__ == "__main__": main()
