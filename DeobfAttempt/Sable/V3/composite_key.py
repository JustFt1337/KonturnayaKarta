"""Reversible, bounded tuple keys for text; not a Luau coercion or Sable key."""
from __future__ import annotations

PREFIX = b'K1:'
MAX_SIZE = 1 << 20
MAX_PARTS = 4096


def encode(parts: tuple[str, ...]) -> bytes:
    """Encode UTF-8 byte lengths; delimiters and NUL in data are unambiguous."""
    if type(parts) is not tuple or len(parts) > MAX_PARTS:
        raise ValueError('expected a bounded tuple of text parts')
    out = bytearray(PREFIX)
    for part in parts:
        if type(part) is not str:
            raise TypeError('key parts must be plain str')
        if len(part) > MAX_SIZE:
            raise ValueError('key exceeds byte limit')
        raw = part.encode('utf-8')
        size = str(len(raw)).encode('ascii')
        if len(out) + len(size) + len(raw) + 2 > MAX_SIZE:
            raise ValueError('key exceeds byte limit')
        out.extend(size + b':' + raw + b',')
    return bytes(out)


def decode(key: bytes) -> tuple[str, ...]:
    """Accept only the canonical bounded encoding from encode."""
    if type(key) is not bytes or len(key) > MAX_SIZE or not key.startswith(PREFIX):
        raise ValueError('expected a bounded K1 byte key')
    i = len(PREFIX)
    parts = []
    max_digits = len(str(MAX_SIZE))
    while i < len(key):
        if len(parts) == MAX_PARTS:
            raise ValueError('too many key parts')
        colon = key.find(b':', i, i + max_digits + 1)
        if colon == -1:
            raise ValueError('missing or oversized key length')
        size = key[i:colon]
        if not size.isdigit() or (len(size) > 1 and size.startswith(b'0')):
            raise ValueError('noncanonical key length')
        start = colon + 1
        end = start + int(size)
        if end >= len(key) or key[end] != 44:
            raise ValueError('truncated key or missing separator')
        parts.append(key[start:end].decode('utf-8'))
        i = end + 1
    return tuple(parts)
