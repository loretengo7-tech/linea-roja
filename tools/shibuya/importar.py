"""Pone a las imagenes de un lugar nuevo los mismos ajustes de importacion que tienen las de Shibuya.   Uso: python3 tools/shibuya/importar.py <zona>..."""
import os, re, sys
for z in sys.argv[1:]:
    for n in ('carteles.png', 'cielo.png', 'luz.png', 'mapa.png', 'neon.png', 'replicas.webp'):
        to = f'assets/{z}/{n}'
        if not os.path.exists(to): continue
        p = open(f'assets/shibuya/{n}.import').read().split('[params]')[1]; w = open(to + '.import').read() if os.path.exists(to + '.import') else ''
        if 'high_quality=false' in w: p = p.replace('high_quality=true', 'high_quality=false')      # los pueblos van con la textura liviana: no volver a la pesada al rehacerlos
        if w.split('[params]')[-1] == p: continue
        open(to + '.import', 'w').write(f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://{to}"\n\n[params]{p}')
