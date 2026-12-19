#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# Runs the same apply 4 ways and measures peak concurrency + total time:
#   A) default                         -> expect peak 10, ~8 s
#   B) -parallelism=5    (decrease)    -> expect peak 5,  ~16 s
#   C) -parallelism=20   (increase)    -> expect peak 20, ~4 s
#   D) TF_CLI_ARGS_apply env variable  -> expect peak 20, ~4 s
#
#   ./scripts/run-demo.sh          # pauses between runs
#   AUTO=1 ./scripts/run-demo.sh   # no pauses
# Tip: run ./scripts/monitor.sh in a second terminal to watch it live.
# -----------------------------------------------------------------------------
set -euo pipefail
cd "$(dirname "$0")/.." || exit 1

BOLD=$'\e[1m'; CYAN=$'\e[36m'; YEL=$'\e[33m'; RST=$'\e[0m'
SUMMARY=()

pause() { [ "${AUTO:-0}" = "1" ] || read -r -p "  [Enter to run] " _; }

# run_case "<label>" "<expected>" [extra args...]   (env vars may be set by caller)
run_case() {
  local label="$1" expected="$2"; shift 2
  echo
  echo "${BOLD}${CYAN}================================================================${RST}"
  echo "${BOLD}${CYAN} $label${RST}"
  echo "${BOLD}${CYAN}================================================================${RST}"
  echo "${YEL}  Expected: $expected${RST}"
  pause

  # start from nothing so all 20 jobs are created again
  terraform destroy -auto-approve -input=false >/dev/null
  rm -f run.log

  echo "${BOLD}\$ ${TF_CLI_ARGS_apply:+TF_CLI_ARGS_apply=\"$TF_CLI_ARGS_apply\" }terraform apply -auto-approve $*${RST}"
  local t0 t1
  t0=$(date +%s)
  terraform apply -auto-approve -input=false "$@" | grep -E 'Creation complete|Apply complete' || true
  t1=$(date +%s)

  echo
  echo "${BOLD}Result:${RST}"
  ./scripts/analyze.sh
  echo "  wall-clock apply     : $((t1 - t0)) s"
  local peak
  peak=$(./scripts/analyze.sh | awk -F: '/PEAK/{gsub(/ /,"",$2); print $2}')
  SUMMARY+=("$(printf '%-38s peak %3s   %3s s' "$label" "$peak" "$((t1 - t0))")")
}

command -v terraform >/dev/null || { echo "terraform not found on PATH"; exit 1; }
./scripts/cleanup.sh >/dev/null

echo "${BOLD}\$ terraform init${RST}"
terraform init -input=false >/dev/null && echo "  initialized"

run_case "A) DEFAULT (no flag)"            "peak 10, about 8 s (2 rounds of 10)"
run_case "B) -parallelism=5  (decrease)"   "peak 5, about 16 s (4 rounds of 5)"   -parallelism=5
run_case "C) -parallelism=20 (increase)"   "peak 20, about 4 s (1 round of 20)"   -parallelism=20

export TF_CLI_ARGS_apply="-parallelism=20"
run_case "D) TF_CLI_ARGS_apply=-parallelism=20" "same as C, without typing the flag"
unset TF_CLI_ARGS_apply

terraform destroy -auto-approve -input=false >/dev/null

echo
echo "${BOLD}${CYAN}========================== SUMMARY ==========================${RST}"
printf '%s\n' "${SUMMARY[@]}"
echo
echo "20 jobs x 4 s each. Total time = rounds x 4 s, where rounds = 20 / parallelism."
echo "Wall-clock includes a second or two of Terraform start-up."
