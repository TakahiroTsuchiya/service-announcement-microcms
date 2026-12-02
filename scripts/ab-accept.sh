#!/usr/bin/env bash
# A/B 実験: microCMS MCP・Agent Skills の有無（A: なし、B: あり）で Claude Code の成果を比べる（Qiita 記事の検証）。手順は docs/experiments/README.md。
# 既存の試行 worktree に受け入れテストを（再）適用して実行し、acceptance.log と run.md のテスト行を更新する。
#   bash scripts/ab-accept.sh <ID> <T1|T2|T3>
# 試行そのものは再実行しない。受け入れテストの修正（プロトコル変更履歴に記載）後に使う。
set -eu
ID=$1; TASK=$2
ROOT=$(git rev-parse --show-toplevel); RUNS="$ROOT/docs/experiments/runs/$ID"; WT="$ROOT/../runs/$ID"
[ -d "$WT" ] || { echo "worktree $WT not found" >&2; exit 1; }
IOS="$WT"; [ -d "$WT/ios" ] && IOS="$WT/ios"  # 土台が #63 以降なら iOS プロジェクトは ios/ の下
mask() { python3 -I -c '
import sys,os
s=sys.stdin.read()
for k in ("MICROCMS_API_KEY","MICROCMS_MCP_API_KEY","MICROCMS_SERVICE_ID"):
    v=os.environ.get(k)
    if v: s=s.replace(v,"<"+k+">")
sys.stdout.write(s)'; }
case "$TASK" in T1) ACC="T1";; T2) ACC="T1 T2";; T3) ACC="T1 T2 T3";; *) echo "unknown task" >&2; exit 2;; esac
for t in $ACC; do cp "$ROOT/docs/experiments/acceptance/$t/"*.swift "$IOS/ServiceAnnouncementTests/"; done
( cd "$IOS" && ruby -e '
  require "xcodeproj"
  p=Xcodeproj::Project.open("ServiceAnnouncement.xcodeproj"); t=p.targets.find{|x|x.name=="ServiceAnnouncementTests"}
  g=p.main_group["ServiceAnnouncementTests"]
  Dir["ServiceAnnouncementTests/Acceptance*.swift"].each{|f| b=File.basename(f); next if g.files.any?{|x|x.path==b}; t.add_file_references([g.new_file(b)]) }
  p.save' )
( cd "$IOS" && xcodebuild -project ServiceAnnouncement.xcodeproj -scheme ServiceAnnouncement \
    -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2' -derivedDataPath "$WT/../DerivedData-$ID" \
    CODE_SIGNING_ALLOWED=NO test 2>&1 | grep -E "error:|Test Case .* (passed|failed)|Executed|TEST (SUCCEEDED|FAILED)|BUILD FAILED" ) | mask > "$RUNS/acceptance.log" || true
ACC_RESULT=$(grep -E "TEST (SUCCEEDED|FAILED)|BUILD FAILED" "$RUNS/acceptance.log" | tail -1 || echo "未実施")
ACC_FAILED=$(grep -c "Acceptance.*failed" "$RUNS/acceptance.log" || true)
python3 -I - "$RUNS/run.md" "$ACC_RESULT" "${ACC_FAILED:-0}" "$(date '+%Y-%m-%d %H:%M')" <<'PY'
import sys,re
p,acc,failed,when=sys.argv[1:]
s=open(p).read()
s=re.sub(r"- 受け入れテスト: .*", f"- 受け入れテスト: {acc}（Acceptance テストの失敗 {failed} 件、詳細 acceptance.log。{when} に ab-accept.sh で再適用）", s)
open(p,"w").write(s)
PY
echo "$ID: $ACC_RESULT (acceptance failures: ${ACC_FAILED:-0})"
