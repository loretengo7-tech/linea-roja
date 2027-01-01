"""Genera shaders/anime/*.gdshader: la variante anime de cada sombreador del juego.
La fuente sigue siendo una sola (shaders/*.gdshader y sus .gdshaderinc): lo propio del estilo va adentro de `#ifdef ANIME`.
Uso: python3 tools/estilo/variantes.py [--ver]      (--ver solo comprueba que esten al dia)"""
import os, re, sys
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "shaders")
# Reciben luz: se les cambia por la de dos tonos. BRILLO = fuerza del destello en lo pulido
LUZ = {k: "" for k in """city_facade city_facade_cut city_facade_far city_facade_lite city_ground city_ground_lite city_ground_ssr shib_facade shib_facade_cut
shib_facade_far shib_facade_lite shib_ground shib_ground_lite shib_ground_ssr shib_front shib_replica hito via tunnel facade ground road road_ssr terrain concrete curb interior
shib_people hero person person_hair kid crowd fur shib_signal traffic_signal shib_umbrella photo photo_cut goods relieve surface pais pais_ruta pais_casa edificio estacion""".split()}
LUZ.update({k: "#define BRILLO 0.9\n" for k in "carpaint car_part car_driver carbon pack_car pack_traffic traffic_car".split()})
LUZ["foliage"] = "#define HOJA\n"
for k in LUZ:
    if "ground" in k or k in ("terrain", "road", "road_ssr", "via", "curb", "pais", "pais_ruta"): LUZ[k] = "#define PISO\n" + ("#define CAMPO\n" if k in ("terrain", "ground", "pais") else "")
# Sin luz de escena, pero con dibujo propio
SOLO = ["sky", "post", "water", "pool"]

def variante(n):
    s = open(f"{R}/{n}.gdshader", encoding="utf8").read()
    cab = "// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/%s.gdshader\n#define ANIME\n" % n
    if n in LUZ:
        def modo(m):
            q = [x.strip() for x in m.group(1).split(",")]
            q = [x for x in q if not x.startswith(("specular_", "diffuse_"))] + ["specular_disabled" if not LUZ[n].startswith("#define BRILLO") else "specular_schlick_ggx"]
            return "render_mode " + ", ".join(q) + ";\n" + LUZ[n] + '#include "res://shaders/toon.gdshaderinc"'
        s, k = re.subn(r"render_mode ([^;]+);", modo, s, count=1)
        if k == 0: s = re.sub(r"(shader_type spatial;)", r'\1' + "\nrender_mode specular_disabled;\n" + LUZ[n] + '#include "res://shaders/toon.gdshaderinc"', s, count=1)
    s = re.sub(r"(shader_type \w+;\n)", lambda m: m.group(1) + cab, s, count=1)
    return re.sub(r'#include "(?!res://)([^"]+)"', r'#include "res://shaders/\1"', s)

if __name__ == "__main__":
    os.makedirs(R + "/anime", exist_ok=True); mal = []
    for n in list(LUZ) + SOLO:
        p = f"{R}/anime/{n}.gdshader"; v = variante(n); viejo = open(p, encoding="utf8").read() if os.path.exists(p) else ""
        if v != viejo:
            mal.append(n)
            if "--ver" not in sys.argv: open(p, "w", encoding="utf8").write(v)
    print("al dia" if not mal else ("viejos: " if "--ver" in sys.argv else "escritos: ") + " ".join(mal)); sys.exit(1 if mal and "--ver" in sys.argv else 0)
