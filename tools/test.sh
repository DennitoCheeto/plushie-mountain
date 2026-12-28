#!/usr/bin/env bash
# Runs the GUT tests headless.
# Usage: tools/test.sh [--shard=unit|scenarios|scenarios:1/4] [extra GUT options, e.g. -gselect=test_00_boot]
set -euo pipefail
GODOT="${GODOT:-$HOME/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe}"
# Seconds Godot may take to quit after writing the test report.
EXIT_GRACE="${EXIT_GRACE:-30}"
REPORT="test-results/junit.xml"
cd "$(dirname "$0")/.."

# Prints the scenario files of part $1 of $2, comma separated. The slowest file goes first, each one
# to the part with the least time so far, so the parts take about equally long.
shard_files() {
  local f name
  for f in tests/scenarios/test_*.gd; do
    name="${f##*/}"
    echo "$(awk -v n="$name" '$1 == n { s = $2 } END { print s ? s : 10 }' tests/scenario_times.txt) $f"
  done | LC_ALL=C sort -k1,1nr -k2,2 | awk -v part="$1" -v parts="$2" '
    { best = 1; for (i = 2; i <= parts; i++) if (load[i] + 0 < load[best] + 0) best = i
      load[best] += $1; if (best == part) list = list (list ? "," : "") "res://" $2 }
    END { print list }'
}

dirs=()
case "${1:-}" in
  --shard=unit) dirs=(-gdir=res://tests/unit); shift ;;
  --shard=scenarios) dirs=(-gdir=res://tests/scenarios); shift ;;
  --shard=scenarios:*/*)
    part="${1#--shard=scenarios:}"
    dirs=("-gtest=$(shard_files "${part%/*}" "${part#*/}")"); shift ;;
  --shard=*) echo "Unknown shard: ${1#--shard=} (unit, scenarios, scenarios:1/4)"; exit 2 ;;
esac

mkdir -p test-results
rm -f "$REPORT"
config="res://.gutconfig.json"
if [ "${#dirs[@]}" -gt 0 ]; then
  # Same settings as .gutconfig.json, but only the shard's folder.
  sed 's/"dirs": \[[^]]*\]/"dirs": []/' .gutconfig.json > test-results/shard.gutconfig.json
  config="res://test-results/shard.gutconfig.json"
fi

# Import first so class_name caches and imported resources exist (fresh checkout / CI).
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd -gconfig="$config" ${dirs[@]+"${dirs[@]}"} "$@" &
pid=$!

# On Linux CI Godot sometimes hangs at exit after all tests ran. Once the report is written,
# give it EXIT_GRACE seconds to quit, then stop it and judge the run by the report.
report_seen=""
stopped=""
while kill -0 "$pid" 2>/dev/null; do
  if [ -z "$report_seen" ] && [ -s "$REPORT" ]; then
    report_seen=$SECONDS
  fi
  if [ -n "$report_seen" ] && (( SECONDS - report_seen > EXIT_GRACE )); then
    echo "Godot did not quit ${EXIT_GRACE}s after writing the test report: stopping it."
    kill -9 "$pid" 2>/dev/null || true
    stopped="yes"
    break
  fi
  sleep 1
done
set +e
wait "$pid"
code=$?
set -e
summary=$(grep -m 1 "<testsuites" "$REPORT" 2>/dev/null || true)
# A run without any test is a failure too.
if [[ -z "$summary" ]] || [[ "$summary" == *'tests="0"'* ]]; then
  echo "No tests ran."
  exit 1
fi
if [ -z "$stopped" ]; then
  exit "$code"
fi
if [[ "$summary" == *'failures="0"'* ]]; then
  echo "The report shows no failures: tests passed."
  exit 0
fi
echo "The report shows failures: $summary"
exit 1
