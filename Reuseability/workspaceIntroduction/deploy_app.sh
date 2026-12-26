#!/usr/bin/env bash
set -euo pipefail

ENVIRONMENT="${1:-}"
if [[ ! "$ENVIRONMENT" =~ ^(dev|prod|psq)$ ]]; then
  echo "Usage: ./deploy_app.sh dev|prod|psq"
  exit 1
fi

CURRENT_WORKSPACE="$(terraform workspace show)"
if [[ "$CURRENT_WORKSPACE" != "$ENVIRONMENT" ]]; then
  echo "ERROR: Current Terraform workspace is '$CURRENT_WORKSPACE', but requested deployment is '$ENVIRONMENT'."
  echo "Run: terraform workspace select $ENVIRONMENT"
  exit 1
fi

RESOURCE_GROUP="$(terraform output -raw resource_group_name)"
WEB_APP="$(terraform output -raw web_app_name)"

if [[ -z "$RESOURCE_GROUP" || -z "$WEB_APP" ]]; then
  echo "Terraform outputs are missing. Apply the infrastructure first."
  exit 1
fi

PACKAGE="app-${ENVIRONMENT}.zip"
rm -f "$PACKAGE"

# Zip the app files at the root of the package (not the containing app folder).
(
  cd app
  zip -r "../${PACKAGE}" . -x "__pycache__/*" "*.pyc"
)

echo "Deploying ${PACKAGE} to ${WEB_APP} in workspace ${ENVIRONMENT}..."
az webapp deploy \
  --resource-group "$RESOURCE_GROUP" \
  --name "$WEB_APP" \
  --src-path "$PACKAGE" \
  --type zip

echo
echo "Deployment submitted."
echo "App URL: $(terraform output -raw web_app_url)"
