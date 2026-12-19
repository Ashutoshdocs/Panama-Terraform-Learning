#!/usr/bin/env bash
# Lists every file in a Terraform folder (including hidden ones) so students
# can see exactly what `init`, `plan` and `apply` add.
# Usage: scripts/show-files.sh [folder]     (default: 02-workflow)

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="${1:-$ROOT/02-workflow}"

cd "$DIR" || exit 1
echo "Files in $(basename "$DIR")/ :"
find . -type f -not -name '.gitignore' | sort | while read -r f; do
  size=$(wc -c < "$f" | tr -d ' ')
  if   [ "$size" -gt 1048576 ]; then human="$((size / 1048576)) MB"
  elif [ "$size" -gt 1024 ];    then human="$((size / 1024)) KB"
  else                               human="${size} B"
  fi
  printf "  %-95s %8s\n" "${f#./}" "$human"
done
