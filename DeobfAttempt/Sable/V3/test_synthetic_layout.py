"""An integration example for independent utilities, not an upstream test."""
import unittest

from composite_key import decode, encode
from generic_collections import MinHeap, stable_filter_into
from generic_geometry import GridShape
from generic_presence import get_or, is_marked
from generic_ttl import ExpiringEntry, read_live_entry
from generic_spatial import AxisAlignedBox
from generic_spatial_index import IntegerBoxIndex


class SyntheticLayoutIntegrationTests(unittest.TestCase):
    def test_selection_boundary_and_sparse_queries_with_exact_oracle(self):
        shape = GridShape(64, 64)
        boxes = [
            AxisAlignedBox(16*x, 16*y, 16*x+3, 16*y+3)
            for y in range(shape.height) for x in range(shape.width)
        ]
        index = IntegerBoxIndex(boxes, cell_size=16)
        queries = [
            AxisAlignedBox(16*x+d, 16*y+d, 16*x+d, 16*y+d)
            for x, y in ((7*i % 64, 11*i % 64) for i in range(60)) for d in (3, 4)
        ]
        comparisons = 0
        hits = 0
        for query in queries:
            oracle = tuple(i for i, b in enumerate(boxes)
                           if b.min_x <= query.min_x <= b.max_x and b.min_y <= query.min_y <= b.max_y)
            comparisons += len(index.candidates(query))
            self.assertEqual(index.query(query), oracle)
            hits += len(oracle)
        self.assertEqual((len(queries), comparisons, hits), (120, 120, 60))
        all_boxes = AxisAlignedBox(0, 0, 16*63+3, 16*63+3)
        self.assertEqual(index.query(all_boxes), tuple(range(len(boxes))))

    def test_select_sort_and_encode_ids_without_losing_types(self):
        boxes = [
            AxisAlignedBox(-1, -1, 0, 0),
            AxisAlignedBox(0, 0, 4, 4),
            AxisAlignedBox(4, 4, 5, 5),
            AxisAlignedBox(10, 10, 12, 12),
        ]
        labels = [('layer:a', '007'), ('layer:b', '09'), ('layer:c', '10'), ('other', 'unused')]
        z_order = [2, 1, 1, 0]
        selected = IntegerBoxIndex(boxes, cell_size=2).query(AxisAlignedBox(0, 0, 4, 4))
        queue = MinHeap()
        for i in selected:
            queue.push(encode(labels[i]), z_order[i])
        ordered = [decode(queue.pop()) for _ in range(len(queue))]
        dest = [('placeholder', 'kept')]*4
        size = stable_filter_into(ordered, dest, lambda row: row[0] != 'layer:c')
        self.assertEqual(ordered, [labels[1], labels[2], labels[0]])
        self.assertEqual(size, 2)
        self.assertEqual(dest, [labels[1], labels[0], ('placeholder', 'kept'),
                                ('placeholder', 'kept')])

    def test_posting_budget_changes_candidates_not_exact_hits(self):
        boxes = [AxisAlignedBox(0, 0, 2, 1), AxisAlignedBox(10, 10, 10, 10)]
        probe = AxisAlignedBox(100, 100, 100, 100)
        low = IntegerBoxIndex(boxes, cell_size=1, max_postings=5)
        high = IntegerBoxIndex(boxes, cell_size=1, max_postings=6)
        self.assertEqual(low.candidates(probe), (0,))
        self.assertEqual(high.candidates(probe), (1,))
        self.assertEqual(low.query(probe), ())
        self.assertEqual(high.query(probe), ())

    def test_composite_text_keys_feed_ttl_without_losing_false_or_none(self):
        parts = (('a:β', 'c\0'), ('a', 'β:c\0'))
        self.assertEqual(':'.join(parts[0]), ':'.join(parts[1]))
        left, right = (encode(item).hex() for item in parts)
        self.assertNotEqual(left, right)
        self.assertEqual(tuple(decode(bytes.fromhex(key)) for key in (left, right)), parts)
        now = (1 << 60) + 3
        entries = {
            left: ExpiringEntry({'marked': False, 'label': None}, now + 1),
            right: ExpiringEntry({'marked': True}, now),
        }
        original = dict(entries)
        times = []

        def clock():
            times.append(now)
            return now

        live = read_live_entry(entries, left, clock=clock)
        self.assertIs(live, entries[left])
        self.assertIsNone(read_live_entry(entries, right, clock=clock))
        self.assertIsNone(read_live_entry(entries, encode(('missing',)).hex(), clock=clock))
        self.assertEqual(times, [now, now])
        fallback = object()
        self.assertIs(get_or(live.value, 'marked', fallback), False)
        self.assertIsNone(get_or(live.value, 'label', fallback))
        self.assertIs(get_or(live.value, 'unknown', fallback), fallback)
        self.assertFalse(is_marked(live.value, 'marked'))
        self.assertEqual(entries, original)
