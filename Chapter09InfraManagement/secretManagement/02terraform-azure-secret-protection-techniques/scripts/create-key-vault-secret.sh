#!/usr/bin/env bash
set -euo pipefail
SUBSCRIPTION_ID="${1:?Usage: ./scripts/create-key-vault-secret.sh <subscription-id> <unique-key-vault-name>}"
KEY_VAULT_NAME="${2:?Usage: ./scripts/create-key-vault-secret.sh <subscription-id> <unique-key-vault-name>}"
KV_RG="rg-tf-secret-vault-demo"
LOCATION="Central India"

az account set --subscription "$SUBSCRIPTION_ID"
az group create --name "$KV_RG" --location "$LOCATION" --output table
az keyvault create --name "$KEY_VAULT_NAME" --resource-group "$KV_RG" --location "$LOCATION" --enable-rbac-authorization true --output table

USER_OBJECT_ID="$(az ad signed-in-user show --query id -o tsv)"
KV_ID="$(az keyvault show --name "$KEY_VAULT_NAME" --resource-group "$KV_RG" --query id -o tsv)"
az role assignment create --assignee "$USER_OBJECT_ID" --role "Key Vault Secrets Officer" --scope "$KV_ID"

echo "Wait for RBAC propagation. Then enter a dummy password when prompted."
read -r -s -p "Enter DEMO-ONLY SQL password: " DEMO_SECRET
echo
az keyvault secret set --vault-name "$KEY_VAULT_NAME" --name "sql-admin-password" --value "$DEMO_SECRET" --output none
unset DEMO_SECRET
echo "Secret created in Key Vault."
