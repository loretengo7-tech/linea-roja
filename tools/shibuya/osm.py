"""Recorte de OpenStreetMap de cada barrio -> osm/<zona>.json: que rubro hay en cada lugar y donde estan las cosas de la calle.
Uso: ZONA=<zona> python3 osm.py <mapa.osm bajado con el boton Exportar de openstreetmap.org>
© colaboradores de OpenStreetMap, ODbL 1.0. No se guardan nombres de comercios."""
import json, os, sys
from collections import Counter
from lxml import etree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from zona import Z, ID
from rubros import R as RUB
import marcas      # el nombre real solo se usa para saber que cadena es: no se guarda
COCINA = [('ramen', 'ramen noodle noodles tsukemen'), ('chuka', 'chinese gyoza taiwanese dumpling'), ('soba', 'soba udon'), ('sushi', 'sushi seafood fish'), ('parrilla', 'barbecue yakiniku steak_house steak sukiyaki shabu-shabu teppanyaki grill'),
          ('brochetas', 'yakitori japanese-yakitori fried_food friture chicken kushikatsu'), ('bol', 'beef_bowl tonkatsu tempura gyukatsu unagi pork_bowl うなぎ'), ('curry', 'curry indian nepalese'), ('pasta', 'italian pizza pasta western french spanish'),
          ('hamburguesa', 'burger kebab hot_dog sandwich american mexican tex-mex'), ('coreana', 'korean thai asian vietnamese'), ('dulces', 'crepe ice_cream dessert cake donut'), ('taberna', 'izakaya'), ('cafe', 'coffee_shop cafe teahouse tea bubble_tea'), ('pan', 'bento')]
COCINA = {c: k for k, l in COCINA for c in l.split()}
SHOP = [('figuras', 'toys collector hobby model'), ('pc', 'computer'), ('konbini', 'convenience supermarket mall department_store general'), ('electronica', 'electronics radiotechnics security'), ('ropa', 'clothes shoes fashion_accessories tailor fabric'), ('huesos', 'massage'), ('anime', 'anime'),
        ('regalos', 'variety_store gift houseware interior_decoration furniture craft second_hand antiques'), ('celular', 'mobile_phone'), ('pelo', 'hairdresser beauty salon cosmetics tattoo'), ('libros', 'books stationery copyshop art'), ('dulces', 'confectionery pastry chocolate'), ('juegos', 'games video_games video'),
        ('joyas', 'bag jewelry watches pawnbroker money_lender optician'), ('servicios', 'dry_cleaning laundry hardware doityourself locksmith car_repair repair'), ('camara', 'hifi camera photo'), ('gimnasio', 'sports outdoor fishing'), ('sake', 'tobacco alcohol tea wine'), ('pan', 'bakery deli'), ('musica', 'musical_instrument music'),
        ('flores', 'florist bicycle'), ('farmacia', 'chemist medical_supply'), ('oficina', 'travel_agency ticket estate_agent storage_rental'), ('templo', 'religion')]
SHOP = {c: k for k, l in SHOP for c in l.split()}
AMEN = {'cafe': 'cafe', 'pub': 'taberna', 'bar': 'bar', 'nightclub': 'bar', 'pharmacy': 'farmacia', 'doctors': 'medico', 'dentist': 'medico', 'clinic': 'medico', 'hospital': 'medico', 'bank': 'banco', 'bureau_de_change': 'banco', 'karaoke_box': 'karaoke', 'gambling': 'pachinko', 'prep_school': 'academia', 'language_school': 'academia',
        'music_school': 'academia', 'college': 'academia', 'cinema': 'cine', 'theatre': 'cine', 'music_venue': 'musica', 'studio': 'musica', 'ice_cream': 'dulces', 'internet_cafe': 'anime', 'fast_food': 'hamburguesa', 'restaurant': 'comida', 'events_venue': 'oficina', 'coworking_space': 'oficina'}
FUERA = {'erotic', 'vacant', 'brothel', 'love_hotel', 'stripclub', 'swingerclub'}      # no van en el juego
COSA = {('amenity', 'vending_machine'): 'maquina', ('natural', 'tree'): 'arbol', ('amenity', 'post_box'): 'buzon', ('amenity', 'telephone'): 'cabina', ('amenity', 'bench'): 'banco', ('amenity', 'recycling'): 'reciclaje', ('highway', 'street_lamp'): 'farola', ('highway', 'bus_stop'): 'parada', ('railway', 'subway_entrance'): 'metro',
        ('amenity', 'bicycle_parking'): 'bicis', ('amenity', 'bicycle_rental'): 'bicis', ('amenity', 'police'): 'koban', ('man_made', 'street_cabinet'): 'gabinete', ('amenity', 'clock'): 'reloj', ('emergency', 'fire_hydrant'): 'hidrante', ('barrier', 'bollard'): 'bolardo'}


def rubro(t):
    if {t.get('shop'), t.get('amenity')} & FUERA: return None
    s = str(t.get('name', '')) + t.get('cuisine', '')
    if any(w in s for w in ('メイド', 'maid', 'めいど')) and ('amenity' in t): return 'maid'
    if 'トレカ' in s or 'カード' in s and 'shop' in t: return 'cartas'
    for c in t.get('cuisine', '').lower().replace(',', ';').split(';'):
        if c.strip() in COCINA and t.get('amenity') in ('restaurant', 'fast_food', 'cafe', 'bar', 'pub'): return COCINA[c.strip()]
    if t.get('leisure') in ('amusement_arcade', 'adult_gaming_centre'): return 'pachinko' if t['leisure'][:5] == 'adult' else 'juegos'
    if t.get('leisure') in ('fitness_centre', 'sports_centre'): return 'gimnasio'
    if t.get('tourism') in ('hotel', 'hostel'): return 'hotel'
    if t.get('tourism') in ('gallery', 'museum'): return 'libros'
    if t.get('amenity') in AMEN: return AMEN[t['amenity']]
    if 'shop' in t: return SHOP.get(t['shop'], 'regalos')
    if 'office' in t: return 'oficina'


def piso(t):
    for k in ('level', 'addr:floor'):
        try: return int(float(t[k].split(';')[0].rstrip('Ff'))) - (1 if k == 'addr:floor' and float(t[k].split(';')[0].rstrip('Ff')) > 0 else 0)
        except (KeyError, ValueError): pass
    return None


if __name__ == '__main__':
    r = etree.parse(sys.argv[1], etree.XMLParser(huge_tree=True, resolve_entities=False, no_network=True)).getroot(); V = Z.V
    nd = {n.get('id'): ((float(n.get('lon')) - Z.LON) * Z.MX, (float(n.get('lat')) - Z.LAT) * Z.MY) for n in r.iter('node') if n.get('lon')}
    loc, cosas = [], {}
    for e in r:
        if e.tag not in ('node', 'way'): continue
        t = {x.get('k'): x.get('v') for x in e.iter('tag')}
        p = [nd[e.get('id')]] if e.tag == 'node' else [nd[x.get('ref')] for x in e.iter('nd') if x.get('ref') in nd]
        if not t or not p: continue
        x, n = (sum(q[i] for q in p) / len(p) for i in (0, 1))
        if not (V[0] < x < V[2] and V[1] < n < V[3]): continue
        k = rubro(t)
        if k: assert k in RUB, k; loc.append([k, round(x, 1), round(n, 1), piso(t), marcas.cual(t)])
        for (a, b), c in COSA.items():
            if t.get(a) == b and e.tag == 'node': cosas.setdefault(c, []).append([round(x, 1), round(n, 1)])
    json.dump(dict(fuente='© colaboradores de OpenStreetMap, ODbL 1.0 (https://www.openstreetmap.org/copyright)', locales=loc, cosas=cosas), open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'osm', ID + '.json'), 'w'), ensure_ascii=False, separators=(',', ':'))
    print(ID, len(loc), 'locales', Counter(l[0] for l in loc).most_common(12), {k: len(v) for k, v in cosas.items()})
