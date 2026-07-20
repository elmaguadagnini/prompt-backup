# shellcheck shell=bash
# Retention helpers shared by bin/prompt-backup and the test harness.

snapshot_stamp() {
  date -u +%Y%m%dT%H%M%SZ
}

# config_lookup FILE KEY DEFAULT
# Reads a flat json object when python3 is around; otherwise echoes DEFAULT.
config_lookup() {
  _file=$1
  _key=$2
  _default=$3
  if ! command -v python3 >/dev/null 2>&1; then
    printf '%s\n' "$_default"
    return 0
  fi
  _value=$(python3 - "$_file" "$_key" <<'PY'
import json
import sys

path, key = sys.argv[1], sys.argv[2]
try:
    with open(path, "r", encoding="utf-8") as handle:
        data = json.load(handle)
except (OSError, ValueError):
    sys.exit(1)
value = data.get(key)
if value is None:
    sys.exit(1)
print(value)
PY
  ) || {
    printf '%s\n' "$_default"
    return 0
  }
  printf '%s\n' "$_value"
}

# prune_snapshots DIR KEEP DRY_RUN
# Snapshot names are UTC stamps, so reverse lexical order is newest first.
prune_snapshots() {
  _dir=$1
  _keep=$2
  _dry=${3:-0}
  [ -d "$_dir" ] || return 0
  _seen=0
  for _entry in $(ls -1 "$_dir" 2>/dev/null | sort -r); do
    _seen=$((_seen + 1))
    if [ "$_seen" -le "$_keep" ]; then
      continue
    fi
    if [ "$_dry" -eq 1 ]; then
      printf 'would remove %s/%s\n' "$_dir" "$_entry"
    else
      rm -rf -- "$_dir/$_entry"
    fi
  done
  return 0
}
