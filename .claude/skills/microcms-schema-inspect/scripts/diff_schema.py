#!/usr/bin/env python3 -I
"""Compare a live microCMS schema snapshot with the repository's schema files.

usage: diff_schema.py <snapshot.json> <schemas-dir>
       diff_schema.py --selftest

<schemas-dir> holds one file per API, named <endpoint>.json, exactly as exported from the
admin UI ("API 設定 → API スキーマ → エクスポート"); the same files are what readers import.

Both inputs are normalized to {endpoint: {fieldId: (kind, required, referenced_endpoint)}}.
Prints a Markdown table. Exit code 0 always (a diff is information, not an error).
"""
import json, sys


def norm_snapshot(d):
    out = {}
    for ep, api in d.get("apis", {}).items():
        out[ep] = {f["fieldId"]: (f.get("kind"), bool(f.get("required")), f.get("referencedApiEndpoint"))
                   for f in api.get("apiFields", [])}
    return out


def norm_export(d):
    return {f["fieldId"]: (f.get("kind"), bool(f.get("required")), f.get("referencedApiEndpoint"))
            for f in d.get("apiFields", [])}


def load_schemas_dir(path):
    import pathlib
    return {p.stem: norm_export(json.load(open(p, encoding="utf-8")))
            for p in sorted(pathlib.Path(path).glob("*.json"))}


def fmt(t):
    if t is None:
        return "—"
    kind, req, ref = t
    s = f"{kind}{' (必須)' if req else ''}"
    return s + (f" → {ref}" if ref else "")


def diff(repo, live):
    rows = []
    for ep in sorted(set(repo) | set(live)):
        r, l = repo.get(ep), live.get(ep)
        if r is None or l is None:
            rows.append((ep, "*", "API がリポジトリにのみ存在" if l is None else "API が実サービスにのみ存在", "あり" if r else "—", "あり" if l else "—"))
            continue
        for fid in sorted(set(r) | set(l)):
            a, b = r.get(fid), l.get(fid)
            if a == b:
                continue
            status = "リポジトリにのみ存在" if b is None else "実サービスにのみ存在" if a is None else "定義が異なる"
            rows.append((ep, fid, status, fmt(a), fmt(b)))
    return rows


def main(argv):
    if argv[1:] == ["--selftest"]:
        repo = {"a": {"x": ("text", True, None), "y": ("text", False, None)}}
        live = {"a": {"x": ("text", True, None), "y": ("number", False, None), "z": ("boolean", False, None)}, "b": {}}
        got = diff(repo, live)
        assert [(r[0], r[1], r[2]) for r in got] == [("a", "y", "定義が異なる"), ("a", "z", "実サービスにのみ存在"), ("b", "*", "API が実サービスにのみ存在")], got
        assert diff(repo, repo) == []
        exported = {"apiFields": [{"fieldId": "c", "kind": "relation", "required": True, "referencedApiEndpoint": "cats"}]}
        assert norm_export(exported) == {"c": ("relation", True, "cats")}
        print("selftest ok"); return
    if len(argv) != 3:
        sys.exit(__doc__)
    live = norm_snapshot(json.load(open(argv[1], encoding="utf-8")))
    repo = load_schemas_dir(argv[2])
    rows = diff(repo, live)
    total = sum(len(v) for v in live.values())
    if not rows:
        print(f"差分なし（{len(live)} API、{total} フィールドを比較）"); return
    print("| endpoint | fieldId | 状態 | リポジトリ（schemas/） | 実サービス（MCP） |")
    print("|---|---|---|---|---|")
    for r in rows:
        print("| " + " | ".join(r) + " |")
    print(f"\n{len(rows)} 件の差分（{len(live)} API、{total} フィールドを比較）")


if __name__ == "__main__":
    main(sys.argv)
