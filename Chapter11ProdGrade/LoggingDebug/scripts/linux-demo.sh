#!/usr/bin/env bash
set -euo pipefail

# Run this script from the project root: bash scripts/linux-demo.sh
cd "$(dirname "$0")/../terraform"

echo "== Azure identity =="
az account show --output table

echo "== Initialize and validate =="
terraform init
terraform fmt -check
terraform validate

echo "== Normal plan =="
terraform plan

echo "== TRACE logs to file =="
rm -f terraform-trace.log
export TF_LOG=TRACE
export TF_LOG_PATH=./terraform-trace.log
terraform plan
unset TF_LOG TF_LOG_PATH
echo "Log saved to $(pwd)/terraform-trace.log"

echo "== Core-only logs =="
rm -f terraform-core.log
export TF_LOG_CORE=TRACE
export TF_LOG_PATH=./terraform-core.log
terraform plan
unset TF_LOG_CORE TF_LOG_PATH

echo "== Provider-only logs =="
rm -f terraform-provider.log
export TF_LOG_PROVIDER=TRACE
export TF_LOG_PATH=./terraform-provider.log
terraform plan
unset TF_LOG_PROVIDER TF_LOG_PATH

echo "Demo complete. Apply manually with: terraform apply"
