"""Must-constant dataflow over a tiny synthetic IR; no V2 or Luau adapter.

The supplied CFG must over-approximate all feasible edges. A missing fact is
unknown, not zero or bottom. Unreachable blocks are omitted separately.
"""
from __future__ import annotations

from collections import deque
from dataclasses import dataclass
from typing import Mapping

Fact = dict[str, int]


@dataclass(frozen=True)
class Op:
    kind: str
    dst: str
    args: tuple[str | int, ...] = ()


@dataclass(frozen=True)
class Block:
    ops: tuple[Op, ...]
    successors: tuple[str, ...] = ()


@dataclass(frozen=True)
class Result:
    incoming: dict[str, Fact]
    outgoing: dict[str, Fact]


def _check_op(op: Op) -> None:
    if not isinstance(op.dst, str) or not op.dst:
        raise ValueError(f'invalid destination: {op.dst!r}')
    if op.kind == 'const':
        valid = len(op.args) == 1 and type(op.args[0]) is int
    elif op.kind in ('copy', 'add', 'forget'):
        arity = {'copy': 1, 'add': 2, 'forget': 0}[op.kind]
        valid = len(op.args) == arity and all(isinstance(a, str) and a for a in op.args)
    else:
        valid = False
    if not valid:
        raise ValueError(f'invalid operation: {op!r}')


def _meet(previous: Fact, new: Fact) -> Fact:
    return {name: v for name, v in previous.items() if new.get(name) == v}


def _transfer(state: Fact, ops: tuple[Op, ...]) -> Fact:
    state = state.copy()
    for op in ops:
        if op.kind == 'const':
            value = op.args[0]
        elif op.kind == 'copy':
            value = state.get(op.args[0])
        elif op.kind == 'add':
            lhs, rhs = (state.get(arg) for arg in op.args)
            value = None if lhs is None or rhs is None else lhs + rhs
        else:
            value = None
        if value is None:
            state.pop(op.dst, None)
        else:
            state[op.dst] = value
    return state


def solve(
    blocks: Mapping[str, Block], entry: str, initial: Mapping[str, int] | None = None,
) -> Result:
    """Return guaranteed facts before and after each reachable block.

    Integer arithmetic is exact, with Python integers. The caller must model
    unknown effects using forget operations and supply a complete synthetic CFG.
    """
    if entry not in blocks:
        raise ValueError(f'entry block {entry!r} is missing')
    for name, block in blocks.items():
        for succ in block.successors:
            if succ not in blocks:
                raise ValueError(f'block {name!r} has an unknown successor {succ!r}')
        for op in block.ops:
            _check_op(op)
    initial = {} if initial is None else dict(initial)
    if any(not isinstance(k, str) or not k or type(v) is not int for k, v in initial.items()):
        raise ValueError('initial known values must map nonempty symbols to integers')
    incoming: dict[str, Fact] = {entry: initial}
    outgoing: dict[str, Fact] = {}
    queue = deque([entry])
    pending = {entry}
    while queue:
        name = queue.popleft()
        pending.remove(name)
        next_out = _transfer(incoming[name], blocks[name].ops)
        if outgoing.get(name) == next_out:
            continue
        outgoing[name] = next_out
        for successor in blocks[name].successors:
            old = incoming.get(successor)
            joined = next_out.copy() if old is None else _meet(old, next_out)
            if old != joined:
                incoming[successor] = joined
                if successor not in pending:
                    queue.append(successor)
                    pending.add(successor)
    return Result(incoming, outgoing)
