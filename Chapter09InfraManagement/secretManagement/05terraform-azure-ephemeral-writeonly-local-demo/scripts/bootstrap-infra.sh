#!/usr/bin/env bash
set -euo pipefail
SUB="${1:?Usage: ./scripts/bootstrap-infra.sh <subscription-id> <unique-storage-account> <unique-key-vault-name>}"
STORAGE="${2:?Provide unique storage account name}"
VAULT="${3:?Provide unique Key Vault name}"

az account set --subscription "$SUB"
az group create --name rg-tf-ephemeral-state --location "Central India" --output table
az storage account create \
  --name "$STORAGE" --resource-group rg-tf-ephemeral-state \
  --location "Central India" --sku Standard_LRS --kind StorageV2 \
  --https-only true --min-tls-version TLS1_2 \
  --allow-blob-public-access false --output table

az storage container create --name tfstate --account-name "$STORAGE" --auth-mode login --output table

az group create --name rg-tf-ephemeral-demo --location "Central India" --output table
az keyvault create --name "$VAULT" --resource-group rg-tf-ephemeral-demo \
  --location "Central India" --enable-rbac-authorization true --output table

USER_ID=$(az ad signed-in-user show --query id -o tsv)
STORAGE_ID=$(az storage account show --name "$STORAGE" --resource-group rg-tf-ephemeral-state --query id -o tsv)
VAULT_ID=$(az keyvault show --name "$VAULT" --resource-group rg-tf-ephemeral-demo --query id -o tsv)

az role assignment create --assignee "$USER_ID" --role "Storage Blob Data Contributor" --scope "$STORAGE_ID"
az role assignment create --assignee "$USER_ID" --role "Key Vault Secrets Officer" --scope "$VAULT_ID"
az role assignment create --assignee "$USER_ID" --role "Key Vault Secrets User" --scope "$VAULT_ID"

echo "Wait for RBAC propagation, then create a demo secret:"
read -r -s -p "Enter a dummy secret value (not a production password): " SECRET_VALUE
echo
az keyvault secret set --vault-name "$VAULT" --name terraform-ephemeral-demo --value "$SECRET_VALUE" --output none
unset SECRET_VALUE
echo "Bootstrap completed."
