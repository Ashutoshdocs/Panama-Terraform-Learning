#!/usr/bin/env bash
set -euo pipefail
echo "Destroy Terraform-managed SQL resources from 02-writeonly-sql-credential first:"
echo "  cd 02-writeonly-sql-credential && terraform destroy"
echo "Then remove the demo Key Vault resource group if no longer needed:"
echo "  az group delete --name rg-tf-ephemeral-demo --yes --no-wait"
echo "Delete rg-tf-ephemeral-state only after you no longer need remote state."
