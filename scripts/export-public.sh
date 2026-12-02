#!/usr/bin/env bash
# Write the public-repository tree (service-announcement-microcms) for a commit.
# usage: bash scripts/export-public.sh <empty-out-dir> [commit (default main)]
# Excluded by human decision (2026-11-18, #39): AI working notes, raw trial logs, the article draft
# (the article itself is on Qiita; the draft carries working notes), the day-1 research notes (docs/phase-1)
# and the development-process files (.github: Issue/PR templates and the require-issue check, #80).
set -euo pipefail
OUT=${1:?usage: export-public.sh <empty-out-dir> [commit]}
REV=${2:-main}
EXCLUDES=(':(exclude)CLAUDE.md' ':(exclude,glob)**/AGENTS.md' ':(exclude)AGENTS.md' ':(exclude,glob)**/session.jsonl' ':(exclude)docs/article' ':(exclude)docs/phase-1' ':(exclude).github')

mkdir -p "$OUT"
[ -z "$(ls -A "$OUT")" ] || { echo "$OUT is not empty" >&2; exit 1; }
git archive "$REV" -- . "${EXCLUDES[@]}" | tar -x -C "$OUT"

# Nothing excluded may remain, and the secrets file is never tracked.
if [ -e "$OUT/docs/article" ] || [ -e "$OUT/docs/phase-1" ] || [ -e "$OUT/.github" ] || find "$OUT" \( -name CLAUDE.md -o -name AGENTS.md -o -name session.jsonl -o -name Secrets.xcconfig -o -name secrets.properties \) | grep -q .; then
  echo "excluded file found in $OUT" >&2; exit 1
fi
echo "$(find "$OUT" -type f | wc -l | tr -d ' ') files from $(git rev-parse --short "$REV") -> $OUT"
