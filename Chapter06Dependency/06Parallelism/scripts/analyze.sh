#!/usr/bin/env bash
# Reads run.log and prints:
#   - PEAK number of jobs that were running at the same moment
#   - how long all jobs took from first START to last END
# Usage: scripts/analyze.sh [path/to/run.log]

LOG="${1:-$(cd "$(dirname "$0")/.." && pwd)/run.log}"
[ -s "$LOG" ] || { echo "No $LOG found - run an apply first."; exit 1; }

# Turn each line into "<time> <+1|-1>". Sort by time; at equal times count
# END (-1) before START (+1) so a job that ends and another that starts in the
# same second are not counted as overlapping.
peak=$(awk '{ print $2, ($1 == "START" ? 1 : 0) }' "$LOG" \
  | sort -n -k1,1 -k2,2 \
  | awk '{ if ($2 == 1) { c++; if (c > m) m = c } else c-- } END { print m }')

first=$(awk '$1=="START"{print $2}' "$LOG" | sort -n | head -1)
last=$(awk '$1=="END"{print $2}' "$LOG" | sort -n | tail -1)
jobs=$(grep -c '^END' "$LOG")

echo "  jobs finished       : $jobs"
echo "  PEAK running at once: $peak"
echo "  time for all jobs   : $((last - first)) s"
