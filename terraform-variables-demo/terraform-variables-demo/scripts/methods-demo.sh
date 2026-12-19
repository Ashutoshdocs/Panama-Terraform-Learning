#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# Part 1: every way to give a variable a value.
#   ./scripts/methods-demo.sh          # interactive (you answer one prompt)
#   AUTO=1 ./scripts/methods-demo.sh   # no pauses; the prompt value comes from TF_VAR instead
# -----------------------------------------------------------------------------
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT/01-each-method" || exit 1

BOLD=$'\e[1m'; CYAN=$'\e[36m'; YEL=$'\e[33m'; RED=$'\e[31m'; RST=$'\e[0m'
step() {
  echo; echo "${BOLD}${CYAN}=== STEP $1 ===${RST}"; shift
  for l in "$@"; do echo "${YEL}  $l${RST}"; done
  [ "${AUTO:-0}" = "1" ] || read -r -p "  [Enter to run] " _
}
say() { echo "${BOLD}\$ $*${RST}"; }

command -v terraform >/dev/null || { echo "terraform not found on PATH"; exit 1; }
rm -rf .terraform terraform.tfstate*
unset TF_VAR_from_env TF_VAR_tags TF_VAR_db_password TF_VAR_from_prompt

# -----------------------------------------------------------------------------
step 1 "terraform init"
say terraform init; terraform init -input=false >/dev/null && echo "  initialized"

step 2 "Look at the files. Which ones will Terraform load by itself?" \
  "Auto-loaded: terraform.tfvars, terraform.tfvars.json, *.auto.tfvars" \
  "NOT auto-loaded: custom.tfvars (needs -var-file)"
ls -1 ./*.tf ./*.tfvars ./*.json

step 3 "Plan with ONLY the automatic sources, prompts turned off (-input=false)" \
  "Expect: 'No value for required variable' errors for every variable" \
  "that has no default and no automatic file: from_var_file, from_cli_var," \
  "from_env, from_prompt, tags, db_password."
say terraform plan -input=false
terraform plan -input=false 2>&1 | grep -E 'No value for required variable|variable "' | sort -u
echo "${RED}^^^ EXPECTED ERRORS - these variables still need a value ^^^${RST}"

# -----------------------------------------------------------------------------
step 4 "Set the environment variables (method 7, 9, 10)" \
  "TF_VAR_<variable_name> - the name after TF_VAR_ must match exactly (case too)." \
  "Complex types (map/list) use HCL syntax inside the string."
export TF_VAR_from_env="I came from the TF_VAR_from_env environment variable"
export TF_VAR_tags='{ team = "devops", owner = "student" }'
export TF_VAR_db_password='S3cr3t-Passw0rd'
env | grep '^TF_VAR_' | sed 's/^/  /'

# -----------------------------------------------------------------------------
if [ "${AUTO:-0}" = "1" ]; then
  export TF_VAR_from_prompt="(AUTO mode: set via TF_VAR because nobody is here to type)"
  PROMPT_NOTE="AUTO mode: from_prompt comes from TF_VAR_from_prompt instead of a prompt."
else
  PROMPT_NOTE="Terraform will ASK for var.from_prompt - type anything and press Enter."
fi

step 5 "Apply using ALL methods together" \
  "-var-file=custom.tfvars   -> method 5" \
  "-var 'from_cli_var=...'   -> method 6" \
  "$PROMPT_NOTE"
say "terraform apply -auto-approve -var-file=custom.tfvars -var 'from_cli_var=I came from -var on the command line'"
terraform apply -auto-approve \
  -var-file=custom.tfvars \
  -var 'from_cli_var=I came from -var on the command line'

step 6 "Read the results" \
  "Every value names its source. db_password is hidden because it is sensitive."
say terraform output; terraform output

step 7 "Sensitive is NOT encryption" \
  "You can still read it on purpose, and it is stored in plain text in state."
say terraform output -raw db_password; terraform output -raw db_password; echo
say "grep -c S3cr3t terraform.tfstate"; echo "  matches in state file: $(grep -c S3cr3t terraform.tfstate)"

unset TF_VAR_from_env TF_VAR_tags TF_VAR_db_password TF_VAR_from_prompt
echo; echo "${BOLD}Done. Next: ./scripts/precedence-demo.sh${RST}"
