#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# Guided classroom demo: init -> plan -> apply, and proof that Terraform is
# declarative (idempotent, converges to desired state, detects drift).
#
#   ./scripts/demo.sh            # pauses before each step (press Enter)
#   AUTO=1 ./scripts/demo.sh     # runs straight through
# -----------------------------------------------------------------------------
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$ROOT/02-workflow"
SHOW="$ROOT/scripts/show-files.sh"

BOLD=$'\e[1m'; CYAN=$'\e[36m'; YEL=$'\e[33m'; RST=$'\e[0m'

step() {
  echo
  echo "${BOLD}${CYAN}==================================================================${RST}"
  echo "${BOLD}${CYAN} STEP $1${RST}"
  echo "${BOLD}${CYAN}==================================================================${RST}"
  shift
  for line in "$@"; do echo "${YEL}  $line${RST}"; done
  if [ "${AUTO:-0}" != "1" ]; then read -r -p "  [Enter to run] " _; fi
}

run() { echo "${BOLD}\$ $*${RST}"; "$@"; }

set_tfvars() {   # set_tfvars <server_count> <environment>
  cat > "$WORK/terraform.tfvars" <<EOF
# terraform.tfvars - the "knobs" students change during the demo.
# Terraform loads this file automatically.

server_count = $1
environment  = "$2"
EOF
  echo "${BOLD}terraform.tfvars is now:${RST}"; grep -v '^#' "$WORK/terraform.tfvars" | sed '/^$/d'
}

command -v terraform >/dev/null || { echo "terraform not found on PATH"; exit 1; }
"$ROOT/scripts/cleanup.sh" >/dev/null
cd "$WORK"
run terraform version

# --- INIT --------------------------------------------------------------------
step "1 - BEFORE init" \
  "Only our .tf code exists. No providers, no state."
run "$SHOW"

step "2 - terraform init" \
  "init reads required_providers + module blocks, then:" \
  "  - downloads provider plugins   -> .terraform/providers/..." \
  "  - installs modules             -> .terraform/modules/modules.json" \
  "  - writes the dependency lock   -> .terraform.lock.hcl" \
  "  - sets up the backend (default: local)" \
  "init creates NO infrastructure and NO terraform.tfstate."
run terraform init

step "3 - AFTER init: what files appeared?" \
  "Notice: .terraform/ and .terraform.lock.hcl - but still no terraform.tfstate."
run "$SHOW"
echo; echo "${BOLD}--- .terraform.lock.hcl (commit this file!) ---${RST}"
sed -n '1,12p' .terraform.lock.hcl; echo "  ..."
echo; echo "${BOLD}--- .terraform/modules/modules.json ---${RST}"
cat .terraform/modules/modules.json; echo

step "4 - fmt and validate (optional hygiene)" \
  "validate needs init first - it uses the provider schemas just downloaded."
run terraform fmt -check -recursive || true
run terraform validate

# --- PLAN --------------------------------------------------------------------
step "5 - terraform plan -out=tfplan" \
  "plan = compare DESIRED (code) with CURRENT (state + real world)." \
  "State is empty, so expect: Plan: 5 to add, 0 to change, 0 to destroy." \
  "(1 random_pet + 3 server files + 1 welcome file). Nothing is created yet."
run terraform plan -out=tfplan
echo; ls -l tfplan
[ -d output ] && echo "output/ exists?!" || echo "${BOLD}output/ does not exist yet - plan changed nothing.${RST}"

# --- APPLY -------------------------------------------------------------------
step "6 - terraform apply tfplan" \
  "Applies EXACTLY the saved plan - no second prompt, no surprises." \
  "Watch: terraform.tfstate gets created (Terraform's memory)."
run terraform apply tfplan
run "$SHOW"
run terraform state list

# --- DECLARATIVE PROOF 1: idempotent ----------------------------------------
step "7 - PROOF 1: run plan again with no code change" \
  "Imperative scripts redo the work. Terraform says:" \
  "  'No changes. Your infrastructure matches the configuration.'"
run terraform plan

# --- DECLARATIVE PROOF 2: scale up ------------------------------------------
step "8 - PROOF 2: change desired state 3 -> 5 servers" \
  "We do NOT write 'create 2 more'. We just say 'there should be 5'." \
  "Expect: Plan: 2 to add, 0 to change, 0 to destroy."
set_tfvars 5 dev
run terraform apply -auto-approve
ls -1 output

# --- DECLARATIVE PROOF 3: scale down ----------------------------------------
step "9 - PROOF 3: change desired state 5 -> 2 servers" \
  "No delete script needed. Expect: 0 to add, 0 to change, 3 to destroy." \
  "Also watch terraform.tfstate.backup appear (previous state copy)."
set_tfvars 2 dev
run terraform apply -auto-approve
ls -1 output
run "$SHOW"

# --- DECLARATIVE PROOF 4: drift --------------------------------------------
step "10 - PROOF 4: drift - someone edits a managed file by hand" \
  "We tamper with output/server-1.txt outside Terraform." \
  "plan refreshes real state, sees the mismatch, and plans to fix it."
echo "HACKED BY HAND" >> output/server-1.txt
run cat output/server-1.txt
run terraform plan
run terraform apply -auto-approve
run cat output/server-1.txt

# --- DECLARATIVE PROOF 5: change an attribute ------------------------------
step "11 - PROOF 5: change environment dev -> prod" \
  "Files whose content changes are replaced (-/+). random_pet is NOT" \
  "touched, so the team name stays the same - Terraform remembers it in state."
run terraform output team_name
set_tfvars 2 prod
run terraform apply -auto-approve
run terraform output team_name
run cat output/welcome.txt

# --- DESTROY -----------------------------------------------------------------
step "12 - terraform destroy" \
  "Desired state = nothing. Terraform removes everything it manages," \
  "and ONLY what it manages (it reads the list from state)."
run terraform destroy -auto-approve
ls output 2>/dev/null || echo "(output/ is empty or gone)"
run "$SHOW"

echo
echo "${BOLD}Done. Run ./scripts/cleanup.sh to reset everything.${RST}"
