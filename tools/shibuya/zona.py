"""Elige la zona con la que trabajan las etapas: variable ZONA (shibuya, akihabara, tokio). Cada una tiene su zona_<id>.py y su catalogo_<id>.py."""
import importlib, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
ID = os.environ.get('ZONA', 'shibuya')
Z = importlib.import_module('zona_' + ID)
catalogo = importlib.import_module('catalogo' if ID == 'shibuya' else 'catalogo_' + ID)
