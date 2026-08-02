#!/usr/bin/env bash
# Smoke tests for prompt-backup. Run with: tests/run-tests.sh
set -eu

REPO_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TOOL="$REPO_ROOT/bin/prompt-backup"

# shellcheck source=../lib/retention.sh
. "$REPO_ROOT/lib/retention.sh"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

pass=0
fail=0

check() {
  _label=$1
  shift
  if "$@"; then
    pass=$((pass + 1))
    printf 'ok   %s\n' "$_label"
  else
    fail=$((fail + 1))
    printf 'fail %s\n' "$_label" >&2
  fi
}

mkdir -p "$TMP/prompts/system" "$TMP/backups"
printf 'agent prompt\n' > "$TMP/prompts/system/agent.txt"
printf '{"dest": "%s/backups", "keep": 2}\n' "$TMP" > "$TMP/conf.json"

check "config reads dest" [ "$(config_lookup "$TMP/conf.json" dest none)" = "$TMP/backups" ]
check "config falls back" [ "$(config_lookup "$TMP/nope.json" keep 7)" = "7" ]

"$TOOL" --config "$TMP/conf.json" "$TMP/prompts" >/dev/null

snap=$(find "$TMP/backups/prompts" -mindepth 1 -maxdepth 1 -type d | head -n 1)
check "snapshot has meta file" [ -f "$snap/.backup-meta" ]
check "snapshot copied the tree" [ -f "$snap/system/agent.txt" ]

mkdir -p "$TMP/backups/prompts/20200101T000000Z"
mkdir -p "$TMP/backups/prompts/20210101T000000Z"
mkdir -p "$TMP/backups/prompts/20220101T000000Z"
prune_snapshots "$TMP/backups/prompts" 2 0
remaining=$(find "$TMP/backups/prompts" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')
check "retention keeps two" [ "$remaining" -eq 2 ]

plan=$("$TOOL" --dry-run --config "$TMP/conf.json" "$TMP/prompts")
case "$plan" in
  "would create "*) check "dry run prints a plan" true ;;
  *) check "dry run prints a plan" false ;;
esac

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
