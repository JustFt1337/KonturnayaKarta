"""Interval analysis of a synthetic CFG; no runtime or archive input."""
from collections import deque
from dataclasses import dataclass

Interval = tuple[int | None, int | None]
TOP: Interval = None, None


@dataclass(frozen=True)
class Branch:
    var: str
    kind: str
    value: int
    yes: str
    no: str


@dataclass(frozen=True)
class Block:
    ops: tuple = ()
    end: tuple[str, ...] | Branch = ()


@dataclass(frozen=True)
class Result:
    incoming: dict[str, dict[str, Interval]]
    edges: frozenset[tuple[str, str, str]]
    evaluations: int


class BudgetExceeded(RuntimeError):
    """No complete findings are available."""


def _bound(a, b, thresholds, upper):
    if a is None or b is None:
        return None
    joined = (max if upper else min)(a, b)
    if thresholds is None or joined == a:
        return joined
    if upper:
        return min((t for t in thresholds if t >= joined), default=None)
    return max((t for t in thresholds if t <= joined), default=None)


def _merge(old, new, thresholds):
    if old is None:
        return new.copy()
    result = {k: (_bound(old[k][0], new[k][0], thresholds, False),
                  _bound(old[k][1], new[k][1], thresholds, True))
              for k in old.keys() & new.keys()}
    return {k: v for k, v in result.items() if v != TOP}


def _transfer(state, ops):
    state = state.copy()
    for op in ops:
        if not isinstance(op, tuple):
            raise ValueError(f'expected an operation tuple: {op!r}')
        match op:
            case ('set', str(name), value) if name and type(value) is int:
                state[name] = value, value
            case ('copy', str(name), str(other)) if name and other:
                state[name] = state.get(other, TOP)
            case ('add', str(name), delta) if name and type(delta) is int:
                a, b = state.get(name, TOP)
                state[name] = (None if a is None else a + delta,
                               None if b is None else b + delta)
            case ('forget', str(name)) if name:
                state.pop(name, None)
            case ('havoc',):
                state.clear()
            case _:
                raise ValueError(f'invalid synthetic operation: {op!r}')
    return {name: v for name, v in state.items() if v != TOP}


def _guard(state, branch, yes):
    name, k = branch.var, branch.value
    a, b = state.get(name, TOP)
    if branch.kind == 'lt':
        lo, hi = (None, k - 1) if yes else (k, None)
    elif yes:
        lo, hi = k, k
    elif a == b == k:
        return None
    elif a == k:
        lo, hi = k + 1, None
    elif b == k:
        lo, hi = None, k - 1
    else:
        return state  # A single interval cannot describe an interior hole.
    left = lo if a is None else a if lo is None else max(a, lo)
    right = hi if b is None else b if hi is None else min(b, hi)
    if left is not None and right is not None and left > right:
        return None
    return {**state, name: (left, right)}


def _cutpoints(adjacency, entry):
    # Every directed cycle includes a DFS backedge; widen at its destination.
    stack, gray, done, cuts = [(entry, iter(adjacency[entry]))], {entry}, set(), set()
    while stack:
        node, successors = stack[-1]
        child = next(successors, None)
        if child is None:
            stack.pop()
            gray.remove(node)
            done.add(node)
        elif child in gray:
            cuts.add(child)
        elif child not in done:
            gray.add(child)
            stack.append((child, iter(adjacency[child])))
    return cuts


def solve(blocks, entry, *, thresholds=(), widening=True, budget=100_000):
    """Return possible edges and incoming intervals after convergence, or raise.

    Missing block is unreachable in this model; missing variable is unknown.
    Operations: set integer, copy variable, add integer, forget variable, havoc.
    """
    thresholds = tuple(thresholds)
    if any(type(t) is not int for t in thresholds) or type(budget) is not int or budget < 1:
        raise ValueError('thresholds must be integers and budget a positive integer')
    if type(widening) is not bool or not isinstance(entry, str) or entry not in blocks:
        raise ValueError('invalid widening option or missing entry')
    adjacency = {}
    for name, block in blocks.items():
        if (not isinstance(name, str) or not name or not isinstance(block, Block)
                or not isinstance(block.ops, tuple)):
            raise ValueError('expected named synthetic blocks containing operation tuples')
        end = block.end
        if isinstance(end, Branch):
            if (not isinstance(end.var, str) or not end.var or end.kind not in ('lt', 'eq')
                    or type(end.value) is not int):
                raise ValueError('invalid branch guard')
            successors = end.yes, end.no
        elif isinstance(end, tuple):
            successors = end
        else:
            raise ValueError('invalid block terminator')
        if any(not isinstance(s, str) or s not in blocks for s in successors):
            raise ValueError('edge to unknown block')
        adjacency[name] = successors
        _transfer({}, block.ops)
    cuts = _cutpoints(adjacency, entry) if widening else set()
    incoming, edges = {entry: {}}, set()
    todo, pending, visits = deque([entry]), {entry}, 0
    while todo:
        if visits >= budget:
            raise BudgetExceeded(f'no fixpoint after {visits} block evaluations')
        node = todo.popleft()
        pending.remove(node)
        visits += 1
        block = blocks[node]
        state = _transfer(incoming[node], block.ops)
        end = block.end
        options = (('go', t, state) for t in end) if isinstance(end, tuple) else (
            ('yes', end.yes, _guard(state, end, True)),
            ('no', end.no, _guard(state, end, False)),
        )
        for arm, target, refinement in options:
            if refinement is None:
                continue
            edges.add((node, arm, target))
            old = incoming.get(target)
            new = _merge(old, refinement, thresholds if target in cuts else None)
            if new != old:
                incoming[target] = new
                if target not in pending:
                    todo.append(target)
                    pending.add(target)
    return Result(incoming, frozenset(edges), visits)
