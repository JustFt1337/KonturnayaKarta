"""Independent utilities for finding and looking up digit text."""
from __future__ import annotations

from collections.abc import Mapping
from dataclasses import dataclass
import re
from typing import TypeVar, cast

T = TypeVar('T')
_ASCII_DIGITS = re.compile(r'[0-9]+')


@dataclass(frozen=True, slots=True)
class DigitRun:
    """An unchanged digit string and its half-open Unicode code-point span."""

    text: str
    start: int
    stop: int


def first_ascii_digit_run(text: str | None) -> DigitRun | None:
    if text is None:
        return None
    if not isinstance(text, str):
        raise TypeError('expected text or None')
    match = _ASCII_DIGITS.search(text)
    if match is None:
        return None
    return DigitRun(match[0], match.start(), match.end())


def lookup_first_digit_run(
    text: str | None, values: Mapping[str, T]
) -> tuple[DigitRun, T] | None:
    """Look up only the first run, retaining false, zero or None payloads."""
    run = first_ascii_digit_run(text)
    if run is None:
        return None
    missing = object()
    value = values.get(run.text, missing)
    if value is missing:
        return None
    return run, cast(T, value)
