#!/usr/bin/env python3
"""Crea vehicles/<id>/vehicle.tres a partir de geometry.json (lo deja import_car.py). No pisa una ficha existente.

    python3 tools/new_car.py <id> "Marca" "Modelo" [potencia_kw] [peso_kg] [rwd|awd|fwd]
"""
import json, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
cid, brand, name = sys.argv[1:4]
kw = float(sys.argv[4]) if len(sys.argv) > 4 else 380
kg = float(sys.argv[5]) if len(sys.argv) > 5 else 1600
drive = {'rwd': 0, 'awd': 1, 'fwd': 2}[sys.argv[6].lower() if len(sys.argv) > 6 else 'rwd']
d = os.path.join(ROOT, 'vehicles', cid)
out = os.path.join(d, 'vehicle.tres')
if os.path.exists(out):
    sys.exit(f'{out} ya existe: editalo a mano o borralo')
g = json.load(open(os.path.join(d, 'geometry.json')))
w, s = g['wheels'], g['size']
top = g.get('min_y', 0.1) + s[1]
f = {
    'id': f'"{cid}"', 'model_path': f'"res://vehicles/{cid}/model.glb"', 'display_name': f'"{name}"', 'brand': f'"{brand}"',
    'half_track_f': abs(w['FL'][0]), 'half_track_r': abs(w['RL'][0]), 'axle_f': w['FL'][2], 'axle_r': w['RL'][2],
    'radius_f': g['radius_f'], 'radius_r': g['radius_r'], 'camber_f': g['camber_f'], 'camber_r': g['camber_r'],
    'size': 'Vector3(%s, %s, %s)' % tuple(s), 'mass': kg, 'power_kw': kw, 'torque_nm': round(kw * 1.55), 'drive': drive,
    'hood_camera': 'Vector3(0, %.2f, -0.95)' % (top * 0.86), 'cockpit_camera': 'Vector3(-0.36, %.2f, 0.1)' % (top * 0.80),
    'headlights': 'Vector3(%.2f, 0.62, %.2f)' % (s[0] * 0.35, -s[2] * 0.41),
    'exhausts': 'PackedVector3Array(-0.55, 0.32, %.2f, 0.55, 0.32, %.2f)' % (s[2] * 0.49, s[2] * 0.49),
}
with open(out, 'w') as h:
    h.write('[gd_resource type="Resource" script_class="VehicleConfig" load_steps=2 format=3]\n\n')
    h.write('[ext_resource type="Script" path="res://src/vehicle/vehicle_config.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\n')
    h.writelines(f'{k} = {v}\n' for k, v in f.items())
print('Creado', out)
