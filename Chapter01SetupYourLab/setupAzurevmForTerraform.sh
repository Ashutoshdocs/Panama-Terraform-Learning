
#!/bin/bash

set -e

# =========================================================
# Azure VM Creation with System Assigned Managed Identity
# =========================================================

# STEP 1: Variables
RG_NAME="rg-managedidentity-demo"
LOCATION="centralindia"
VM_NAME="vm-managedidentity-demo"
ADMIN_USER="azureadmin"
VM_SIZE="Standard_D2s_v5"

read -s -p "Enter VM Admin Password: " ADMIN_PASSWORD
echo ""

# STEP 2: Check Azure Login
echo "Checking Azure login..."

az account show > /dev/null

SUBSCRIPTION_ID=$(az account show --query id -o tsv)

echo "Subscription ID: $SUBSCRIPTION_ID"

# STEP 3: Create Resource Group
echo "Creating Resource Group..."

az group create  --name "$RG_NAME"  --location "$LOCATION" --output none

# STEP 4: Create Azure VM
echo "Creating Azure VM..."

az vm create  --resource-group "$RG_NAME" --name "$VM_NAME"   --location "$LOCATION"  --size "$VM_SIZE" --image Ubuntu2404  --admin-username "$ADMIN_USER"   --authentication-type password   --admin-password "$ADMIN_PASSWORD" --public-ip-sku Standard --assign-identity

# STEP 5: Retrieve Managed Identity Principal ID
echo "Retrieving Managed Identity Principal ID..."

PRINCIPAL_ID=$(az vm show   --resource-group "$RG_NAME"   --name "$VM_NAME"  --query identity.principalId  --output tsv)

echo "Principal ID: $PRINCIPAL_ID"

# STEP 6: Assign Contributor Role at Subscription Scope
echo "Assigning Contributor Role..."

az role assignment create   --assignee-object-id "$PRINCIPAL_ID"  --assignee-principal-type ServicePrincipal   --role "Contributor"     --scope "/subscriptions/$SUBSCRIPTION_ID"

# STEP 7: Verify Role Assignment
echo "Verifying Role Assignment..."

az role assignment list --assignee "$PRINCIPAL_ID" --scope "/subscriptions/$SUBSCRIPTION_ID"  --output table

# STEP 8: Retrieve Public IP
PUBLIC_IP=$(az vm show   --resource-group "$RG_NAME"   --name "$VM_NAME"  --show-details  --query publicIps  --output tsv)

# STEP 9: Display Summary
echo ""
echo "========================================================="
echo "          AZURE VM CREATION COMPLETED"
echo "========================================================="
echo "Resource Group : $RG_NAME"
echo "VM Name        : $VM_NAME"
echo "VM Size        : $VM_SIZE"
echo "Admin User     : $ADMIN_USER"
echo "Public IP      : $PUBLIC_IP"
echo "Identity       : System Assigned"
echo "Principal ID   : $PRINCIPAL_ID"
echo "RBAC Role      : Contributor"
echo "Scope          : Subscription"
echo "========================================================="

echo ""
echo "Connect using:"
echo "ssh $ADMIN_USER@$PUBLIC_IP"

unset ADMIN_PASSWORD
