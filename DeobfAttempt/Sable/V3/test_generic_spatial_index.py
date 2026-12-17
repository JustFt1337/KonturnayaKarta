from pathlib import Path
from random import Random
import subprocess
import sys
import unittest

from generic_spatial import AxisAlignedBox
from generic_spatial_index import IntegerBoxIndex, classify_intersection


class ClassificationTests(unittest.TestCase):
    def test_closed_dimensions_and_symmetry(self):
        left = AxisAlignedBox(0, 0, 4, 4)
        for right, kind in ((AxisAlignedBox(5, 0, 6, 4), 'empty'),
                            (AxisAlignedBox(4, 4, 7, 7), 'point'),
                            (AxisAlignedBox(2, 4, 7, 7), 'segment'),
                            (AxisAlignedBox(4, 1, 7, 7), 'segment'),
                            (AxisAlignedBox(2, 2, 7, 7), 'area')):
            self.assertEqual(classify_intersection(left, right), kind)
            self.assertEqual(classify_intersection(right, left), kind)

    def test_degenerate_intersections_and_mixed_endpoints(self):
        horizontal = AxisAlignedBox(0, 2.0, 4, 2.0)
        vertical = AxisAlignedBox(2, 1, 2.0, 3)
        self.assertEqual(classify_intersection(horizontal, horizontal), 'segment')
        self.assertEqual(classify_intersection(horizontal, vertical), 'point')
        self.assertEqual(classify_intersection(vertical, AxisAlignedBox(2, 4, 2, 7)), 'empty')


class IntegerIndexTests(unittest.TestCase):
    def test_boundary_contacts_and_duplicate_boxes(self):
        boxes = [AxisAlignedBox(-7, 0, -4, 3), AxisAlignedBox(-4, 2, 0, 2),
                 AxisAlignedBox(4, 2, 6, 4), AxisAlignedBox(-7, 0, -4, 3)]
        index = IntegerBoxIndex(boxes, cell_size=4)
        self.assertEqual(index.query(AxisAlignedBox(-4, 2, -4, 2)), (0, 1, 3))
        self.assertEqual(index.query(AxisAlignedBox(3, 2, 4, 2)), (2,))

    def test_false_positives_and_snapshot_keeps_order(self):
        boxes = [AxisAlignedBox(2, 2, 2, 2), AxisAlignedBox(0, 0, 0, 0)]
        index = IntegerBoxIndex(boxes, cell_size=4)
        boxes.reverse()
        query = AxisAlignedBox(0, 0, 0, 0)
        self.assertEqual(index.candidates(query), (0, 1))
        self.assertEqual(index.query(query), (1,))

    def test_no_truncation_with_either_fallback(self):
        huge = 10 ** 400
        boxes = [AxisAlignedBox(0, 0, 0, 0), AxisAlignedBox(huge, 1, huge, 1),
                 AxisAlignedBox(-huge, 2, huge, 2)]
        index = IntegerBoxIndex(boxes, cell_size=2, max_cells_per_box=2, max_postings=1)
        self.assertEqual(index.candidates(AxisAlignedBox(0, 0, 0, 0)), (0, 1, 2))
        self.assertEqual(index.query(AxisAlignedBox(0, 0, 0, 0)), (0,))
        self.assertEqual(index.query(AxisAlignedBox(huge, 0, huge, 2)), (1, 2))
        self.assertEqual(index.query(AxisAlignedBox(-huge, 0, huge, 2)), (0, 1, 2))

    def test_empty_and_invalid_inputs(self):
        index = IntegerBoxIndex([], cell_size=1)
        self.assertEqual(index.query(AxisAlignedBox(0, 0, 0, 0)), ())
        with self.assertRaises(TypeError):
            IntegerBoxIndex([], cell_size=True)
        with self.assertRaises(ValueError):
            IntegerBoxIndex([], cell_size=1, max_postings=0)
        with self.assertRaises(TypeError):
            IntegerBoxIndex([AxisAlignedBox(0.0, 0, 1, 1)], cell_size=1)
        with self.assertRaises(TypeError):
            index.candidates(AxisAlignedBox(0, 0, 1.0, 1))

    def test_against_brute_force_lattice_oracle(self):
        rng = Random(71)

        def sample():
            x, y = rng.randrange(-9, 10), rng.randrange(-9, 10)
            return AxisAlignedBox(x, y, x + rng.randrange(6), y + rng.randrange(6))

        def points(box):
            return {(x, y) for x in range(box.min_x, box.max_x + 1)
                    for y in range(box.min_y, box.max_y + 1)}

        boxes = [sample() for _ in range(120)]
        occupancies = list(map(points, boxes))
        queries = [sample() for _ in range(140)]
        for size, limit, postings in ((1, 5, 100), (3, 8, 100), (7, 16, 5_000)):
            index = IntegerBoxIndex(boxes, cell_size=size, max_cells_per_box=limit,
                                    max_postings=postings)
            for query in queries:
                occupied = points(query)
                expected = tuple(i for i, cells in enumerate(occupancies) if cells & occupied)
                candidates = index.candidates(query)
                self.assertEqual(candidates, tuple(sorted(set(candidates))))
                self.assertTrue(set(expected) <= set(candidates))
                self.assertEqual(index.query(query), expected)

    def test_namespace_package_import_uses_same_box_type(self):
        code = ('from V3.generic_spatial import AxisAlignedBox; '
                'from V3.generic_spatial_index import IntegerBoxIndex; '
                'box=AxisAlignedBox(0,0,1,1); '
                'assert IntegerBoxIndex([box], cell_size=1).query(box)==(0,)')
        subprocess.run([sys.executable, '-B', '-c', code],
                       cwd=Path(__file__).resolve().parents[1], check=True)
