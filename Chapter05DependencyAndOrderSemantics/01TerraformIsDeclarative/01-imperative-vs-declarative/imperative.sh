#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# IMPERATIVE approach: a script of STEPS ("do this, then this").
#
# Run it twice and see what goes wrong:
#   ./imperative.sh 3      # creates 3 files
#   ./imperative.sh 3      # appends AGAIN - files now have duplicate lines
#   ./imperative.sh 2      # server-3.txt is still there! Nobody deletes it.
#
# The script has no memory of what it did before and no idea what
# "should" exist. To make it correct you would have to write:
#   - "does it already exist?" checks
#   - "is the content right?" checks
#   - delete logic for things that should no longer exist
# ...which is exactly what Terraform does for you (see ../02-workflow).
# -----------------------------------------------------------------------------
set -euo pipefail

COUNT="${1:-3}"
DIR="$(cd "$(dirname "$0")" && pwd)/output"

mkdir -p "$DIR"

for i in $(seq 1 "$COUNT"); do
  echo "server = $i of $COUNT" >> "$DIR/server-$i.txt"   # >> appends every run
  echo "Created/appended $DIR/server-$i.txt"
done

echo
echo "Files now in output/:"
ls -1 "$DIR"
echo
echo "Contents of server-1.txt:"
cat "$DIR/server-1.txt"
