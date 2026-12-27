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

    def test_aproximaciones(self):
        from cordon import aproximaciones
        from shapely.geometry import Point
        e = dict(main=True, w=12, ini=10, fin=10, p=[[x, 0] for x in range(0, 81, 2)],
                 r=[6]*41, l=[6]*41)
        bandas = aproximaciones([e])
        self.assertTrue(bandas.contains(Point(12, -3)))
        self.assertTrue(bandas.contains(Point(68, 3)))
        self.assertFalse(bandas.contains(Point(12, 3)))
        self.assertFalse(bandas.contains(Point(40, -3)))
