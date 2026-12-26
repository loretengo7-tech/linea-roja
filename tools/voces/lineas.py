#!/usr/bin/env python3
"""Saca de data/life/story.json todo lo que se dice en voz alta.
Cada frase se identifica por personaje + texto en español: si la historia se reordena, la voz sigue valiendo."""
import hashlib, json, os, re, sys
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")

# La apertura (src/ui/apertura.gd): ademas de estas, abre con dos frases del final, a proposito con la misma grabacion
APERTURA = [
    ("Y había un hilo rojo. Nadie más lo veía.", "dulce"),
    ("Cruzaba las montañas, los pueblos con nieve, las ciudades que nunca duermen…", "sereno"),
    ("Y siempre terminaba en la misma mano.", "dulce"),
    ("Hasta que una noche la luna se puso roja.", "melancolia"),
    ("A la mañana, nadie se acordaba de mí.", "melancolia"),
    ("Nadie. Solo el hilo.", "sonrisa_llorosa"),
    ("Si alguna vez tira dos veces… soy yo.", "dulce"),
]

def clave(quien, texto):
    return hashlib.md5(f"{quien}|{texto}".encode()).hexdigest()[:10]

def _hay_voz(t):
    return re.search(r"[A-Za-zÁÉÍÓÚÑáéíóúñ]", t) is not None

def todas():
    s = json.load(open(os.path.join(RAIZ, "data/life/story.json"), encoding="utf-8"))
    cast = s["cast"]
    out, vistos = [], set()
    def pon(ep, q, t, animo="", gesto=""):
        t = t.strip()
        if not _hay_voz(t): return
        k = clave(q, t)
        if k in vistos: return
        vistos.add(k); out.append({"k": k, "ep": ep, "q": q, "es": t, "a": animo, "g": gesto})
    def lineas(ep, L):
        for l in L:
            if isinstance(l, dict):
                for o in l.get("op", []): lineas(ep, o[1])
            elif isinstance(l, list) and len(l) > 1 and isinstance(l[1], str):
                pon(ep, l[0], l[1], l[2] if len(l) > 2 else "", l[3] if len(l) > 3 else "")
            elif isinstance(l, str): suelta(ep, l)
    def suelta(ep, t):
        m = re.match(r"^(\w+): ?(.+)$", t, re.S)
        if m and (m[1] in cast or m[1] in ("yo", "narra")): pon(ep, m[1], m[2])
        else: pon(ep, "narra", t)
    for c in s["chapters"] + s["side"]:
        for st in c["steps"]:
            for sh in st.get("shots", []): pon(c["id"], "narra", sh[2])
            lineas(c["id"], st.get("lines", []))
            for sp in st.get("spots", []): 
                if len(sp) > 1: suelta(c["id"], sp[1])
    for z, L in s["charla"].items():
        for l in L:
            if isinstance(l, str): suelta("ch_" + z, l) if re.match(r"^\w+: ", l) else pon("ch_" + z, "akari", l)
            else: lineas("ch_" + z, [l])
    # Al final, para no mover los numeros: respuestas que se eligen y adelantos del proximo episodio
    def elige(ep, L):
        for l in L:
            for o in (l.get("op", []) if isinstance(l, dict) else []):
                if not o[0].startswith("("): pon(ep, "yo", o[0])
                elige(ep, o[1])
    for c in s["chapters"] + s["side"]:
        for st in c["steps"]: elige(c["id"], st.get("lines", []))
        lineas(c["id"], c.get("next", []))
    for c in s["chapters"] + s["side"]:      # las que dependen de lo que se eligio antes
        for st in c["steps"]: lineas(c["id"], [l["l"] for l in st.get("lines", []) if isinstance(l, dict) and "l" in l])
    for t, a in APERTURA: pon("ap", "akari", t, a)
    return out

if __name__ == "__main__":
    import collections
    T = todas(); print(len(T), sum(len(x["es"]) for x in T))
    print(collections.Counter(x["q"] for x in T).most_common())
    c = collections.Counter()
    for x in T: c[x["q"]] += len(x["es"])
    print(c.most_common())
