"""Elige la zona con la que trabajan las etapas: variable ZONA (shibuya, akihabara, tokio). Cada una tiene su zona_<id>.py y su catalogo_<id>.py.
Las ciudades y los pueblos de lugares.py no tienen archivo propio: sus datos los deja trazar.py en autos/<id>.json."""
import importlib, json, os, sys, types
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
ID = os.environ.get('ZONA', 'shibuya')
import lugares


def auto(i):
    c = lugares.L[i]; import math
    z = types.SimpleNamespace(LON=c['lon'], LAT=c['lat'], MX=111320.0 * math.cos(math.radians(c['lat'])), MY=110950.0, V=(-480, -420, 480, 420), P=(-462, -402, 462, 402), TILES=(), BASE=0., N={}, E=[], WIDTH={}, SIN_SEMAFORO=(), FOCO=[(0, 0)], TORRES=[], CASAS=[],
        PANTALLAS=(), ARBOLADAS=set(), PUESTOS=[], NOMBRES={}, alto=[-24., 64.], estacion=(0, 0))
    f = f'{AQUI}/autos/{i}.json'
    if os.path.exists(f):
        for k, v in json.load(open(f)).items(): setattr(z, k, v)
    z.V, z.P = tuple(z.V), tuple(z.P); z.N = {k: tuple(v) for k, v in z.N.items()}; z.E = [(a, b, [tuple(q) for q in v]) for a, b, v in z.E]; z.WIDTH = {(a, b): w for a, b, w in z.WIDTH} if z.WIDTH else {}; z.ARBOLADAS = {tuple(q) for q in z.ARBOLADAS}
    z.FOCO = [tuple(q) for q in z.FOCO]; z.PANTALLAS = tuple((tuple(p), w, h, y) for p, w, h, y in z.PANTALLAS); foco = z.FOCO
    z.JUEGO = (z.P[0], -z.P[3], z.P[2], -z.P[1]); z.MAPA = (-480, -420, 960, 840); z.DEM = True; z.TABLERO = z.AGUA = None; z.AGUA_Y = -3.; z.PARCHES = (); z.CRUCE, z.CRUCE_K = (), {}; z.SIN_POSTES = (0, 0, 0, 0); z.TORRES_ALTAS = 0; z.QUITAR = []
    z.COMERCIO = 420; z.MIRA = lambda x, n: min(foco, key=lambda q: math.hypot(q[0] - x, q[1] - n)); z.EMPEDRADO = []; z.CON_CANTERO, z.CANTERO = set(), 6.; z.OBJETOS = (('jp_santuario', 2.8, 2.6, 4, 0), ('jp_buzon', .7, .7, 12, 0), ('jp_piedras', 1.6, 1.4, 8, 0), ('jp_reciclaje', 1.2, .8, 14, 0))
    z.ESTATUA = (0, 0); z.VIADUCTOS = (); z.BOCA = None; z.VERDE = []; z.PATIO = []; z.RIELES = []; z.FORRO = 45 if c['clase'] == 'ciudad' else 0; z.FAROL_PARQUE = 27.; z.AUTO = c
    return z


if ID in lugares.L:
    Z = auto(ID)
    try: import automatico as catalogo
    except ImportError: catalogo = None
else:
    Z = importlib.import_module('zona_' + ID); catalogo = importlib.import_module('catalogo' if ID == 'shibuya' else 'catalogo_' + ID)
