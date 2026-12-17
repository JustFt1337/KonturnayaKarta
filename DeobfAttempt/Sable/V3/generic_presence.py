"""Independent presence policies for plain Python dicts with string keys.

Python None is a storable value, not an absent entry. These functions are not
a compatibility layer for Luau. Dicts are not mutated.
"""
from __future__ import annotations

from typing import TypeVar

T = TypeVar('T')
F = TypeVar('F')


def _check_domain(record: object, key: object) -> None:
    if type(record) is not dict:
        raise TypeError('record must be a plain dict')
    if type(key) is not str:
        raise TypeError('key must be a plain str')


def get_or(record: dict[str, T], key: str, fallback: F) -> T | F:
    """Return existing values by identity; use fallback only on absence.

    Other record keys are assumed to be plain strings as well. Fallback is
    an ordinary value, not a callback.
    """
    _check_domain(record, key)
    return record.get(key, fallback)


def is_marked(record: dict[str, T], key: str) -> bool:
    """Return True only when the stored value is the exact Boolean True."""
    _check_domain(record, key)
    return record.get(key) is True
