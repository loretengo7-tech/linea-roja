import unittest
from types import SimpleNamespace
import numpy as np
from shapely.geometry import box
import zona_shibuya
from cordon import separar, perfil, franjas


class Cordon(unittest.TestCase):
    def test_cruce(self):
        for a, b, _ in zona_shibuya.CRUCE:
            largo = np.linalg.norm(np.subtract(b, a))
            f = franjas(largo)
            self.assertAlmostEqual(f[0], largo - f[-1])
            self.assertGreaterEqual(f[0] - .225, .30)
            np.testing.assert_allclose(np.diff(f), .9)

    def test_perfil(self):
        np.testing.assert_allclose(perfil([5, 5, 24, 0, 5], 5), 4.55)
        self.assertAlmostEqual(perfil([5, 6, 5], 5)[1], 5.05)

    def test_contorno(self):
        z = SimpleNamespace(E=[('A', 'B', [])], N={'A': (0, 0), 'B': (20, 0)}, WIDTH={('A', 'B'): 6})
        calle, margen = separar(box(0, -4, 20, 6), z)
        self.assertAlmostEqual(calle.intersection(margen).area, 0)
        self.assertAlmostEqual(calle.area + margen.area, 200)
        self.assertGreater(margen.area, 59)
        self.assertGreaterEqual(margen.bounds[1], 3)
