#!/usr/bin/env bash
# A/B 実験: microCMS MCP・Agent Skills の有無（A: なし、B: あり）で Claude Code の成果を比べる（Qiita 記事の検証）。手順は docs/experiments/README.md。
# 盲検採点。docs/experiments/runs/<ID>/ の diff.patch と acceptance.log を匿名 ID でコピーし、
# 別セッションの claude -p にルーブリック（docs/experiments/README.md §4）だけを渡して採点させる。
#   bash scripts/ab-grade.sh anonymize <ID> [<ID> ...]   # grading/<4桁>/ を作り、対応表を grading/key.txt に封印
#   bash scripts/ab-grade.sh grade                        # grading/*/ を採点 → grading/<4桁>/score.md
#   bash scripts/ab-grade.sh reveal                       # key.txt を表示（採点後にだけ使う）
# 採点セッションには条件・ID・ブランチ名・セッションログを渡さない。MCP は ab-empty-mcp.json（サーバーなし）で切る。
set -eu
ROOT=$(git rev-parse --show-toplevel); G="$ROOT/docs/experiments/grading"; RUNS="$ROOT/docs/experiments/runs"
cmd=${1:-}; shift || true
case "$cmd" in
  anonymize)
    mkdir -p "$G"; [ -s "$G/key.txt" ] && { echo "key.txt already exists; one grading round at a time" >&2; exit 1; }
    for id in "$@"; do
      task=${id%%-*}
      while :; do code=$(printf '%04d' $((RANDOM % 10000))); [ ! -d "$G/$code" ] && break; done
      mkdir -p "$G/$code"
      # 条件が分かる文字列（A/B、ID、ブランチ）を落とす。差分の中身は変えない
      sed -E "s#$id#<run>#g" "$RUNS/$id/diff.patch" > "$G/$code/diff.patch"
      grep -v -E "Acceptance|^$" "$RUNS/$id/acceptance.log" | sed -E "s#$id#<run>#g" > "$G/$code/tests-other.log" || true
      grep -E "Acceptance|TEST (SUCCEEDED|FAILED)|BUILD FAILED" "$RUNS/$id/acceptance.log" | sed -E "s#$id#<run>#g" > "$G/$code/acceptance.log" || true
      # 課題の受け入れ条件（条件 A/B を示さない）を採点材料に含める
      sed -n "/^## 受け入れ条件/,\$p" "$ROOT/docs/experiments/prompts/$task.md" > "$G/$code/acceptance-criteria.md"
      echo "$code $id" >> "$G/key.txt"
    done
    chmod 600 "$G/key.txt"; echo "anonymized $# run(s) → $G (key sealed in key.txt)";;
  grade)
    RUBRIC=$(awk '/^## 4\. 設計品質ルーブリック/,/^## 6\./' "$ROOT/docs/experiments/README.md")
    for d in "$G"/[0-9][0-9][0-9][0-9]/; do
      code=$(basename "$d"); [ -s "$d/score.md" ] && { echo "$code already graded"; continue; }
      PROMPT="あなたは iOS アプリの変更差分を採点する審査員です。次のルーブリック（各観点 0〜3 点、合計 21 点）と重大度基準に従い、添付の差分と受け入れテスト結果だけを根拠に採点してください。各観点について必ず根拠となるファイル名と行（diff 内の該当箇所）を引用し、推測で加点しないでください。差分がどの条件・どの道具で作られたかは判断材料にしないでください。

出力形式（Markdown）:
| 観点 | 点 | 根拠（ファイル:行 と 1 文） |
…7 行…
| 合計 | N/21 | |

不具合一覧（重大度 高/中/低、根拠付き）。受け入れ条件の充足率（満たした条件数 / 全条件数、プロンプトの受け入れ条件を基準に）。

$RUBRIC

---- 課題の受け入れ条件 ----
$(cat "$d/acceptance-criteria.md" 2>/dev/null)

---- 受け入れテスト結果 ----
$(cat "$d/acceptance.log")

---- 差分（git diff） ----
$(cat "$d/diff.patch")"
      ( cd "$d" && claude -p --mcp-config "$ROOT/scripts/ab-empty-mcp.json" --strict-mcp-config --allowedTools "" --output-format json "$PROMPT" < /dev/null ) \
        | python3 -I -c 'import sys,json; d=json.load(sys.stdin); print(d.get("result","")); print(); print("<!-- grader: model=%s turns=%s cost=%s -->" % (d.get("model","?"), d.get("num_turns"), round(d.get("total_cost_usd",0),4)))' > "$d/score.md"
      echo "graded $code → $d/score.md"
    done;;
  reveal) cat "$G/key.txt";;
  *) echo "usage: $0 anonymize <ID>... | grade | reveal" >&2; exit 2;;
esac
