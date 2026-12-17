"""Independent rounding policies for exact integers and represented floats."""
from __future__ import annotations

from math import isfinite
from typing import Literal

TieRule = Literal['positive', 'away', 'even']


def is_finite_scalar(value: object) -> bool:
    """Recognize plain ints and finite plain floats without numeric coercion."""
    return type(value) is int or (type(value) is float and isfinite(value))


def finite_or(value: object, fallback):
    """Preserve a valid scalar or return the fallback unchanged."""
    return value if is_finite_scalar(value) else fallback


def round_integer(value: int | float, *, ties: TieRule) -> int:
    """Nearest integer under an explicit half-tie rule.

    Floats are interpreted as their exact represented ratios, not their printed
    decimal spelling or a floating intermediate such as value + 0.5.
    """
    if ties not in ('positive', 'away', 'even'):
        raise ValueError('unknown tie rule')
    if type(value) is int:
        return value
    if type(value) is not float:
        raise TypeError('expected a plain int or float')
    if not isfinite(value):
        raise ValueError('expected a finite float')
    numerator, denominator = value.as_integer_ratio()
    floor, remainder = divmod(numerator, denominator)
    doubled = 2 * remainder
    if doubled < denominator:
        return floor
    if doubled > denominator:
        return floor + 1
    if ties == 'positive':
        return floor + 1
    if ties == 'away':
        return floor if numerator < 0 else floor + 1
    return floor + (floor & 1)
