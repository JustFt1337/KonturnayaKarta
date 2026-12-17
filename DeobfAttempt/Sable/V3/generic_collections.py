"""Independent, standard-library implementations of generic collection patterns."""
from __future__ import annotations

from collections.abc import Callable, Hashable, Iterable, Iterator
from heapq import heappop, heappush
from itertools import count
from math import isnan
from typing import Generic, TypeVar

T = TypeVar('T')
H = TypeVar('H', bound=Hashable)
Priority = int | float


class MinHeap(Generic[T]):
    """Min-priority queue: ties are FIFO; payloads are never compared."""

    def __init__(self) -> None:
        self._entries: list[tuple[Priority, int, T]] = []
        self._tickets = count()

    def __len__(self) -> int:
        return len(self._entries)

    def push(self, value: T, priority: Priority) -> None:
        """Accept built-in ints and floats (including infinities, excluding NaN)."""
        if type(priority) is not int and type(priority) is not float:
            raise TypeError('priority must be a built-in int or float')
        if type(priority) is float and isnan(priority):
            raise ValueError('priority must not be NaN')
        heappush(self._entries, (priority, next(self._tickets), value))

    def peek(self) -> T:
        """Return the next value without removing it; raise IndexError if empty."""
        if not self._entries:
            raise IndexError('peek from an empty heap')
        return self._entries[0][2]

    def pop(self) -> T:
        """Remove and return the next value; raise IndexError if empty."""
        if not self._entries:
            raise IndexError('pop from an empty heap')
        return heappop(self._entries)[2]


class OrderedSet(Generic[H]):
    """Unique hashable values in insertion order, with ordinary Python equality."""

    def __init__(self) -> None:
        self._items: dict[H, None] = {}

    def __contains__(self, value: object) -> bool:
        return value in self._items

    def __iter__(self) -> Iterator[H]:
        return iter(self._items)

    def __len__(self) -> int:
        return len(self._items)

    def add(self, value: H, *, predicate: Callable[[H], bool] | None = None) -> bool:
        """Append a new value when accepted; duplicates skip the predicate."""
        if value in self._items:
            return False
        if predicate is not None:
            if not predicate(value):
                return False
            if value in self._items:
                return False
        self._items[value] = None
        return True

    def discard(self, value: H) -> bool:
        """Remove a value, returning False if it was absent."""
        return self._items.pop(value, False) is None


def stable_filter_into(
    source: Iterable[T], destination: list[T], predicate: Callable[[T], bool]
) -> int:
    """Replace the destination prefix with selected values and return its length.

    Use Python truthiness, and process every item yielded (including None).
    Preserve the old suffix after that prefix, and extend the list if necessary.
    Selection completes before writing, so source and destination may be the
    same list. If iteration or the predicate raises, this function has not yet
    written to destination; it does not roll back items already consumed from
    source or predicate side effects. Callbacks should not modify either list.
    """
    matches = [value for value in source if predicate(value)]
    destination[:len(matches)] = matches
    return len(matches)
