#!/usr/bin/env python3 -I
"""WCAG 2.x contrast check for category colours.

usage: contrast.py '#RRGGBB' ['#RRGGBB' ...] [--against '#RRGGBB']
       contrast.py --json <categories.json> [--against '#RRGGBB']   # microCMS list response or array
       contrast.py --selftest
"""
import json, re, sys

HEX = re.compile(r"^#[0-9A-Fa-f]{6}$")

def srgb_to_linear(c):
    c /= 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

def luminance(hexstr):
    r, g, b = (int(hexstr[i:i + 2], 16) for i in (1, 3, 5))
    return 0.2126 * srgb_to_linear(r) + 0.7152 * srgb_to_linear(g) + 0.0722 * srgb_to_linear(b)

def ratio(a, b):
    la, lb = luminance(a), luminance(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)

def judge(color, against=None):
    if not isinstance(color, str) or not HEX.match(color):
        return {"color": color, "valid": False}
    white, black = ratio(color, "#FFFFFF"), ratio(color, "#000000")
    use_white = white >= black
    best = white if use_white else black
    row = {"color": color.upper(), "valid": True, "white": round(white, 2), "black": round(black, 2),
           "text": "白" if use_white else "黒", "ok": best >= 4.5}
    if against:
        row["against"] = against.upper(); row["against_ratio"] = round(ratio(color, against), 2)
    return row

def main(argv):
    if argv == ["--selftest"]:
        assert round(ratio("#FFFFFF", "#000000"), 1) == 21.0
        assert judge("#0000FF")["text"] == "白" and judge("#0000FF")["white"] == 8.59
        assert judge("#FFFF00")["text"] == "黒" and judge("#FFFF00")["white"] == 1.07
        assert judge("#FF8800")["text"] == "黒" and not judge("#FF8800")["ok"] is None
        assert judge("#GGGGGG")["valid"] is False and judge(None)["valid"] is False and judge("FF8800")["valid"] is False
        print("selftest ok"); return
    against = None
    if "--against" in argv:
        i = argv.index("--against"); against = argv[i + 1]; argv = argv[:i] + argv[i + 2:]
    items = []
    if argv[:1] == ["--json"]:
        data = json.load(open(argv[1]))
        contents = data.get("contents", data) if isinstance(data, dict) else data
        items = [(c.get("id", "?"), c.get("color")) for c in contents]
    else:
        items = [(f"#{n}", h) for n, h in enumerate(argv, 1)]
    if not items:
        sys.exit(__doc__)
    hdr = "| id | color | 妥当性 | 対白 | 対黒 | 採用文字色 | 判定 |" + (" | 対指定色 |" if against else "")
    print(hdr); print("|---" * (hdr.count("|") - 1) + "|")
    bad = []
    for cid, color in items:
        j = judge(color, against)
        if not j["valid"]:
            print(f"| {cid} | {color!r} | 不正値 → フォールバック | — | — | — | 要修正 |" + (" — |" if against else "")); bad.append(cid); continue
        verdict = "OK" if j["ok"] else "要変更（4.5:1 未満）"
        if not j["ok"]: bad.append(cid)
        extra = f" {j['against_ratio']} |" if against else ""
        print(f"| {cid} | {j['color']} | OK | {j['white']} | {j['black']} | {j['text']} | {verdict} |{extra}")
    print(f"\n{len(items)} 件中、要対応 {len(bad)} 件: {', '.join(bad) or 'なし'}")

if __name__ == "__main__":
    main(sys.argv[1:])
