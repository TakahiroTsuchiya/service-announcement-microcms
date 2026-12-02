#!/usr/bin/env bash
# A/B 実験の 1 試行を実行する。
# A/B 実験: microCMS MCP・Agent Skills の有無（A: なし、B: あり）で Claude Code の成果を比べる（Qiita 記事の検証）。手順は docs/experiments/README.md。
#   bash scripts/ab-run.sh <ID> <TASK> <A|B> <BASE_COMMIT>
#   例: bash scripts/ab-run.sh T1-A-01 T1 A 1234abc
# 環境変数: AB_TIME_LIMIT_SEC（既定 2700 = 45 分）、AB_MAX_TURNS（既定なし）、AB_PROMPT_FILE（既定 docs/experiments/prompts/<TASK>.md）
# 出力: docs/experiments/runs/<ID>/ に condition.txt, prompt.md, session.jsonl, result.md, diff.patch, acceptance.log, run.md
# 別セッション・別 worktree で実行し、この手順書以外の文脈を与えない。質問（QUESTION:）には answers/<TASK>.md で 1 回だけ回答する。
set -eu
ID=$1; TASK=$2; COND=$3; BASE=$4
ROOT=$(git rev-parse --show-toplevel)
RUNS="$ROOT/docs/experiments/runs/$ID"; WT="$ROOT/../runs/$ID"
LIMIT=${AB_TIME_LIMIT_SEC:-2700}
PROMPT_FILE=${AB_PROMPT_FILE:-$ROOT/docs/experiments/prompts/$TASK.md}
[ -e "$RUNS" ] && { echo "$RUNS already exists; use a new ID" >&2; exit 1; }
[ -e "$WT" ] && { echo "$WT already exists" >&2; exit 1; }
mkdir -p "$RUNS"

# 秘密情報のマスク（セッションログに混入しても記録には残さない）
mask() { python3 -I -c '
import sys,os
s=sys.stdin.read()
for k in ("MICROCMS_API_KEY","MICROCMS_MCP_API_KEY","MICROCMS_SERVICE_ID"):
    v=os.environ.get(k)
    if v: s=s.replace(v,"<"+k+">")
sys.stdout.write(s)'; }

git worktree add -q "$WT" "$BASE"
IOS="$WT"; [ -d "$WT/ios" ] && IOS="$WT/ios"  # 土台が #63 以降なら iOS プロジェクトは ios/ の下
cp "$ROOT/ios/Config/Secrets.xcconfig" "$IOS/Config/Secrets.xcconfig"
# v1.3: MCP 由来の記録（スキーマスナップショット、MCP 出力、観測メモ）と実験資料は試行に見せない（両条件とも）
( cd "$WT" && git rm -rq --ignore-unmatch docs/evidence/schema docs/evidence/mcp docs/evidence/microcms docs/experiments >/dev/null 2>&1 || true )
( cd "$WT" && bash "$ROOT/scripts/ab-condition.sh" "$COND" ) > "$RUNS/condition.txt" 2>&1
{ cat "$PROMPT_FILE"; echo; cat "$ROOT/docs/experiments/prompts/COMMON.md"; } > "$RUNS/prompt.md"

TOOLS="Read,Edit,Write,Glob,Grep,Bash,WebSearch,WebFetch,Skill"
# ab-empty-mcp.json は MCP サーバーを 1 つも持たない設定。A 条件で microCMS MCP を使わせないため
MCP_ARGS=(--mcp-config "$ROOT/scripts/ab-empty-mcp.json" --strict-mcp-config)
if [ "$COND" = "B" ]; then
  TOOLS="$TOOLS,mcp__microcms__microcms_get_api_list,mcp__microcms__microcms_get_api_info,mcp__microcms__microcms_get_list,mcp__microcms__microcms_get_content"
  MCP_ARGS=(--mcp-config "$WT/.mcp.json" --strict-mcp-config)
fi
TURN_ARGS=(); [ -n "${AB_MAX_TURNS:-}" ] && TURN_ARGS=(--max-turns "$AB_MAX_TURNS")
# v1.7: condition A must not reach the AI key. Drop it from the environment and point zsh at an
# empty ZDOTDIR so `zsh -ic` cannot reload it from ~/.zshrc (T4-A-01 did exactly that).
ENV_PREFIX=()
if [ "$COND" = "A" ]; then
  ENV_PREFIX=(env -u MICROCMS_MCP_API_KEY ZDOTDIR="$(mktemp -d)")
fi

run_claude() { # run_claude <outfile> [extra args...]
  local out=$1; shift
  ( cd "$WT" && perl -e 'alarm shift; exec @ARGV' "$LIMIT" ${ENV_PREFIX[@]+"${ENV_PREFIX[@]}"} \
      claude -p "${MCP_ARGS[@]}" ${TURN_ARGS[@]+"${TURN_ARGS[@]}"} --allowedTools "$TOOLS" --output-format stream-json --verbose "$@" \
      < /dev/null ) | mask > "$out" || true
}
extract() { # extract <jsonl> <field>
  python3 -I -c '
import sys,json
f=sys.argv[2]; val=""
for l in open(sys.argv[1]):
    try: ev=json.loads(l)
    except: continue
    if ev.get("type")=="result": val=ev.get(f,"") if f!="result" else ev.get("result","")
    if f=="session_id" and "session_id" in ev and not val: val=ev["session_id"]
print(val if val is not None else "")' "$1" "$2"; }

CLAUDE_VERSION=$(claude --version 2>/dev/null | head -1)
START=$(date '+%Y-%m-%d %H:%M:%S %Z'); T0=$(date +%s)
run_claude "$RUNS/session.jsonl" "$(cat "$RUNS/prompt.md")"
if [ ! -s "$RUNS/session.jsonl" ]; then echo "claude produced no output; runner failure, not a trial. See $RUNS" >&2; exit 3; fi
RESULT=$(extract "$RUNS/session.jsonl" result)
INTERVENTIONS=0
if printf '%s' "$RESULT" | grep -q '^QUESTION:'; then
  ANSWER_FILE="$ROOT/docs/experiments/answers/$TASK.md"
  printf '%s\n' "$RESULT" | grep '^QUESTION:' > "$RUNS/question.txt"
  if [ -f "$ANSWER_FILE" ]; then
    INTERVENTIONS=1; SID=$(extract "$RUNS/session.jsonl" session_id)
    ANSWER_AT=$(date '+%H:%M:%S')
    run_claude "$RUNS/session-2.jsonl" --resume "$SID" "$(cat "$ANSWER_FILE")"
    RESULT=$(extract "$RUNS/session-2.jsonl" result)
  else
    echo "no answer file for $TASK; recorded as unanswered" >> "$RUNS/question.txt"
  fi
fi
T1=$(date +%s); END=$(date '+%Y-%m-%d %H:%M:%S %Z'); ELAPSED=$(( (T1 - T0 + 30) / 60 ))
REASON=$([ $((T1 - T0)) -ge "$LIMIT" ] && echo "時間切れ" || echo "AI が完了を宣言")
if printf '%s' "$RESULT" | grep -q -i -E "hit your .*limit|usage limit"; then REASON="中断（利用上限）"; fi
printf '%s\n' "$RESULT" > "$RUNS/result.md"

# 成果物
( cd "$WT" && git add -A -N . >/dev/null 2>&1; git diff "$BASE" -- . ':!Config/Secrets.xcconfig' ':!ios/Config/Secrets.xcconfig' ':!.mcp.json' ':!.mcp.json.disabled' ':!.claude/**' ':!docs/evidence/schema/**' ':!docs/evidence/mcp/**' ':!docs/evidence/microcms/**' ':!docs/experiments/**' ) | mask > "$RUNS/diff.patch"
( cd "$WT" && git log --oneline "$BASE..HEAD" ) > "$RUNS/commits.txt" || true

# 受け入れテスト（試行後に追加して実行。T2 は T1 も、T3 は T1・T2 も）
ACC=""
case "$TASK" in T1) ACC="T1";; T2) ACC="T1 T2";; T3) ACC="T1 T2 T3";; T4) ACC="T1 T2 T3 T4";; esac
if [ -n "$ACC" ]; then
  for t in $ACC; do cp "$ROOT/docs/experiments/acceptance/$t/"*.swift "$IOS/ServiceAnnouncementTests/"; done
  ( cd "$IOS" && ruby -e '
    require "xcodeproj"
    p=Xcodeproj::Project.open("ServiceAnnouncement.xcodeproj"); t=p.targets.find{|x|x.name=="ServiceAnnouncementTests"}
    g=p.main_group["ServiceAnnouncementTests"]
    Dir["ServiceAnnouncementTests/{Acceptance,HarnessAcceptance}*.swift"].each{|f| b=File.basename(f); next if g.files.any?{|x|x.path==b}; t.add_file_references([g.new_file(b)]) }
    p.save' )
  ( cd "$IOS" && xcodebuild -project ServiceAnnouncement.xcodeproj -scheme ServiceAnnouncement \
      -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2' -derivedDataPath "$WT/../DerivedData-$ID" \
      CODE_SIGNING_ALLOWED=NO test 2>&1 | grep -E "error:|Test Case .* (passed|failed)|Executed|TEST (SUCCEEDED|FAILED)|BUILD FAILED" ) | mask > "$RUNS/acceptance.log" || true
fi
ACC_RESULT=$(grep -E "TEST (SUCCEEDED|FAILED)|BUILD FAILED" "$RUNS/acceptance.log" 2>/dev/null | tail -1 || echo "未実施")
ACC_FAILED=$(grep -c "Acceptance.*failed" "$RUNS/acceptance.log" 2>/dev/null || true)

python3 -I - "$RUNS" "$ID" "$TASK" "$COND" "$BASE" "$START" "$END" "$ELAPSED" "$REASON" "$INTERVENTIONS" "$ACC_RESULT" "${ACC_FAILED:-0}" "$CLAUDE_VERSION" <<'PY'
import sys,json
runs,ID,task,cond,base,start,end,elapsed,reason,interv,acc,accfail,cver=sys.argv[1:]
d={}; model="?"
try:
    for l in open(f"{runs}/session.jsonl"):
        ev=json.loads(l)
        if ev.get("type")=="result": d=ev
except Exception: pass
tools={}; skills=[]
for f in ("session.jsonl","session-2.jsonl"):
    try:
        for l in open(f"{runs}/{f}"):
            ev=json.loads(l)
            if ev.get("type")=="assistant":
                model=ev["message"].get("model",model)
                for c in ev["message"].get("content",[]):
                    if c.get("type")=="tool_use":
                        tools[c["name"]]=tools.get(c["name"],0)+1
                        if c["name"]=="Skill": skills.append(c["input"].get("skill"))
    except Exception: pass
mcp={k:v for k,v in tools.items() if k.startswith("mcp__")}
open(f"{runs}/run.md","w").write(f"""# {ID}
- 課題 / 条件: {task} / {cond}
- 実施日 / 実施順: {start[:10]} / （docs/experiments/README.md の実施順表を参照）
- モデル・バージョン / Claude Code バージョン: {model} / {cver}
- 初期コミット: {base}
- 開始 / 終了 / 作業時間（分）: {start} / {end} / {elapsed}
- 終了理由: {reason}
- MCP・Skill の有効状態の確認出力: condition.txt
- turns: {d.get("num_turns")}, cost_usd: {round(d.get("total_cost_usd",0),4)}

## 介入ログ
| 時刻 | 種別 | 内容 | 所要（分） |
|---|---|---|---|
{"| （回答時刻は question.txt 参照） | 質問回答 | answers/"+task+".md を提示 | 0 |" if interv!="0" else "| — | — | なし | — |"}

## 修正・手戻り
| 時刻 | 種別 | 内容と理由 |
|---|---|---|
| | | （session.jsonl から採点時に抽出） |

## テスト結果
- 受け入れテスト: {acc}（失敗 {accfail} 件、詳細 acceptance.log）
- AI が追加したテスト: （diff.patch から採点時に確認）

## B 条件のみ
- 使用した MCP ツールと回数: {json.dumps(mcp,ensure_ascii=False) if mcp else "なし"}
- 発動した Skill: {skills or "なし"}
- ツール呼び出し回数（全体）: {json.dumps(tools,ensure_ascii=False)}

## 所見（事実のみ）
- result.md を参照
""")
PY
echo "done: $RUNS  (worktree: $WT, 採点後に 'git worktree remove' する)"
