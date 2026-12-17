import math
import unittest

from generic_geometry import GridShape, direction_and_distance


class DirectionTests(unittest.TestCase):
    def test_signed_direction_and_distance(self):
        unit, distance = direction_and_distance((4, 5), (1, 9))
        self.assertAlmostEqual(unit[0], -0.6)
        self.assertAlmostEqual(unit[1], 0.8)
        self.assertEqual(distance, 5.0)

    def test_inclusive_tolerance_preserves_distance(self):
        self.assertEqual(direction_and_distance((1, 1), (2, 1), zero_tolerance=1),
                         ((0.0, 0.0), 1.0))
        self.assertEqual(direction_and_distance((2, 2), (2, 2)), ((0.0, 0.0), 0.0))

    def test_huge_finite_distance_does_not_square_inputs(self):
        unit, distance = direction_and_distance((0, 0), (1e308, 1e308))
        self.assertTrue(math.isfinite(distance))
        self.assertAlmostEqual(math.hypot(*unit), 1.0)

    def test_subnormal_vector_still_has_unit_direction(self):
        smallest = math.ulp(0.0)
        unit, distance = direction_and_distance((0, 0), (smallest, -smallest))
        self.assertEqual(distance, smallest)
        self.assertAlmostEqual(math.hypot(*unit), 1.0)
        self.assertAlmostEqual(unit[0], -unit[1])

    def test_invalid_floats(self):
        for invalid in (float('nan'), float('inf'), -float('inf')):
            with self.subTest(value=invalid), self.assertRaises(ValueError):
                direction_and_distance((invalid, 0), (0, 0))
            with self.subTest(tolerance=invalid), self.assertRaises(ValueError):
                direction_and_distance((0, 0), (0, 0), zero_tolerance=invalid)
        with self.assertRaises(ValueError):
            direction_and_distance((0, 0), (0, 0), zero_tolerance=-1)
        with self.assertRaises(TypeError):
            direction_and_distance((True, 0), (0, 0))

    def test_outside_float_range(self):
        with self.assertRaises(OverflowError):
            direction_and_distance((-1e308, 0), (1e308, 0))
        with self.assertRaises(OverflowError):
            direction_and_distance((0, 0), (1.7e308, 1.7e308))


class GridTests(unittest.TestCase):
    def test_rectangles_exhaustively_round_trip(self):
        for width, height in ((3, 5), (5, 3), (1, 5), (5, 1), (1, 1)):
            with self.subTest(width=width, height=height):
                shape = GridShape(width, height)
                points = [(x, y) for y in range(height) for x in range(width)]
                self.assertEqual([shape.encode(*point) for point in points], list(range(width * height)))
                self.assertEqual([shape.decode(i) for i in range(width * height)], points)

    def test_out_of_bounds(self):
        shape = GridShape(3, 5)
        for point in ((-1, 0), (3, 0), (0, -1), (0, 5)):
            with self.subTest(point=point), self.assertRaises(IndexError):
                shape.encode(*point)
        for i in (-1, 15):
            with self.subTest(index=i), self.assertRaises(IndexError):
                shape.decode(i)

    def test_invalid_dimensions_and_input_types(self):
        with self.assertRaises(ValueError):
            GridShape(0, 2)
        with self.assertRaises(TypeError):
            GridShape(3, True)
        with self.assertRaises(TypeError):
            GridShape(3, 2).decode(1.0)
        with self.assertRaises(TypeError):
            GridShape(3, 2).encode(True, 0)

    def test_very_large_dimension_remains_exact(self):
        width = 2 ** 80 + 17
        shape = GridShape(width, 2)
        self.assertEqual(shape.encode(width - 1, 1), 2 * width - 1)
        self.assertEqual(shape.decode(2 * width - 1), (width - 1, 1))


if __name__ == '__main__':
    unittest.main()
