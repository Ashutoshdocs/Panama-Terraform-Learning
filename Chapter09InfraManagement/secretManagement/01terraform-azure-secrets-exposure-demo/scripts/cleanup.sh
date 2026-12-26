#!/usr/bin/env bash
set -euo pipefail

# Removes the workload resource group. The separate state resource group is
# intentionally retained so users do not delete the state before they need it.
WORKLOAD_RG="${1:-rg-tf-secrets-demo}"

echo "This will delete Azure resources in: ${WORKLOAD_RG}"
read -r -p "Type DELETE to continue: " CONFIRM
if [[ "$CONFIRM" == "DELETE" ]]; then
  az group delete --name "$WORKLOAD_RG" --yes --no-wait
else
  echo "Cancelled."
fi
