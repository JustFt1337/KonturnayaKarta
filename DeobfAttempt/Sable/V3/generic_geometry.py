"""Independent planar geometry and rectangular grid indexing utilities."""
from __future__ import annotations

from dataclasses import dataclass
from math import hypot, isfinite


Point2 = tuple[float, float]


def _finite_float(value: float) -> float:
    if type(value) not in (int, float):
        raise TypeError('expected a built-in int or float')
    scalar = float(value)
    if not isfinite(scalar):
        raise ValueError('expected a finite coordinate or tolerance')
    return scalar


def direction_and_distance(
    start: Point2, end: Point2, *, zero_tolerance: float = 0.0
) -> tuple[Point2, float]:
    """Return a unit direction and Euclidean distance for finite coordinates.

    At or below the nonnegative tolerance return a zero direction, retaining the
    measured distance. Raise OverflowError outside the finite float range.
    """
    tolerance = _finite_float(zero_tolerance)
    if tolerance < 0:
        raise ValueError('zero_tolerance must be nonnegative')
    sx, sy = map(_finite_float, start)
    ex, ey = map(_finite_float, end)
    dx, dy = ex - sx, ey - sy
    distance = hypot(dx, dy)
    if not isfinite(distance):
        raise OverflowError('distance exceeds the finite float range')
    if distance <= tolerance:
        return (0.0, 0.0), distance
    scale = max(abs(dx), abs(dy))
    ux, uy = dx / scale, dy / scale
    norm = hypot(ux, uy)
    return (ux / norm, uy / norm), distance


def _integer(value: int) -> int:
    if type(value) is not int:
        raise TypeError('expected a built-in int')
    return value


@dataclass(frozen=True, slots=True)
class GridShape:
    """Positive-size rectangular grid with reversible row-major numbering."""

    width: int
    height: int

    def __post_init__(self) -> None:
        width, height = _integer(self.width), _integer(self.height)
        if width <= 0 or height <= 0:
            raise ValueError('width and height must be positive')

    def encode(self, x: int, y: int) -> int:
        x, y = _integer(x), _integer(y)
        if not (0 <= x < self.width and 0 <= y < self.height):
            raise IndexError('coordinate is outside the grid')
        return y * self.width + x

    def decode(self, index: int) -> tuple[int, int]:
        index = _integer(index)
        if not 0 <= index < self.width * self.height:
            raise IndexError('index is outside the grid')
        y, x = divmod(index, self.width)
        return x, y
