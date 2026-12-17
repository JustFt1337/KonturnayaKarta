"""Closed rectangle classification and conservative integer-grid indexing."""
from __future__ import annotations

from collections.abc import Iterable
from typing import Literal

if __package__:
    from .generic_spatial import AxisAlignedBox
else:
    from generic_spatial import AxisAlignedBox

IntersectionKind = Literal['empty', 'point', 'segment', 'area']
CellBounds = tuple[int, int, int, int]


def classify_intersection(left: AxisAlignedBox, right: AxisAlignedBox) -> IntersectionKind:
    """Classify a closed intersection by dimension without subtracting endpoints."""
    if not isinstance(left, AxisAlignedBox):
        raise TypeError('intersection requires AxisAlignedBox operands')
    overlap = left.intersection(right)
    if overlap is None:
        return 'empty'
    x_point, y_point = overlap.min_x == overlap.max_x, overlap.min_y == overlap.max_y
    return 'point' if x_point and y_point else 'segment' if x_point or y_point else 'area'


def _positive_int(value: int, name: str) -> int:
    if type(value) is not int:
        raise TypeError(f'{name} must be a built-in int')
    if value <= 0:
        raise ValueError(f'{name} must be positive')
    return value


def _cells(bounds: CellBounds):
    x0, y0, x1, y1 = bounds
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            yield x, y


def _cell_count(bounds: CellBounds) -> int:
    x0, y0, x1, y1 = bounds
    return (x1 - x0 + 1) * (y1 - y0 + 1)


class IntegerBoxIndex:
    """Snapshot a finite iterable of closed rectangles with exact int endpoints.

    Grid buckets may admit false positives, but each intersecting pair shares a
    cell. Stored boxes exceeding either posting cap are checked separately;
    queries spanning too many cells consider all boxes.
    """

    def __init__(
        self, boxes: Iterable[AxisAlignedBox], *, cell_size: int,
        max_cells_per_box: int = 64, max_postings: int = 65_536,
    ) -> None:
        self._cell_size = _positive_int(cell_size, 'cell_size')
        self._cell_budget = _positive_int(max_cells_per_box, 'max_cells_per_box')
        remaining = _positive_int(max_postings, 'max_postings')
        self._boxes = tuple(boxes)
        self._buckets: dict[tuple[int, int], list[int]] = {}
        self._fallback: list[int] = []
        for index, box in enumerate(self._boxes):
            bounds = self._cell_bounds(box)
            count = _cell_count(bounds)
            if count > self._cell_budget or count > remaining:
                self._fallback.append(index)
                continue
            remaining -= count
            for cell in _cells(bounds):
                self._buckets.setdefault(cell, []).append(index)

    def _cell_bounds(self, box: AxisAlignedBox) -> CellBounds:
        if type(box) is not AxisAlignedBox:
            raise TypeError('grid requires AxisAlignedBox values')
        x0, y0, x1, y1 = box.min_x, box.min_y, box.max_x, box.max_y
        if any(type(n) is not int for n in (x0, y0, x1, y1)):
            raise TypeError('grid bounds must be built-in int values')
        size = self._cell_size
        return x0 // size, y0 // size, x1 // size, y1 // size

    def _candidates(self, bounds: CellBounds) -> Iterable[int]:
        if _cell_count(bounds) > self._cell_budget:
            return range(len(self._boxes))
        indices = set(self._fallback)
        for cell in _cells(bounds):
            indices.update(self._buckets.get(cell, ()))
        return sorted(indices)

    def candidates(self, box: AxisAlignedBox) -> tuple[int, ...]:
        """Return unique candidate indices in input order; may include misses."""
        return tuple(self._candidates(self._cell_bounds(box)))

    def query(self, box: AxisAlignedBox) -> tuple[int, ...]:
        """Return all input indices with a closed intersection."""
        return tuple(i for i in self._candidates(self._cell_bounds(box))
                     if self._boxes[i].intersection(box) is not None)
