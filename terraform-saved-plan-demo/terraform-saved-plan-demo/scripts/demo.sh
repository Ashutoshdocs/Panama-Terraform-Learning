#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# Guided demo: saved plans with two different variables files.
#
#   ./scripts/demo.sh            # pauses before each step (press Enter)
#   AUTO=1 ./scripts/demo.sh     # runs straight through
#
# Some steps are EXPECTED to fail (marked "EXPECTED ERROR") - that is the lesson.
# -----------------------------------------------------------------------------
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

BOLD=$'\e[1m'; CYAN=$'\e[36m'; YEL=$'\e[33m'; RED=$'\e[31m'; RST=$'\e[0m'

step() {
  echo
  echo "${BOLD}${CYAN}================================================================${RST}"
  echo "${BOLD}${CYAN} STEP $1${RST}"
  echo "${BOLD}${CYAN}================================================================${RST}"
  shift
  for line in "$@"; do echo "${YEL}  $line${RST}"; done
  if [ "${AUTO:-0}" != "1" ]; then read -r -p "  [Enter to run] " _; fi
}

run() { echo "${BOLD}\$ $*${RST}"; "$@"; }

expect_fail() {
  echo "${BOLD}\$ $*${RST}"
  if "$@"; then
    echo "${RED}(This was expected to fail but succeeded - check your Terraform version.)${RST}"
  else
    echo "${RED}^^^ EXPECTED ERROR - this is the teaching point ^^^${RST}"
  fi
}

show_file() {
  if [ -f student.txt ]; then
    echo "${BOLD}student.txt now contains:${RST} $(cat student.txt)"
  else
    echo "${BOLD}student.txt does not exist.${RST}"
  fi
}

command -v terraform >/dev/null || { echo "terraform not found on PATH"; exit 1; }
./scripts/cleanup.sh >/dev/null
cp dev.tfvars /tmp/dev.tfvars.orig

# -----------------------------------------------------------------------------
step "1 - terraform init" "Downloads the hashicorp/local provider."
run terraform init -input=false

step "2 - Plain plan (no -var-file)" \
  "terraform.tfvars is loaded automatically -> message = \"Created by plan\"." \
  "This plan is only printed. It is NOT saved and nothing is created."
run terraform plan
show_file

# -----------------------------------------------------------------------------
step "3 - Save a plan with dev.tfvars" \
  "-var-file=dev.tfvars overrides terraform.tfvars." \
  "-out=dev.tfplan writes the plan to a file so we can apply it LATER."
run terraform plan -var-file=dev.tfvars -out=dev.tfplan

step "4 - Save a second plan with prod.tfvars" \
  "Same code, different variables file, different saved plan."
run terraform plan -var-file=prod.tfvars -out=prod.tfplan

step "5 - What do we have now?" \
  "Two plan files. Still no student.txt and no terraform.tfstate:" \
  "planning never changes anything."
run ls -l ./*.tfplan
ls terraform.tfstate 2>/dev/null || echo "(no terraform.tfstate yet)"
show_file

step "6 - Inspect saved plans (what a reviewer would do)" \
  "terraform show <planfile> prints the plan in readable form."
run terraform show dev.tfplan
run terraform show prod.tfplan

# -----------------------------------------------------------------------------
step "7 - 'Later...' someone edits dev.tfvars AFTER the plan was saved" \
  "Does the saved plan pick up the new value? (Answer: no.)"
echo 'message = "EDITED AFTER PLANNING"' > dev.tfvars
run cat dev.tfvars

step "8 - Try to pass a different -var-file to a saved plan" \
  "Variable values are frozen inside the plan file. Expect an error."
expect_fail terraform apply -var-file=prod.tfvars dev.tfplan

step "9 - Apply the saved DEV plan" \
  "No -var-file and no 'yes' prompt: a saved plan was already reviewed." \
  "student.txt gets the value from WHEN THE PLAN WAS MADE, not the edited file."
run terraform apply dev.tfplan
show_file
cp /tmp/dev.tfvars.orig dev.tfvars    # restore dev.tfvars
echo "(dev.tfvars restored)"

# -----------------------------------------------------------------------------
step "10 - Now apply the saved PROD plan" \
  "prod.tfplan was made when the state was EMPTY. The DEV apply changed" \
  "the state since then, so this plan no longer matches reality." \
  "Expect: Error: Saved plan is stale"
expect_fail terraform apply prod.tfplan
show_file

step "11 - Fix: create a fresh PROD plan against the current state" \
  "Now the plan shows a REPLACE (-/+) of student.txt: DEV -> PROD."
run terraform plan -var-file=prod.tfvars -out=prod.tfplan
run terraform apply prod.tfplan
show_file

step "12 - A saved plan can be applied only ONCE" \
  "Applying the same plan again fails as stale: the state moved on."
expect_fail terraform apply prod.tfplan

# -----------------------------------------------------------------------------
step "13 - Saved DESTROY plan" \
  "plan -destroy -out=... saves a destroy plan to review and run later."
run terraform plan -destroy -var-file=prod.tfvars -out=destroy.tfplan
run terraform apply destroy.tfplan
show_file

rm -f /tmp/dev.tfvars.orig
echo
echo "${BOLD}Done. Run ./scripts/cleanup.sh to reset.${RST}"
