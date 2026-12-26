#!/usr/bin/env bash
set -euo pipefail
SUBSCRIPTION_ID="${1:?Usage: ./scripts/bootstrap-state.sh <subscription-id> <unique-storage-account-name>}"
STORAGE_ACCOUNT="${2:?Usage: ./scripts/bootstrap-state.sh <subscription-id> <unique-storage-account-name>}"
STATE_RG="rg-tfstate-secret-demo"
LOCATION="Central India"

az account set --subscription "$SUBSCRIPTION_ID"
az group create --name "$STATE_RG" --location "$LOCATION" --output table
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

USER_OBJECT_ID="$(az ad signed-in-user show --query id -o tsv)"
ACCOUNT_ID="$(az storage account show --name "$STORAGE_ACCOUNT" --resource-group "$STATE_RG" --query id -o tsv)"
az role assignment create --assignee "$USER_OBJECT_ID" --role "Storage Blob Data Contributor" --scope "$ACCOUNT_ID"
az storage container create --name tfstate --account-name "$STORAGE_ACCOUNT" --auth-mode login --output table
echo "State backend ready. Update each folder's backend.hcl.example and save as backend.hcl."
