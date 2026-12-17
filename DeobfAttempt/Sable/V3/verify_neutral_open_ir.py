"""Verify the small, non-executable neutral Sable evidence graph. Never imports Luau."""
import argparse
import hashlib
import json
import re
from pathlib import Path

SHA = "bd7e96675bb2d501d092e3cde254f58e7491ae2a39a5113951db4f218329c44e"
SIZE = 3504552
# factory key, prefix end, three function offsets/arities, two return offsets, capture reads
EVIDENCE = {
    15784: (3452085, 3452216, ((3452093, 4), (3452117, 4), (3452206, 0)),
            (3452110, 3452199), (3452142, 3452155, 3452168, 3452181, 3452194)),
    16103: (17515, 17649, ((17523, 4), (17547, 4), (17636, 2)),
            (17540, 17629), (17572, 17585, 17598, 17611, 17624)),
    16147: (15500, 15560, ((15508, 3), (15530, 0), (15547, 2)),
            (15523, 15540), ()),
    16260: (3502963, 3503094, ((3502971, 5), (3502997, 4), (3503073, 6)),
            (3502990, 3503066), (3503022, 3503035, 3503048, 3503061)),
}
LAYERS = ("outer", "creator", "operation")
RECEIVERS = {15784: "creator_capture", 16103: "creator_capture",
             16147: "operation_formal", 16260: "operation_formal"}
FIELDS = {
    15784: ((3452274, "_registries", "read"),),
    16103: ((17746, "_registries", "read"),),
    16147: ((15598, "_contexts", "read"), (15613, "_contexts", "write")),
    16260: ((3503140, "_contexts", "read"), (3503777, "_records", "read"),
            (3503823, "_records", "write")),
}
UNRESOLVED = {"ttl_shared_registry", "context_writer_and_ring_shared_table",
              "error_reporter_to_ring", "constructors_and_capture_providers"}

FORMAL_POSITIONS = {15784: [1], 16103: [1, 2, 3], 16260: [1]}
RESOLVED_FORMAL = {15784: 1, 16103: 3, 16260: 1}

def require(condition, label):
    if not condition:
        raise ValueError(f"unverified {label}")

def keys(obj, *fields):
    require(type(obj) is dict and obj.keys() == set(fields), "object shape")

def unique(pairs):
    out = {}
    for key, value in pairs:
        require(key not in out, "duplicate JSON key")
        out[key] = value
    return out

def exact_integer(value, expected):
    return type(value) is int and value == expected

def validate(data):
    keys(data, "schema_version", "scope", "source", "factories",
         "shared_instance_links", "cross_factory_call_edges", "unresolved")
    require(exact_integer(data["schema_version"], 1), "schema")
    require(data["scope"] == "neutral_open_structure_only", "scope")
    src = data["source"]
    keys(src, "sha256", "bytes", "offset_convention", "executed")
    require(src["sha256"] == SHA and exact_integer(src["bytes"], SIZE)
            and src["offset_convention"] == "absolute_zero_based_bytes"
            and src["executed"] is False, "source pin")
    require(data["shared_instance_links"] == [] and data["cross_factory_call_edges"] == [],
            "inter-factory claim")
    known = set()
    for f in data["factories"]:
        keys(f, "factory_id", "key_offset", "prefix_end_exclusive", "nodes", "edges",
             "capture_vector", "receiver", "operation")
        fid = f["factory_id"]
        require(type(fid) is int and fid in EVIDENCE and fid not in known, "factory")
        known.add(fid)
        start, end, nodes, returns, slots = EVIDENCE[fid]
        require(exact_integer(f["key_offset"], start)
                and exact_integer(f["prefix_end_exclusive"], end), "prefix")
        require(len(f["nodes"]) == 3 and len(f["edges"]) == 2, "closure shape")
        for (off, arity), layer, node in zip(nodes, LAYERS, f["nodes"]):
            keys(node, "layer", "offset", "arity")
            require(node["layer"] == layer and exact_integer(node["offset"], off)
                    and exact_integer(node["arity"], arity), "node")
        for i, (off, edge) in enumerate(zip(returns, f["edges"])):
            keys(edge, "from", "to", "type", "site_offset", "evidence")
            require((edge["from"], edge["to"], edge["type"], edge["evidence"])
                    == (LAYERS[i], LAYERS[i+1], "literal_return", "observed_static")
                    and exact_integer(edge["site_offset"], off), "return edge")
        cap = f["capture_vector"]
        if not slots:
            require(cap is None, "absent vector")
        else:
            keys(cap, "layer", "formal_positions", "resolved_formal", "reads")
            formal_positions = cap["formal_positions"]
            resolved = RESOLVED_FORMAL[fid]
            require(cap["layer"] == "creator" and type(formal_positions) is list
                    and all(type(x) is int for x in formal_positions)
                    and formal_positions == FORMAL_POSITIONS[fid]
                    and ((cap["resolved_formal"] is None) if resolved is None else
                         exact_integer(cap["resolved_formal"], resolved))
                    and len(cap["reads"]) == len(slots), "capture vector")
            for j, (off, read) in enumerate(zip(slots, cap["reads"]), 1):
                keys(read, "slot", "read_offset", "role", "provider")
                require(exact_integer(read["slot"], j) and exact_integer(read["read_offset"], off)
                        and read["provider"] is None and type(read["role"]) is str, "capture read")
        receiver = f["receiver"]
        keys(receiver, "source", "index", "instance", "field_accesses")
        require(receiver["source"] == RECEIVERS[fid] and exact_integer(receiver["index"], 1)
                and receiver["instance"] is None
                and len(receiver["field_accesses"]) == len(FIELDS[fid]), "receiver")
        for (off, field, access), hit in zip(FIELDS[fid], receiver["field_accesses"]):
            keys(hit, "byte", "field", "access")
            require(exact_integer(hit["byte"], off) and (hit["field"], hit["access"]) == (field, access),
                    "field")
        keys(f["operation"], "label", "phase_order")
        require(type(f["operation"]["label"]) is str and type(f["operation"]["phase_order"]) is list
                and all(type(x) is str for x in f["operation"]["phase_order"]), "annotation shape")
    require(known == EVIDENCE.keys(), "factory set")
    unresolved = set()
    for row in data["unresolved"]:
        keys(row, "subject", "status", "provider", "needs")
        require(row["subject"] in UNRESOLVED and row["subject"] not in unresolved
                and row["status"] == "unknown" and row["provider"] is None
                and type(row["needs"]) is str, "unresolved claim")
        unresolved.add(row["subject"])
    require(unresolved == UNRESOLVED, "unknown set")

def verify_original(src):
    """Check only the fixed neutral prefixes and field tokens, never execute anything."""
    require(len(src) == SIZE and hashlib.sha256(src).hexdigest() == SHA, "original digest")
    header = re.compile(rb"function\s*\(([A-Za-z0-9_,\s]*)\)")
    for fid, (start, end, nodes, returns, slots) in EVIDENCE.items():
        key = str(fid).encode()
        key_match = re.match(rb"\[" + key + rb"\]\s*=\s*", src[start:end])
        require(key_match is not None and start + key_match.end() == nodes[0][0], "literal key")
        for i, (off, arity) in enumerate(nodes):
            match = header.match(src, off, end)
            require(match is not None, "literal header")
            args = [a.strip() for a in match[1].split(b",") if a.strip()]
            require(len(args) == arity, "literal arity")
            if i:
                require(re.fullmatch(rb"return\s*", src[returns[i-1]:off]) is not None, "literal return")
            if i == 1 and slots:
                for j, pos in enumerate(slots, 1):
                    token = re.match(rb"[A-Za-z_][A-Za-z0-9_]*", src[pos:end])
                    require(token is not None, "literal capture variable")
                    require([k for k, arg in enumerate(args, 1) if arg == token[0]]
                            == FORMAL_POSITIONS[fid], "formal spelling group")
                    form = re.escape(token[0]) + rb"\s*\[\s*" + str(j).encode() + rb"\s*\]"
                    require(re.match(form, src[pos:end]) is not None, "literal slot")
        for off, field, _ in FIELDS[fid]:
            require(src[off:off+len(field)] == field.encode(), "literal field")
def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ir", type=Path)
    parser.add_argument("--original", type=Path)
    args = parser.parse_args()
    validate(json.loads(args.ir.read_text(encoding="utf-8"), object_pairs_hook=unique))
    if args.original is not None:
        verify_original(args.original.read_bytes())
    print("Validated neutral structural evidence; no original code executed.")

if __name__ == "__main__":
    main()
