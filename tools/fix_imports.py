#!/usr/bin/env python3
"""Ajusta los .import de texturas a compresion por GPU (ASTC en iOS) con mipmaps. Correr tras agregar texturas, autos o modelos:
   godot --headless --import . ; python3 tools/fix_imports.py ; godot --headless --import ."""
import glob, re, sys
n = 0      # con argumentos, solo las carpetas nombradas: fix_imports.py assets/anime
mine = lambda f: len(sys.argv) < 2 or any(f.startswith(a.rstrip('/') + '/') for a in sys.argv[1:])
people = glob.glob('assets/people/*.import') + glob.glob('assets/heroes/*.import')
for f in filter(mine, glob.glob('assets/textures/*.import') + glob.glob('assets/estilo/*.import') + glob.glob('assets/anime/**/*.import', recursive=True) + glob.glob('vehicles/*/*.import') + people + [f for f in glob.glob('assets/models/*.import') if 'props.glb' not in f] + glob.glob('assets/pets/*.import')):
    s = o = open(f).read()
    if 'importer="texture"' in s:
        s = re.sub(r'compress/mode=\d', 'compress/mode=2', s)
        s = re.sub(r'compress/high_quality=\w+', 'compress/high_quality=true', s)
        s = re.sub(r'mipmaps/generate=\w+', 'mipmaps/generate=true', s)
        s = re.sub(r'detect_3d/compress_to=\d', 'detect_3d/compress_to=0', s)
        s = re.sub(r'compress/normal_map=\d', 'compress/normal_map=%d' % (1 if f in people and '_n.' in f else 2), s)
        s = re.sub(r'process/size_limit=\d+', 'process/size_limit=2048', s)
        if f.startswith('assets/textures/leaf') or f.startswith('assets/textures/imp') or '_hair_' in f:
            s = re.sub(r'process/fix_alpha_border=\w+', 'process/fix_alpha_border=true', s)
        if f.endswith('atlas.png.import') or 'heroes' in f or 'estilo' in f or 'assets/anime' in f:   # el alfa es una mascara, no transparencia
            s = re.sub(r'process/fix_alpha_border=\w+', 'process/fix_alpha_border=false', s)
    if 'importer="scene"' in s:
        s = re.sub(r'gltf/embedded_image_handling=\d', 'gltf/embedded_image_handling=1', s)
        s = re.sub(r'meshes/generate_lods=\w+', 'meshes/generate_lods=' + ('true' if 'assets/models' in f or 'anime/pueblo' in f else 'false'), s)
        s = re.sub(r'meshes/ensure_tangents=\w+', 'meshes/ensure_tangents=' + ('false' if 'assets/models' in f or 'assets/anime' in f else 'true'), s)
        s = re.sub(r'animation/import=\w+', 'animation/import=' + ('true' if '/anims_' in f else 'false'), s)
        s = re.sub(r'animation/fps=\d+', 'animation/fps=30', s)
    if s != o:
        open(f, 'w').write(s); n += 1
for f in filter(mine, glob.glob('assets/anime/cine/*.import') + glob.glob('assets/anime/tracks/*.import')):      # pantallas del menu y la carga: sin compresion por GPU
    s = open(f).read(); s = re.sub(r'compress/mode=\d', 'compress/mode=1', s); open(f, 'w').write(s.replace('mipmaps/generate=true', 'mipmaps/generate=false'))
for f in filter(mine, glob.glob('assets/estilo/cielo*.import')):      # se leen siempre en la escala mayor
    s = open(f).read(); open(f, 'w').write(s.replace('mipmaps/generate=true', 'mipmaps/generate=false'))
print(n, 'archivos ajustados')
