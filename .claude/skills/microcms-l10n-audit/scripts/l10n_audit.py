#!/usr/bin/env python3 -I
"""Audit translation completeness per content item.

usage: l10n_audit.py [--missing] <list.json> ja:xx [ja:xx ...]   # list.json = microCMS list response or array
       l10n_audit.py --selftest
Classifies each item as 完全 / 未翻訳 / 片側のみ. Prints counts and the IDs needing attention only.
xx is any target field (titleEn, titleEs, ...). --missing also lists every 未翻訳 item with its empty
fields, for filling them in (microcms-translate-draft).
"""
import json, sys

def classify(item, pairs):
    present = [bool(str(item.get(en) or "").strip()) for _, en in pairs]
    if all(present): return "完全", []
    if not any(present): return "未翻訳", [xx for _, xx in pairs]
    return "片側のみ", [en for (ja, en), p in zip(pairs, present) if not p]

def audit(contents, pairs):
    counts = {"完全": 0, "未翻訳": 0, "片側のみ": 0}; partial = []; untranslated = []
    for c in contents:
        status, missing = classify(c, pairs)
        counts[status] += 1
        if status == "片側のみ": partial.append((c.get("id", "?"), missing))
        if status == "未翻訳": untranslated.append((c.get("id", "?"), missing))
    return counts, partial, untranslated

def main(argv):
    if argv == ["--selftest"]:
        pairs = [("titleJa", "titleEn"), ("descriptionJa", "descriptionEn")]
        data = [{"id": "a", "titleEn": "T", "descriptionEn": "D"}, {"id": "b"}, {"id": "c", "titleEn": "T"}, {"id": "d", "titleEn": " ", "descriptionEn": "D"}]
        counts, partial, untranslated = audit(data, pairs)
        assert counts == {"完全": 1, "未翻訳": 1, "片側のみ": 2}, counts
        assert partial == [("c", ["descriptionEn"]), ("d", ["titleEn"])], partial
        assert untranslated == [("b", ["titleEn", "descriptionEn"])], untranslated
        print("selftest ok"); return
    missing_mode = argv[:1] == ["--missing"]
    if missing_mode: argv = argv[1:]
    if len(argv) < 2:
        sys.exit(__doc__)
    data = json.load(open(argv[0]))
    contents = data.get("contents", data) if isinstance(data, dict) else data
    pairs = [tuple(p.split(":", 1)) for p in argv[1:]]
    target_keys = {xx for _, xx in pairs}
    if contents and not any(k in c for c in contents for k in target_keys):
        print(f"翻訳先フィールド {sorted(target_keys)} がレスポンスにない（スキーマ未追加、全件が空、または fields 指定漏れ）。{len(contents)} 件を確認。")
        if not missing_mode: return
    counts, partial, untranslated = audit(contents, pairs)
    print("| 区分 | 件数 |\n|---|---|")
    for k, v in counts.items(): print(f"| {k} | {v} |")
    if partial:
        print("\n片側のみ（要対応）:\n| id | 欠けているフィールド |\n|---|---|")
        for cid, miss in partial: print(f"| {cid} | {', '.join(miss)} |")
    else:
        print("\n片側のみ: なし")
    if missing_mode and untranslated:
        print("\n未翻訳:\n| id | 空のフィールド |\n|---|---|")
        for cid, miss in untranslated: print(f"| {cid} | {', '.join(miss)} |")

if __name__ == "__main__":
    main(sys.argv[1:])
