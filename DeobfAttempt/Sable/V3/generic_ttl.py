"""Independent TTL reads for flat Python records and a caller-supplied clock."""
from __future__ import annotations

from collections.abc import Callable
from dataclasses import dataclass
from typing import Generic, TypeVar

T = TypeVar('T')


@dataclass(frozen=True)
class ExpiringEntry(Generic[T]):
    """Shallowly immutable entry; value itself is neither copied nor frozen."""

    value: T
    expires_at: int

    def __post_init__(self) -> None:
        if type(self.expires_at) is not int:
            raise TypeError('expires_at must be a plain int')


def read_live_entry(
    entries: dict[str, ExpiringEntry[T]], key: str, *, clock: Callable[[], int]
) -> ExpiringEntry[T] | None:
    """Return the same entry only when the injected clock is strictly earlier.

    Keys are plain strings and expiry/clock use matching integer units. Read
    the clock once for a present valid entry and never for a missing key.
    This adapter never writes to the mapping, evicts, or copies payloads.
    Any clock effects and exceptions belong to the supplied callback.
    """
    if type(entries) is not dict:
        raise TypeError('entries must be a plain dict')
    if type(key) is not str:
        raise TypeError('key must be a plain str')
    try:
        entry = entries[key]
    except KeyError:
        return None
    if type(entry) is not ExpiringEntry:
        raise TypeError('entry must be an ExpiringEntry')
    now = clock()
    if type(now) is not int:
        raise TypeError('clock must return a plain int')
    return entry if now < entry.expires_at else None
