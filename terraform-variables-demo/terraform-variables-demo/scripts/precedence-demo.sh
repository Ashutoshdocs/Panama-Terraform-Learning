#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# Part 2: when several sources set the SAME variable, which one wins?
# Adds one source at a time and prints var.color after each.
#   ./scripts/precedence-demo.sh          # pauses between steps
#   AUTO=1 ./scripts/precedence-demo.sh   # no pauses
# -----------------------------------------------------------------------------
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT/02-precedence" || exit 1

BOLD=$'\e[1m'; CYAN=$'\e[36m'; YEL=$'\e[33m'; GRN=$'\e[32m'; RST=$'\e[0m'
RESULTS=()

# check "<step title>" "<what changed>" [terraform console args...]
check() {
  local title="$1" note="$2"; shift 2
  echo; echo "${BOLD}${CYAN}=== $title ===${RST}"
  echo "${YEL}  $note${RST}"
  [ "${AUTO:-0}" = "1" ] || read -r -p "  [Enter to run] " _
  local env_shown=""; [ -n "${TF_VAR_color:-}" ] && env_shown="TF_VAR_color=\"$TF_VAR_color\" "
  echo "${BOLD}\$ echo 'var.color' | ${env_shown}terraform console $*${RST}"
  local v; v=$(echo 'var.color' | terraform console "$@" 2>&1 | tr -d '"')
  echo "${GRN}  WINNER: $v${RST}"
  RESULTS+=("$(printf '%-44s -> %s' "$title" "$v")")
}

command -v terraform >/dev/null || { echo "terraform not found on PATH"; exit 1; }
rm -f terraform.tfvars terraform.tfvars.json ./*.auto.tfvars
unset TF_VAR_color
terraform init -input=false >/dev/null

check "Step 1: default only" \
  "No other source exists yet."

export TF_VAR_color="2 - TF_VAR_color environment variable"
check "Step 2: + TF_VAR_color" \
  "Environment variable beats the default."

cp sources/terraform.tfvars .
check "Step 3: + terraform.tfvars" \
  "terraform.tfvars beats the environment variable!"

cp sources/terraform.tfvars.json .
check "Step 4: + terraform.tfvars.json" \
  "The .json file is loaded after terraform.tfvars."

cp sources/a.auto.tfvars .
check "Step 5: + a.auto.tfvars" \
  "*.auto.tfvars beats both terraform.tfvars files."

cp sources/z.auto.tfvars .
check "Step 6: + z.auto.tfvars" \
  "Several auto files load alphabetically: z is last, so z wins."

check "Step 7: + -var-file" \
  "Command-line files beat all automatic sources." \
  -var-file=sources/custom.tfvars

check "Step 8: -var-file THEN -var" \
  "On the command line, the LAST one typed wins." \
  -var-file=sources/custom.tfvars -var 'color=8 - -var on the command line'

check "Step 9: -var THEN -var-file (order swapped)" \
  "Same two flags, reversed: now -var-file is last, so it wins." \
  -var 'color=8 - -var on the command line' -var-file=sources/custom.tfvars

# tidy up
rm -f terraform.tfvars terraform.tfvars.json ./*.auto.tfvars
unset TF_VAR_color

echo; echo "${BOLD}${CYAN}========================= SUMMARY =========================${RST}"
printf '%s\n' "${RESULTS[@]}"
echo
echo "${BOLD}Lowest -> highest:${RST} default < TF_VAR_ < terraform.tfvars < terraform.tfvars.json"
echo "                   < *.auto.tfvars (alphabetical) < -var / -var-file (last one typed wins)"
