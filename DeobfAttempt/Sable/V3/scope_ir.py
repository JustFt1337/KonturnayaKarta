"""Resolve syntactic names in a bounded, explicit teaching IR, not in Luau.
No evaluation, field/multi-assignment, control-flow or runtime inference.
"""
from __future__ import annotations

from dataclasses import dataclass, field
import re

MAX_DEPTH = 64
NAME = re.compile(r'[A-Za-z_][A-Za-z_0-9]*')


@dataclass(frozen=True)
class Ref:
    name: str


@dataclass(frozen=True)
class Literal:
    """An opaque literal."""


@dataclass(frozen=True)
class Call:
    callee: Expr
    arguments: tuple[Expr, ...] = ()


@dataclass(frozen=True)
class Function:
    parameters: tuple[str, ...]
    body: Block


Expr = Ref | Literal | Call | Function


@dataclass(frozen=True)
class Local:
    name: str
    initializer: Expr | None = None


@dataclass(frozen=True)
class LocalFunction:
    name: str
    function: Function


@dataclass(frozen=True)
class Assign:
    target: str
    value: Expr


@dataclass(frozen=True)
class Use:
    expression: Expr


@dataclass(frozen=True)
class Block:
    statements: tuple[Stmt, ...] = ()


Stmt = Local | LocalFunction | Assign | Use | Block


@dataclass(frozen=True)
class Binding:
    id: int
    name: str
    owner: int
    origin: str


@dataclass(frozen=True)
class Access:
    function: int
    name: str
    operation: str
    resolution: str
    binding: int | None


@dataclass(frozen=True)
class Capture:
    function: int
    binding: int
    direct_read: bool
    direct_write: bool
    forwarded: bool


@dataclass(frozen=True)
class Result:
    function_parents: tuple[int | None, ...]
    bindings: tuple[Binding, ...]
    accesses: tuple[Access, ...]
    captures: tuple[Capture, ...]


@dataclass
class _Scope:
    parent: _Scope | None
    function: int
    locals: dict[str, Binding] = field(default_factory=dict)

    def lookup(self, name):
        scope = self
        while scope is not None:
            if name in scope.locals:
                return scope.locals[name]
            scope = scope.parent
        return None


class _Analyzer:
    def __init__(self, budget):
        self.budget = budget
        self.parents = [None]
        self.bindings = []
        self.accesses = []
        self.captures = {}

    def check_node(self, depth):
        self.budget -= 1
        if self.budget < 0:
            raise ValueError('scope IR node budget exceeded')
        if depth > MAX_DEPTH:
            raise ValueError('scope IR nesting limit exceeded')

    @staticmethod
    def check_name(name):
        if not isinstance(name, str) or not NAME.fullmatch(name):
            raise ValueError(f'invalid scope IR name: {name!r}')

    def bind(self, scope, name, origin):
        self.check_name(name)
        binding = Binding(len(self.bindings), name, scope.function, origin)
        self.bindings.append(binding)
        scope.locals[name] = binding

    def access(self, scope, name, operation):
        self.check_name(name)
        binding = scope.lookup(name)
        owner = scope.function
        if binding is None:
            self.accesses.append(Access(owner, name, operation, 'external', None))
            return
        resolution = 'local' if owner == binding.owner else 'capture'
        self.accesses.append(Access(owner, name, operation, resolution, binding.id))
        frame = owner
        while frame != binding.owner:
            flags = self.captures.setdefault((frame, binding.id), set())
            flags.add(operation if frame == owner else 'forwarded')
            frame = self.parents[frame]

    def expr(self, node, scope, depth):
        self.check_node(depth)
        if isinstance(node, Ref):
            self.access(scope, node.name, 'read')
        elif isinstance(node, Literal):
            return
        elif isinstance(node, Call):
            self.expr(node.callee, scope, depth + 1)
            for arg in node.arguments:
                self.expr(arg, scope, depth + 1)
        elif isinstance(node, Function):
            function = len(self.parents)
            self.parents.append(scope.function)
            child = _Scope(scope, function)
            for param in node.parameters:
                self.check_node(depth + 1)
                self.check_name(param)
                if param in child.locals:
                    raise ValueError('duplicate parameter in scope IR')
                self.bind(child, param, 'parameter')
            if not isinstance(node.body, Block):
                raise TypeError('scope IR function body must be a Block')
            self.stmt(node.body, child, depth + 1)
        else:
            raise TypeError(f'not a scope IR expression: {type(node).__name__}')

    def stmt(self, node, scope, depth):
        self.check_node(depth)
        if isinstance(node, Block):
            child = _Scope(scope, scope.function)
            for statement in node.statements:
                self.stmt(statement, child, depth + 1)
        elif isinstance(node, Local):
            if node.initializer is not None:
                self.expr(node.initializer, scope, depth + 1)
            self.bind(scope, node.name, 'local')
        elif isinstance(node, LocalFunction):
            if not isinstance(node.function, Function):
                raise TypeError('scope IR local function must contain a Function')
            self.bind(scope, node.name, 'local_function')
            self.expr(node.function, scope, depth + 1)
        elif isinstance(node, Assign):
            self.expr(node.value, scope, depth + 1)
            self.access(scope, node.target, 'write')
        elif isinstance(node, Use):
            self.expr(node.expression, scope, depth + 1)
        else:
            raise TypeError(f'not a scope IR statement: {type(node).__name__}')

    def result(self):
        captures = tuple(Capture(function, binding, 'read' in flags, 'write' in flags,
                                 'forwarded' in flags)
                         for (function, binding), flags in sorted(self.captures.items()))
        return Result(tuple(self.parents), tuple(self.bindings), tuple(self.accesses), captures)


def analyze(program: Block, *, max_nodes: int = 10_000) -> Result:
    """Return syntactic declarations, uses and captures in deterministic order."""
    if type(max_nodes) is not int or max_nodes < 1:
        raise ValueError('scope IR node budget must be a positive integer')
    if not isinstance(program, Block):
        raise TypeError('scope IR program must be a Block')
    analyzer = _Analyzer(max_nodes)
    analyzer.stmt(program, _Scope(None, 0), 0)
    return analyzer.result()
