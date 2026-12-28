#!/usr/bin/env bash
# LIVE view. Run this in a SECOND terminal while `terraform apply` runs in
# the first one. It prints how many jobs are running right now, once a second.
# Press Ctrl+C to stop.

echo "Watching running Terraform jobs (Ctrl+C to stop)..."
while true; do
  n=$(pgrep -f "TFPAR_JOB" | wc -l | tr -d ' ')
  bar=$(printf '%*s' "$n" '' | tr ' ' '#')
  printf "%s  running: %2d  %s\n" "$(date +%H:%M:%S)" "$n" "$bar"
  sleep 1
done
