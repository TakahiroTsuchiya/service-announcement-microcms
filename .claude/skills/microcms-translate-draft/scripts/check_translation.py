#!/usr/bin/env python3 -I
"""Check machine translations before they are written to microCMS as drafts.

usage: check_translation.py <drafts.json>    # [{"endpoint", "id", "field", "source", "text"}, ...]
       check_translation.py --selftest
NG (do not write): empty text, text equal to the source, kana/kanji left in the text.
要確認 (write, but tell the human): line count, "■" or "- " bullet count, or a number from the source missing.
Exit status 1 when any NG.
"""
import json, re, sys

JAPANESE = re.compile(r"[぀-ヿ一-鿿]")
FULLWIDTH = re.compile(r"[　-〿！-～]")

def numbers(text):
    text = text.translate({c: c - 0xFEE0 for c in range(0xFF10, 0xFF1A)})  # fullwidth digits
    return sorted(re.sub(r"(?<=\d)[,.](?=\d{3}\b)", "", n) for n in re.findall(r"\d[\d,.]*\d|\d", text))

def check(d):
    src, txt = d["source"], d.get("text") or ""
    ng, warn = [], []
    if not txt.strip(): ng.append("空")
    elif txt.strip() == src.strip(): ng.append("原文と同じ")
    if JAPANESE.search(txt): ng.append("かな・漢字が残っている")
    if FULLWIDTH.search(txt): warn.append("全角の記号")
    if src.count("\n") != txt.count("\n"): warn.append(f"行数 {src.count(chr(10)) + 1}→{txt.count(chr(10)) + 1}")
    for mark, name in (("■", "■"), ("\n- ", "箇条書き")):
        if src.count(mark) != txt.count(mark): warn.append(f"{name}の数 {src.count(mark)}→{txt.count(mark)}")
    missing = [n for n in numbers(src) if n not in numbers(txt)]
    if missing: warn.append("数字がない: " + ", ".join(dict.fromkeys(missing)))
    return ng, warn

def main(argv):
    if argv == ["--selftest"]:
        ok = {"source": "■ 期間\n2026年11月15日 18:00\n- 5,000円以上", "text": "■ Periodo\n15/11/2026 18:00\n- Desde 5.000 ¥"}
        assert check(ok) == ([], []), check(ok)
        assert check({"source": "題", "text": ""})[0] == ["空"]
        assert check({"source": "題", "text": "題"})[0] == ["原文と同じ", "かな・漢字が残っている"]
        assert check({"source": "■ 期間\n9:20頃", "text": "Periodo: hacia las 9:30"})[1] == ["行数 2→1", "■の数 1→0", "数字がない: 20"]
        assert check({"source": "【重要】", "text": "【Importante】"})[1] == ["全角の記号"]
        print("selftest ok"); return
    if len(argv) != 1: sys.exit(__doc__)
    drafts = json.load(open(argv[0]))
    print("| endpoint | id | field | 判定 | 内容 |\n|---|---|---|---|---|")
    bad = 0
    for d in drafts:
        ng, warn = check(d)
        bad += bool(ng)
        print(f"| {d['endpoint']} | {d['id']} | {d['field']} | {'NG' if ng else '要確認' if warn else 'OK'} | {'; '.join(ng + warn)} |")
    sys.exit(1 if bad else 0)

if __name__ == "__main__":
    main(sys.argv[1:])
