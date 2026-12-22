#!/usr/bin/env python3
"""Ajusta los .import de texturas a compresion por GPU (ASTC en iOS) con mipmaps. Correr tras agregar texturas o autos:
   godot --headless --import . ; python3 tools/fix_imports.py ; godot --headless --import ."""
import glob, re
n = 0
for f in glob.glob('assets/textures/*.import') + glob.glob('vehicles/*/*.import'):
    s = o = open(f).read()
    if 'importer="texture"' in s:
        s = re.sub(r'compress/mode=\d', 'compress/mode=2', s)
        s = re.sub(r'compress/high_quality=\w+', 'compress/high_quality=true', s)
        s = re.sub(r'mipmaps/generate=\w+', 'mipmaps/generate=true', s)
        s = re.sub(r'detect_3d/compress_to=\d', 'detect_3d/compress_to=0', s)
        s = re.sub(r'compress/normal_map=\d', 'compress/normal_map=2', s)
        s = re.sub(r'process/size_limit=\d+', 'process/size_limit=2048', s)
        if f.startswith('assets/textures/leaf') or f.startswith('assets/textures/imp'):
            s = re.sub(r'process/fix_alpha_border=\w+', 'process/fix_alpha_border=true', s)
    if 'importer="scene"' in s:
        s = re.sub(r'gltf/embedded_image_handling=\d', 'gltf/embedded_image_handling=1', s)
        s = re.sub(r'meshes/generate_lods=\w+', 'meshes/generate_lods=false', s)
        s = re.sub(r'meshes/ensure_tangents=\w+', 'meshes/ensure_tangents=true', s)
        s = re.sub(r'animation/import=\w+', 'animation/import=false', s)
    if s != o:
        open(f, 'w').write(s); n += 1
print(n, 'archivos ajustados')
