"""Independent closed axis-aligned rectangle queries."""
from __future__ import annotations

from dataclasses import dataclass
from math import isfinite


Coordinate = int | float
Point2 = tuple[Coordinate, Coordinate]


def _coordinate(value: Coordinate) -> None:
    if type(value) is int:
        return
    if type(value) is not float:
        raise TypeError('coordinates must be built-in int or float values')
    if not isfinite(value):
        raise ValueError('coordinates must be finite')


@dataclass(frozen=True, slots=True)
class AxisAlignedBox:
    """Closed two-dimensional intervals; zero width or height is permitted.

    Compare finite Python float and exact Python int endpoints directly, with
    no epsilon or unit conversion. Inverted bounds are invalid.
    """

    min_x: Coordinate
    min_y: Coordinate
    max_x: Coordinate
    max_y: Coordinate

    def __post_init__(self) -> None:
        for value in (self.min_x, self.min_y, self.max_x, self.max_y):
            _coordinate(value)
        if self.min_x > self.max_x or self.min_y > self.max_y:
            raise ValueError('box minima must not exceed maxima')

    def contains(self, point: Point2) -> bool:
        x, y = point
        _coordinate(x)
        _coordinate(y)
        return self.min_x <= x <= self.max_x and self.min_y <= y <= self.max_y

    def intersection(self, other: AxisAlignedBox) -> AxisAlignedBox | None:
        """Return the common box, including boundary-only contact, or None."""
        if not isinstance(other, AxisAlignedBox):
            raise TypeError('intersection requires another AxisAlignedBox')
        min_x, min_y = max(self.min_x, other.min_x), max(self.min_y, other.min_y)
        max_x, max_y = min(self.max_x, other.max_x), min(self.max_y, other.max_y)
        if min_x > max_x or min_y > max_y:
            return None
        return AxisAlignedBox(min_x, min_y, max_x, max_y)
