from itertools import combinations_with_replacement, product
from math import inf, nextafter
import unittest

from generic_spatial import AxisAlignedBox


class SpatialTests(unittest.TestCase):
    def test_closed_box_includes_four_edges_and_corners(self):
        box = AxisAlignedBox(1, 2, 4, 6)
        for point in ((1, 2), (1, 6), (4, 2), (4, 6), (1, 5), (3, 6), (3, 4)):
            with self.subTest(point=point):
                self.assertTrue(box.contains(point))
        for point in ((0, 3), (3, 7), (5, 6), (1, 1)):
            with self.subTest(point=point):
                self.assertFalse(box.contains(point))

    def test_intersection_retains_line_and_point_contact(self):
        box = AxisAlignedBox(0, 0, 4, 4)
        self.assertEqual(box.intersection(AxisAlignedBox(4, -1, 5, 2)),
                         AxisAlignedBox(4, 0, 4, 2))
        self.assertEqual(box.intersection(AxisAlignedBox(4, 4, 5, 7)),
                         AxisAlignedBox(4, 4, 4, 4))
        self.assertIsNone(box.intersection(AxisAlignedBox(5, 1, 6, 2)))
        self.assertIsNone(box.intersection(AxisAlignedBox(1, 5, 2, 6)))

    def test_degenerate_box_membership(self):
        point = AxisAlignedBox(-1, 5, -1, 5)
        self.assertTrue(point.contains((-1, 5)))
        self.assertFalse(point.contains((-1, 5.5)))
        self.assertEqual(point.intersection(AxisAlignedBox(-2, 0, 0, 6)), point)

    def test_next_float_stays_outside_without_epsilon(self):
        box = AxisAlignedBox(-1.0, -0.0, 1.0, 1.0)
        self.assertTrue(box.contains((1.0, 0.0)))
        self.assertFalse(box.contains((nextafter(1.0, inf), 0.0)))
        self.assertFalse(box.contains((0.0, nextafter(0.0, -inf))))

    def test_mixed_float_int_and_unbounded_int_comparisons_are_exact(self):
        exact = 2 ** 53 + 1
        box = AxisAlignedBox(exact, 0, exact + 1, 1.0)
        self.assertFalse(box.contains((float(exact), 0)))
        self.assertTrue(box.contains((exact, 0.0)))
        huge = 10 ** 400
        large = AxisAlignedBox(-huge, -huge, huge, huge)
        self.assertTrue(large.contains((1.7e308, -1.7e308)))
        self.assertEqual(box.intersection(large), box)

    def test_input_validation(self):
        with self.assertRaises(ValueError):
            AxisAlignedBox(2, 0, 1, 4)
        with self.assertRaises(ValueError):
            AxisAlignedBox(0, 9, 1, 4)
        for invalid in (float('nan'), -inf, inf):
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                AxisAlignedBox(invalid, 0, 1, 4)
        for invalid in (True, '2', None):
            with self.subTest(invalid=invalid), self.assertRaises(TypeError):
                AxisAlignedBox(invalid, 0, 1, 4)
        box = AxisAlignedBox(0, 0, 2, 2)
        with self.assertRaises(ValueError):
            box.contains((9, inf))
        with self.assertRaises(TypeError):
            box.contains((9, True))
        with self.assertRaises(TypeError):
            box.intersection(None)

    def test_exhaustive_intersections_against_lattice_oracle(self):
        intervals = list(combinations_with_replacement(range(-2, 3), 2))
        boxes_and_lattices = [
            (AxisAlignedBox(xmin, ymin, xmax, ymax),
             set(product(range(xmin, xmax + 1), range(ymin, ymax + 1))))
            for (xmin, xmax), (ymin, ymax) in product(intervals, repeat=2)
        ]
        for (left, left_points), (right, right_points) in product(boxes_and_lattices, repeat=2):
            expected_points = left_points & right_points
            overlap = left.intersection(right)
            if not expected_points:
                self.assertIsNone(overlap)
                continue
            xs, ys = zip(*expected_points)
            self.assertEqual(overlap, AxisAlignedBox(min(xs), min(ys), max(xs), max(ys)))


if __name__ == '__main__':
    unittest.main()
