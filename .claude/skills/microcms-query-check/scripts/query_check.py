#!/usr/bin/env python3 -I
"""Check a microCMS content-API query string against a schema snapshot.

usage: query_check.py <snapshot.json> <endpoint> '<query string>'
       query_check.py --selftest
Rules live in ../references/query-rules.md (C = confirmed, E = estimated). Findings from E rules
must be verified with the official docs (microcms-docs skill) before being reported as violations.
"""
import json, re, sys
from urllib.parse import parse_qsl

OPS = {  # kind -> allowed operators (see query-rules.md; confidence per rule noted in output)
    "text": {"equals", "not_equals", "contains", "not_contains", "exists", "not_exists", "begins_with"},
    "textArea": {"equals", "not_equals", "contains", "not_contains", "exists", "not_exists", "begins_with"},
    "richEditor": {"contains", "not_contains", "exists", "not_exists"},
    "richEditorV2": {"contains", "not_contains", "exists", "not_exists"},
    "number": {"equals", "not_equals", "less_than", "greater_than", "exists", "not_exists"},
    "boolean": {"equals", "not_equals", "exists", "not_exists"},
    "date": {"equals", "not_equals", "less_than", "greater_than", "exists", "not_exists"},
    "select": {"contains", "not_contains", "exists", "not_exists"},
    "relation": {"equals", "not_equals", "exists", "not_exists"},
    "relationList": {"contains", "not_contains", "exists", "not_exists"},
    "media": {"exists", "not_exists"}, "mediaList": {"exists", "not_exists"}, "file": {"exists", "not_exists"},
    "iframe": {"exists", "not_exists"}, "custom": {"exists", "not_exists"}, "repeater": {"exists", "not_exists"},
    "_system": {"equals", "not_equals", "less_than", "greater_than", "exists", "not_exists"},
}
ORDERABLE = {"number", "date", "boolean", "text", "_system"}
SYSTEM = {"id", "createdAt", "updatedAt", "publishedAt", "revisedAt"}
CONFIRMED = {("boolean", "equals"), ("relation", "equals")}  # measured in this project
COND = re.compile(r"^([A-Za-z0-9_.]+)\[([a-z_]+)\](.*)$")

def fields_of(snapshot, endpoint):
    api = snapshot["apis"].get(endpoint)
    if api is None:
        return None
    return {f["fieldId"]: f.get("kind") for f in api["apiFields"]}

def check(fields, query):
    out = []
    params = parse_qsl(query, keep_blank_values=True)
    for key, val in params:
        if key == "filters":
            for cond in re.split(r"\[and\]|\[or\]", val):
                m = COND.match(cond)
                if not m:
                    out.append(("filters", cond, "書式が `field[op]value` ではない", "C")); continue
                field, op, _ = m.groups()
                if "." in field:
                    out.append(("filters", cond, "参照先フィールドでの絞り込み。エラーにならず 0 件になる（参照先の ID で絞るか、取得後にアプリ側で絞る）", "C")); continue
                kind = "_system" if field in SYSTEM else fields.get(field)
                if kind is None:
                    out.append(("filters", cond, f"フィールド `{field}` はスキーマに存在しない", "C")); continue
                if op not in OPS.get(kind, set()):
                    out.append(("filters", cond, f"種別 `{kind}` で演算子 `{op}` は使えない見込み", "C" if (kind, op) in CONFIRMED else "E"))
        elif key == "orders":
            for f in val.split(","):
                f = f.strip().lstrip("-")
                kind = "_system" if f in SYSTEM else fields.get(f)
                if kind is None:
                    out.append(("orders", f, f"フィールド `{f}` はスキーマに存在しない", "C"))
                elif kind not in ORDERABLE:
                    out.append(("orders", f, f"種別 `{kind}` では並び替えできない見込み", "E"))
        elif key == "fields":
            for f in val.split(","):
                root = f.strip().split(".")[0]
                if root not in SYSTEM and root not in fields:
                    out.append(("fields", f, f"フィールド `{root}` はスキーマに存在しない", "C"))
        elif key == "limit":
            try:
                if int(val) > 100: out.append(("limit", val, "上限 100 を超えている見込み", "E"))
                if int(val) < 0: out.append(("limit", val, "負の値", "C"))
            except ValueError:
                out.append(("limit", val, "整数ではない", "C"))
        elif key == "depth":
            if not val.isdigit() or not 0 <= int(val) <= 3:
                out.append(("depth", val, "0〜3 の整数ではない見込み", "E"))
        elif key not in {"offset", "q", "ids", "draftKey", "richEditorFormat"}:
            out.append((key, val, "未知のパラメータ", "E"))
    return out, len(params)

def main(argv):
    if argv == ["--selftest"]:
        f = {"nameJa": "text", "isVisible": "boolean", "sortOrder": "number", "category": "relation", "tags": "select"}
        r, _ = check(f, "filters=isVisible[equals]true[and]category[equals]abc&orders=sortOrder&limit=100&fields=id,nameJa")
        assert r == [], r
        r, _ = check(f, "filters=category.isVisible[equals]true&orders=category&limit=101&filters=tags[equals]x&filters=nope[equals]1")
        kinds = [x[0] + ":" + x[2][:6] for x in r]
        assert len(r) == 5, r
        print("selftest ok"); return
    if len(argv) != 3:
        sys.exit(__doc__)
    snapshot = json.load(open(argv[0])); fields = fields_of(snapshot, argv[1])
    if fields is None:
        sys.exit(f"endpoint {argv[1]!r} はスナップショットにない: {sorted(snapshot['apis'])}")
    findings, n = check(fields, argv[2])
    if not findings:
        print(f"検査項目 {n} 件、指摘なし（スナップショット: {argv[0]}）"); return
    print("| パラメータ | 対象 | 指摘 | 確度 |\n|---|---|---|---|")
    for p, t, msg, conf in findings:
        print(f"| {p} | `{t}` | {msg} | {conf} |")
    print(f"\n{len(findings)} 件。確度 E の指摘は microcms-docs で公式ページを確認してから報告する。")

if __name__ == "__main__":
    main(sys.argv[1:])
