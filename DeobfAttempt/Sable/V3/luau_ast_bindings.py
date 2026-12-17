"""Compiler-linked lexical inventory of bounded reviewed Luau AST JSON.

Declaration spans and function owners are syntax evidence, not proof of
runtime target, actual captured value, or original VM slot. No Luau execution.
Join a direct local callee to a local use by owner and effective_callee_span
if present, falling back to callee_span. The latter is always the surface span.
"""
import json

from luau_ast_observations import finite_number, kind, name, span, strict_object

MAX_BYTES, MAX_DEPTH, MAX_NODES = 64 << 10, 48, 4096
DECL = {
    ('AstStatLocal', 'vars'): 'local',
    ('AstStatLocalFunction', 'name'): 'local_function',
    ('AstExprFunction', 'args'): 'parameter',
    ('AstExprFunction', 'self'): 'parameter',
    ('AstStatFor', 'var'): 'loop_local',
    ('AstStatForIn', 'vars'): 'loop_local',
}
SUPPORTED = set('''
AstStatBlock AstStatAssign AstStatBreak AstStatCompoundAssign AstStatExpr
AstStatFor AstStatForIn AstStatIf AstStatLocal AstStatLocalFunction AstStatReturn
AstStatWhile AstExprBinary AstExprCall AstExprConstantBool AstExprConstantNil
AstExprConstantNumber AstExprConstantString AstExprFunction AstExprGlobal
AstExprGroup AstExprTable AstExprUnary AstExprIndexExpr AstExprIndexName AstExprLocal AstLocal
AstTypeList AstTypeReference AstTypeTypeof
'''.split())
CALL_FORM = {'AstExprLocal': 'local_callee', 'AstExprGlobal': 'global_callee',
             'AstExprIndexName': 'named_member_callee', 'AstExprIndexExpr': 'indexed_callee'}


def binding_inventory(raw: bytes, *, producer_status: int) -> dict:
    if type(producer_status) is not int or producer_status != 0:
        raise ValueError('luau-ast did not report success')
    if not isinstance(raw, bytes) or len(raw) > MAX_BYTES:
        raise ValueError('expected bounded AST JSON bytes')
    try:
        box = json.loads(raw.decode('utf-8'), object_pairs_hook=strict_object,
                         parse_constant=finite_number, parse_float=finite_number)
    except RecursionError as exc:
        raise ValueError('AST JSON nesting limit exceeded') from exc
    if not isinstance(box, dict) or kind(root := box.get('root')) != 'AstStatBlock':
        raise ValueError('expected an AST root block')
    if not isinstance(box.get('commentLocations'), list):
        raise ValueError('expected commentLocations for the pinned schema')

    functions = [{'id': 0, 'parent': None, 'span': span(root)}]
    declarations = {}
    local_uses, global_uses, calls, selectors = [], [], [], []
    visited = 0

    def walk(node, owner, parent, field, in_type, depth):
        nonlocal visited
        visited += 1
        if depth > MAX_DEPTH or visited > MAX_NODES:
            raise ValueError('AST inventory budget exceeded')
        if isinstance(node, list):
            for member in node:
                walk(member, owner, parent, field, in_type, depth + 1)
            return
        if not isinstance(node, dict):
            return
        tag = kind(node)
        if not isinstance(tag, str) or tag not in SUPPORTED:
            raise ValueError(f'unsupported AST node: {tag!r}')
        if tag == 'AstExprTable' and node.get('items') != []:
            raise ValueError('only empty table constructors are supported')
        in_type = in_type or tag.startswith('AstType')
        if tag == 'AstStatBlock':
            body = node.get('body')
            if not isinstance(body, list) or not all(
                isinstance(t := kind(child), str) and t.startswith('AstStat') for child in body
            ):
                raise ValueError('unsupported statement in AST block')
        if tag == 'AstExprFunction':
            functions.append({'id': len(functions), 'parent': owner, 'span': span(node)})
            owner = len(functions) - 1
        if tag == 'AstLocal':
            origin = DECL.get((parent, field))
            if origin is None:
                raise ValueError('unsupported local declaration position')
            ident = (name(node, 'name'), span(node))
            if ident in declarations:
                raise ValueError('ambiguous declaration identity')
            declarations[ident] = dict(id=len(declarations), name=ident[0], span=ident[1],
                                       owner=owner, declaration_kind=origin)
        elif tag == 'AstExprLocal':
            binder = node.get('local')
            if kind(binder) != 'AstLocal':
                raise ValueError('missing parser-linked local declaration')
            ident = (name(binder, 'name'), span(binder))
            local_uses.append((ident, dict(span=span(node), owner=owner, in_type_syntax=in_type)))
            return
        elif tag == 'AstExprGlobal':
            global_uses.append(dict(name=name(node, 'global'), span=span(node), owner=owner,
                                    in_type_syntax=in_type))
        elif tag == 'AstExprCall':
            surface = node.get('func')
            target = surface
            while kind(target) == 'AstExprGroup':
                target = target.get('expr')
            target_kind = kind(target)
            if not isinstance(target_kind, str):
                raise ValueError('missing or invalid call expression')
            form = CALL_FORM.get(target_kind, 'other_callee')
            target_name = None
            if form == 'global_callee':
                target_name = name(target, 'global')
            elif form == 'local_callee' and kind(target.get('local')) == 'AstLocal':
                target_name = name(target['local'], 'name')
            elif form == 'named_member_callee':
                field_name = name(target, 'index')
                base = target.get('expr')
                separator = ':' if target.get('op') == ':' else '.'
                target_name = (name(base, 'global') + separator + field_name
                               if kind(base) == 'AstExprGlobal' else field_name)
            call = dict(form=form, syntax_name=target_name, span=span(node),
                        callee_span=span(surface), owner=owner, in_type_syntax=in_type,
                        runtime_target_verified=False)
            if target is not surface:
                call['effective_callee_span'] = span(target)
            calls.append(call)
        elif tag in ('AstExprIndexName', 'AstExprIndexExpr'):
            selectors.append(dict(form='named' if tag == 'AstExprIndexName' else 'indexed',
                                  span=span(node), owner=owner, in_type_syntax=in_type))
        for key, value in node.items():
            if isinstance(value, (dict, list)):
                walk(value, owner, tag, key, in_type, depth + 1)

    walk(root, 0, '', '', False, 0)
    resolved = []
    for ident, use in local_uses:
        if ident not in declarations:
            raise ValueError('parser-linked declaration absent from supported AST')
        decl = declarations[ident]
        frame = use['owner']
        while frame is not None and frame != decl['owner']:
            frame = functions[frame]['parent']
        if frame is None:
            raise ValueError('reference resolves outside its lexical ancestors')
        resolved.append(dict(use, name=ident[0], declaration=decl['id'],
                             relation='same_function' if decl['owner'] == use['owner']
                             else 'outer_function_reference'))
    return dict(scope='parser_linked_lexical_inventory', original_runtime='not_tested',
                functions=functions, declarations=list(declarations.values()),
                local_uses=resolved, global_uses=global_uses, calls=calls, selectors=selectors)
