#!/usr/bin/env bash
set -euo pipefail

# Creates the Azure Storage backend. Choose a globally unique lowercase
# storage account name (3-24 chars, letters and numbers only).
SUBSCRIPTION_ID="${1:?Usage: ./scripts/bootstrap-state.sh <subscription-id> <storage-account-name>}"
STORAGE_ACCOUNT="${2:?Usage: ./scripts/bootstrap-state.sh <subscription-id> <storage-account-name>}"

STATE_RG="rg-tfstate-secrets-demo"
LOCATION="Central India"
CONTAINER="tfstate"

az account set --subscription "$SUBSCRIPTION_ID"

az group create \
  --name "$STATE_RG" \
  --location "$LOCATION" \
  --output table

az storage account create \
  --name "$STORAGE_ACCOUNT" \
  --resource-group "$STATE_RG" \
  --location "$LOCATION" \
  --sku Standard_LRS \
  --kind StorageV2 \
  --min-tls-version TLS1_2 \
  --allow-blob-public-access false \
  --https-only true \
  --output table

# Use Microsoft Entra ID rather than account keys for blob data access.
az role assignment create \
  --assignee "$(az ad signed-in-user show --query id -o tsv)" \
  --role "Storage Blob Data Contributor" \
  --scope "$(az storage account show --name "$STORAGE_ACCOUNT" --resource-group "$STATE_RG" --query id -o tsv)"

# Role assignment propagation can take a few minutes.
az storage container create \
  --name "$CONTAINER" \
  --account-name "$STORAGE_ACCOUNT" \
  --auth-mode login \
  --output table

echo
echo "Backend storage created."
echo "Copy backend.hcl.example to backend.hcl and replace the storage account name."
echo "If container creation returns AuthorizationPermissionMismatch, wait for RBAC propagation and retry."
