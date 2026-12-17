"""Reproduce synthetic viewport candidate counts. No Sable or native parser."""
from __future__ import annotations

import json
from random import Random

from generic_spatial import AxisAlignedBox
from generic_spatial_index import IntegerBoxIndex


def compare(boxes, queries, cell_size=16):
    index = IntegerBoxIndex(boxes, cell_size=cell_size,
                            max_cells_per_box=64, max_postings=65536)
    candidates = matches = 0
    for q in queries:
        exact = tuple(i for i, b in enumerate(boxes) if
                      b.min_x <= q.max_x and q.min_x <= b.max_x and
                      b.min_y <= q.max_y and q.min_y <= b.max_y)
        coarse = index.candidates(q)
        if not set(exact).issubset(coarse) or index.query(q) != exact:
            raise AssertionError('grid differs from independent linear scan')
        candidates += len(coarse)
        matches += len(exact)
    return dict(queries=len(queries), linear_pairs=len(queries)*len(boxes),
                candidates=candidates, exact_matches=matches)


def run():
    rng = Random(486)
    sparse = [AxisAlignedBox(16*x, 16*y, 16*x+3, 16*y+3)
              for y in range(64) for x in range(64)]
    viewports = []
    for _ in range(256):
        x = rng.randrange(64)*16 + rng.randrange(-7, 8)
        y = rng.randrange(64)*16 + rng.randrange(-7, 8)
        viewports.append(AxisAlignedBox(x-8, y-8, x+8, y+8))
    crowded = [AxisAlignedBox(i % 8, (i//8) % 8,
                              i % 8 + i % 3, (i//8) % 8 + i % 4)
               for i in range(4096)]
    small = []
    for _ in range(256):
        x, y = rng.randrange(10), rng.randrange(10)
        small.append(AxisAlignedBox(x, y, x+2, y+2))
    return dict(seed=486, cell_size=16, max_cells_per_box=64, max_postings=65536,
                sparse=compare(sparse, viewports), crowded=compare(crowded, small),
                full=compare(sparse, [AxisAlignedBox(-1, -1, 1024, 1024)]))


if __name__ == '__main__':
    print(json.dumps(run(), indent=2))
