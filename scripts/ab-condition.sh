#!/usr/bin/env bash
# A/B 実験: microCMS MCP・Agent Skills の有無（A: なし、B: あり）で Claude Code の成果を比べる（Qiita 記事の検証）。手順は docs/experiments/README.md。
# A/B 実験の条件切替。対象の作業ツリー（git worktree）のルートで実行する。
#   bash scripts/ab-condition.sh A|B|status
# A: microCMS MCP 無効（.mcp.json → .mcp.json.disabled）、Skills 無効（.claude/skills → .claude/skills.disabled）
# B: 両方有効
# 切替後に有効状態を表示する。試行記録にはこの出力を保存する。
set -eu
cmd="${1:-status}"
move() { # move <from> <to>
  if [ -e "$1" ]; then
    [ -e "$2" ] && { echo "both $1 and $2 exist; resolve by hand" >&2; exit 1; }
    mv "$1" "$2"
  fi
}
case "$cmd" in
  A) move .mcp.json .mcp.json.disabled;  move .claude/skills .claude/skills.disabled ;;
  B) move .mcp.json.disabled .mcp.json;  move .claude/skills.disabled .claude/skills ;;
  status) ;;
  *) echo "usage: $0 A|B|status" >&2; exit 2 ;;
esac
echo "== condition status ($(pwd)) =="
echo "MCP config : $([ -f .mcp.json ] && echo 'ENABLED (.mcp.json)' || echo 'disabled')"
echo "Skills dir : $([ -d .claude/skills ] && echo "ENABLED ($(ls .claude/skills | grep -v -E '^(README.md|LICENSE)' | tr '\n' ' '))" || echo 'disabled')"
if command -v claude >/dev/null 2>&1; then
  echo "-- claude mcp list (project scope) --"
  claude mcp list 2>/dev/null | grep -i microcms || echo "(no microcms MCP server registered)"
fi
