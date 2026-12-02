#!/usr/bin/env bash
# Phase 1: 開発環境とビルド現状を記録する（読み取り専用。リポジトリ内のソースは変更しない）。
# 使い方: リポジトリのルートで `bash scripts/collect-env.sh`
# 出力:   docs/evidence/environment-YYYYMMDD.md
# 注意:   API キー等の秘密情報は出力しない。ビルド生成物は一時ディレクトリに置く。
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/docs/evidence/environment-$(date +%Y%m%d).md"
DERIVED="$(mktemp -d)"
PROJECT="ios/ServiceAnnouncement.xcodeproj"   # ROOT からの相対パス。出力に利用者環境のパスを残さない
SCHEME="ServiceAnnouncement"

cd "$ROOT" || exit 1
if [ ! -d "${PROJECT}" ]; then
  echo "ios/ServiceAnnouncement.xcodeproj が見つかりません。リポジトリのクローン内で実行してください。" >&2
  exit 1
fi

# 利用者環境に依存するパスを出力から取り除く（リポジトリ → . / ホーム → ~ / 一時ディレクトリ → <tmpdir>）
DEVDIR="$(xcode-select -p 2>/dev/null)"
sanitize() { sed -e "s#${DERIVED}#<tmpdir>#g" -e "s#${DEVDIR:-/nonexistent}#<DEVELOPER_DIR>#g" -e "s#${ROOT}#.#g" -e "s#${HOME}#~#g" \
  -E -e "s#[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}#XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX#g"; }  # device IDs

run() { # run <見出し> <コマンド...>
  local title="$1"; shift
  {
    echo "### $title"
    echo
    echo '```'
    echo "\$ $*" | sanitize
    "$@" 2>&1 | head -n 80 | sanitize
    echo "(exit: ${PIPESTATUS[0]})"
    echo '```'
    echo
  } >> "$OUT"
}

mkdir -p "$(dirname "$OUT")"
{
  echo "# 開発環境記録"
  echo
  echo "- 採取日時: $(date '+%Y-%m-%d %H:%M:%S %Z')"
  echo "- リポジトリ HEAD: $(git -C "$ROOT" rev-parse HEAD 2>/dev/null)"
  echo "- ブランチ: $(git -C "$ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null)"
  echo
} > "$OUT"

run "macOS" sw_vers
run "ハードウェア" uname -m
run "Xcode（選択中）" xcodebuild -version
run "Swift" swift --version
run "Simulator ランタイム" xcrun simctl list runtimes
run "Simulator デバイス（利用可能）" xcrun simctl list devices available
run "プロジェクトのスキーム・ターゲット" xcodebuild -list -project "$PROJECT"
run "Deployment Target / Swift バージョン設定" \
  sh -c "grep -E 'IPHONEOS_DEPLOYMENT_TARGET|MACOSX_DEPLOYMENT_TARGET|SWIFT_VERSION' '$PROJECT/project.pbxproj' | sort | uniq -c"

# ビルド: 未設定状態では Defines.swift の @available(unavailable) により失敗するのが想定どおり。
# デバイス名は Simulator の世代で変わるため、名前を指定しない generic destination を使う。
run "ビルド（iOS Simulator, generic destination）— 末尾のみ" \
  sh -c "xcodebuild -project '$PROJECT' -scheme '$SCHEME' -destination 'generic/platform=iOS Simulator' -derivedDataPath '$DERIVED' CODE_SIGNING_ALLOWED=NO build 2>&1 | grep -E 'error:|warning:|BUILD (SUCCEEDED|FAILED)' | sort | uniq -c | sort -rn"

{
  echo "### テスト"
  echo
  echo "テストターゲットが存在しないため未実行（project.pbxproj の PBXNativeTarget はアプリ 1 つのみ）。"
} >> "$OUT"

rm -rf "$DERIVED"
echo "書き出しました: $OUT"
