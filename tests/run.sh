#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
task=${1:?supply task number or all}
shift
profile=full
out=
while (($#)); do
  case "$1" in
    --profile) profile=$2; shift 2 ;;
    --out) out=$2; shift 2 ;;
    *) echo "Unknown option $1" >&2; exit 2 ;;
  esac
done
[[ "$profile" == full || "$profile" == fallback ]]
[[ -n "$out" ]]
out=$(realpath -m "$out")
if [[ "$task" == verify ]]; then exec python3 tests/verify.py "$out"; fi
if [[ ( "$task" == all || "$task" == terminal || ( "$profile" == full && "$task" == T11 ) ) && -z "${NVIMCODE_TEST_DISPLAY:-}" ]]; then
  exec xvfb-run -a env NVIMCODE_TEST_DISPLAY=1 bash tests/run.sh "$task" --profile "$profile" --out "$out"
fi
if [[ "$task" == all ]]; then
  for number in $(seq -w 1 11); do bash tests/run.sh "T$number" --profile "$profile" --out "$out"; done
  python3 tests/history_probe.py
  bash tests/run.sh terminal --profile "$profile" --out "$out"
  exit
fi
if [[ "$task" != terminal && "$task" != manual ]] && [[ ! "$task" =~ ^T[0-9]{2}$ || ! -f "tests/cases/$task.lua" ]]; then
  echo "Unknown task: $task. Available cases:" >&2
  ls tests/cases >&2
  exit 2
fi
trial=$(mktemp -d)
trap 'rm -rf -- "$trial"' EXIT
export NVIMCODE_HISTORY_DIR="$trial/history"
export XDG_DATA_HOME="$trial/data" XDG_CONFIG_HOME="$trial/config" XDG_STATE_HOME="$trial/state" XDG_CACHE_HOME="$trial/cache"
export NVIMCODE_TASK="$task" NVIMCODE_PROFILE="$profile" NVIMCODE_FIXTURE="$trial/fixtures"
export NVIMCODE_EVIDENCE="$out/$profile/$task"
if [[ "$task" == terminal || "$task" == manual ]]; then export NVIMCODE_EVIDENCE="$out/$profile/T12"; fi
mkdir -p "$NVIMCODE_EVIDENCE"
python3 tests/fixtures.py "$NVIMCODE_FIXTURE"
if [[ "$task" == terminal ]]; then
  mkdir -p "$out/$profile/T10" "$out/$profile/T11"
  python3 tests/tui_probe.py
  exit
fi
if [[ "$task" == manual ]]; then
  python3 tests/manual.py
  exit
fi
rm -f -- "$NVIMCODE_EVIDENCE/execution.json"
"${NVIMCODE_NVIM:-nvim}" --headless -n -i NONE -u tests/minimal_init.lua -c 'luafile tests/runner.lua' 2>&1 | tee "$NVIMCODE_EVIDENCE/run.log"
python3 - "$NVIMCODE_EVIDENCE" <<'PYTHON'
import hashlib, json, sys
from pathlib import Path
root=Path(sys.argv[1])
files=[p for p in root.iterdir() if p.is_file() and p.name not in {"double-click.json","clicks.json","drag.json","execution.json"}]
(root/"execution.json").write_text(json.dumps({"exit_code":0,"sha256":{p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(files)}},indent=2))
PYTHON
