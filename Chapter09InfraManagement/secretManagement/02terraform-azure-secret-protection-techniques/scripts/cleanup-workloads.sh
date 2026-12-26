#!/usr/bin/env bash
set -euo pipefail
for RG in rg-tf-secret-protection-demo rg-tf-secret-kv-demo; do
  echo "Deleting workload resource group if it exists: $RG"
  az group delete --name "$RG" --yes --no-wait || true
done
echo "Key Vault and remote state resource groups are intentionally retained."
echo "Delete them only after you no longer need the secret/state and have verified cleanup."
