# Terraform Remote State on Azure Blob Storage

## 1. Practical objective

This practical demonstrates how to configure Terraform to store its state remotely in an Azure Storage Account Blob container.

The uploaded project has been retained and cleaned up. It manages:

- Resource Group: `demo-rg`
- Network Security Group: `demo-nsg2`
- Location: `Central India`

Terraform remote backend settings from the supplied `backend.tf`:

| Setting | Value |
|---|---|
| Backend type | `azurerm` |
| Backend Resource Group | `tfstate12345` |
| Storage Account | `tfstateblaze` |
| Blob container | `tfstate` |
| State blob key | `terraform.tfstate` |

The backend resources are separate from the resources managed by `main.tf`. The backend Resource Group and Storage Account must exist **before** Terraform can initialize this backend.

## 2. Local state versus remote state

### Local state

```text
Azure Linux VM
└── terraform-project/
    └── terraform.tfstate
```

### Remote state

```text
Azure Linux VM
└── Terraform configuration
    └── backend.tf
          |
          | Azure CLI authentication
          v
Azure Storage Account: tfstateblaze
└── Container: tfstate
    └── terraform.tfstate
```

With the AzureRM backend, the state is stored as a blob in Azure Storage. The local project does not use a normal local `terraform.tfstate` as its active state after remote backend initialization. Terraform may keep local metadata under `.terraform/`, but the actual state is remote.

## 3. Prerequisites

- Azure subscription.
- Azure Linux VM (Ubuntu recommended) or another machine with Terraform and Azure CLI.
- Terraform CLI 1.5 or later.
- Azure CLI installed.
- Permissions to create the backend infrastructure if it does not already exist.
- Microsoft Entra ID permissions to access the storage blob data.

Check tools:

```bash
terraform version
az version
```

Sign in and select the subscription:

```bash
az login
az account list --output table
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

AzureRM provider 4.x needs the subscription ID. Set it in the current shell:

```bash
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
```

For future interactive Bash sessions, you may add that export to `~/.bashrc` and reload it:

```bash
echo 'export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"' >> ~/.bashrc
source ~/.bashrc
```

Do not put client secrets, passwords, or access keys in Terraform files.

## 4. Step 1 – Create the Azure Storage backend first

**Why must we create it first?**

Terraform needs to access the backend during `terraform init`. It cannot use a backend that it is simultaneously trying to create in the same configuration/state.

The backend infrastructure is:

- Resource Group: `tfstate12345`
- Storage Account: `tfstateblaze`
- Container: `tfstate`

The Storage Account name must be globally unique across Azure, 3–24 characters, lowercase letters and numbers only. The supplied name `tfstateblaze` may already be in use. If it is unavailable, choose a unique name and update `backend.tf` to exactly the same name.

Check whether the backend Resource Group exists:

```bash
az group show --name tfstate12345 --output table
```

If it does not exist, create it:

```bash
az group create \
  --name tfstate12345 \
  --location centralindia
```

Check whether the Storage Account exists:

```bash
az storage account show \
  --resource-group tfstate12345 \
  --name tfstateblaze \
  --output table
```

If it does not exist, create it:

```bash
az storage account create \
  --name tfstateblaze \
  --resource-group tfstate12345 \
  --location centralindia \
  --sku Standard_LRS \
  --kind StorageV2 \
  --min-tls-version TLS1_2 \
  --allow-blob-public-access false
```

If Azure reports that the name is already taken by another tenant or subscription, choose a different globally unique storage account name and update `backend.tf`.

## 5. Step 2 – Create the Blob container

Create the container:

```bash
az storage container create \
  --name tfstate \
  --account-name tfstateblaze \
  --auth-mode login
```

Verify:

```bash
az storage container list \
  --account-name tfstateblaze \
  --auth-mode login \
  --output table
```

The container should be named exactly `tfstate`, matching `backend.tf`.

## 6. Step 3 – Grant Blob data access

The identity used by Terraform needs data-plane permission to read, write, and manage blobs in the container.

For this classroom setup, assign **Storage Blob Data Contributor** at the Storage Account scope to the signed-in user:

```bash
STORAGE_ID=$(az storage account show \
  --resource-group tfstate12345 \
  --name tfstateblaze \
  --query id \
  --output tsv)

USER_OBJECT_ID=$(az ad signed-in-user show --query id -o tsv)

az role assignment create \
  --assignee-object-id "$USER_OBJECT_ID" \
  --assignee-principal-type User \
  --role "Storage Blob Data Contributor" \
  --scope "$STORAGE_ID"
```

If the command reports the role is already assigned, verify the existing assignment rather than creating duplicates.

Allow time for Azure RBAC propagation. Then test access by listing the container:

```bash
az storage blob list \
  --account-name tfstateblaze \
  --container-name tfstate \
  --auth-mode login \
  --output table
```

If using a VM managed identity instead of a user login, enable the VM's managed identity and assign `Storage Blob Data Contributor` to that identity at the Storage Account scope. The authentication settings in `backend.tf` would then need to be adjusted for managed identity authentication rather than Azure CLI authentication.

## 7. Step 4 – Understand backend.tf

The project uses:

```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "tfstate12345"
    storage_account_name = "tfstateblaze"
    container_name       = "tfstate"
    key                  = "terraform.tfstate"

    use_cli          = true
    use_azuread_auth = true
  }
}
```

| Argument | Explanation |
|---|---|
| `backend "azurerm"` | Uses Azure Blob Storage as the Terraform backend |
| `resource_group_name` | Resource Group containing the Storage Account |
| `storage_account_name` | Name of the backend Storage Account |
| `container_name` | Blob container holding the state |
| `key` | Name/path of the state blob inside the container |
| `use_cli` | Uses the authenticated Azure CLI identity |
| `use_azuread_auth` | Uses Microsoft Entra ID for Blob data access |

Backend configuration is initialized separately from ordinary Terraform input variables. Do not try to reference `var.*` values inside the backend block.

## 8. Step 5 – Initialize Terraform with remote state

Move to the project folder:

```bash
cd ~/terraform-azure-remote-state-demo
```

Set the subscription environment variable if it is not already set:

```bash
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
```

Initialize:

```bash
terraform init
```

Terraform will:

1. Read `backend.tf`.
2. Connect to the Azure Storage Account.
3. Authenticate using Azure CLI and Microsoft Entra ID.
4. Configure the `tfstate` container and `terraform.tfstate` blob as the backend.
5. Download the provider and initialize the working directory.

Verify:

```bash
terraform providers
```

## 9. Step 6 – Validate and review the configuration

```bash
terraform validate
terraform fmt -recursive
terraform plan
```

The supplied `main.tf` declares a Resource Group and an NSG with inbound SSH and HTTP rules.

If these resources do not exist, the plan should propose creating them. If they already exist outside Terraform state, Terraform may propose creation and Azure may reject the duplicate names. In that case, import the existing resources instead of applying a create plan.

## 10. Step 7 – Apply the demo (new resources only)

If `demo-rg` and `demo-nsg2` do not already exist and the plan is correct:

```bash
terraform apply
```

Review the proposed actions and type `yes` when prompted.

Terraform creates the Resource Group and NSG and writes the resulting state to the remote Azure Blob.

If the resources already exist, do not apply a create plan. Import them first as described in the next section.

## 11. Alternative – Import existing resources into the remote state

If `demo-rg` and/or `demo-nsg2` already exist in Azure, initialize the remote backend first, then import them into the matching resource addresses.

Get their Azure resource IDs:

```bash
RG_ID=$(az group show \
  --name demo-rg \
  --query id \
  --output tsv)

NSG_ID=$(az network nsg show \
  --resource-group demo-rg \
  --name demo-nsg2 \
  --query id \
  --output tsv)
```

Import:

```bash
terraform import azurerm_resource_group.rg "$RG_ID"

terraform import azurerm_network_security_group.nsg "$NSG_ID"
```

Check state:

```bash
terraform state list
terraform state show azurerm_resource_group.rg
terraform state show azurerm_network_security_group.nsg
```

Then review:

```bash
terraform plan
```

The configuration should reflect the actual intended Resource Group and NSG settings. The supplied NSG declares `AllowSSH` and `AllowHTTP`; if the existing NSG differs, inspect the plan and reconcile the configuration before applying.

## 12. Step 8 – Verify the state file in Azure Storage

List blobs in the container:

```bash
az storage blob list \
  --account-name tfstateblaze \
  --container-name tfstate \
  --auth-mode login \
  --output table
```

Expected blob name:

```text
terraform.tfstate
```

You can inspect state through Terraform:

```bash
terraform state list
terraform output
```

You can pull a read-only copy of the current remote state to standard output:

```bash
terraform state pull
```

For a local inspection file:

```bash
terraform state pull > remote-state-backup.json
```

Treat that backup as sensitive. Do not commit it to Git or expose it publicly.

## 13. Step 9 – Demonstrate remote state locking

The AzureRM backend supports state locking using Azure Blob Storage lease functionality.

For a classroom demonstration:

1. Open two terminals or two separate VM sessions.
2. Run Terraform operations against the same configuration and backend.
3. Explain that Terraform acquires a lock for state-changing operations.
4. If one process holds the lock, a competing operation should wait or report that the state is locked.
5. Let the first operation finish and explain that the lock is released.

Do not manually delete the state blob or break its lease as a routine cleanup action.

## 14. Migrate existing local state to Azure remote state

Use this section only if you already have a local Terraform state that you want to move to this Azure backend.

1. Back up the existing local state:

```bash
cp terraform.tfstate terraform.tfstate.backup
```

2. Add/configure `backend.tf` with the correct Azure Storage details.
3. Ensure the backend Resource Group, Storage Account, container, authentication, and RBAC permissions are ready.
4. Run:

```bash
terraform init -migrate-state
```

5. Review Terraform's migration prompt and confirm the state migration.
6. Verify the remote state:

```bash
terraform state list
terraform state pull
```

7. Verify the blob exists:

```bash
az storage blob list \
  --account-name tfstateblaze \
  --container-name tfstate \
  --auth-mode login \
  --output table
```

**Important:** `terraform init -migrate-state` is for migrating an existing local state. For a new project with no existing state, use ordinary `terraform init`. Do not use `-reconfigure` as a substitute for migration when you intend to preserve and move existing state.

## 15. Common errors

### Storage account not found

Check the Resource Group and account name:

```bash
az group show --name tfstate12345 --output table
az storage account show --resource-group tfstate12345 --name tfstateblaze --output table
```

### Container not found

Create it and verify the exact name:

```bash
az storage container create \
  --name tfstate \
  --account-name tfstateblaze \
  --auth-mode login
```

### AuthorizationPermissionMismatch / 403

The signed-in identity may lack Blob data-plane access. Assign `Storage Blob Data Contributor` at the Storage Account scope and allow time for role propagation. Management-plane roles such as Contributor do not automatically grant Blob data access.

### Subscription ID missing

```bash
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
```

### Backend configuration changed

If this is a new backend and no state needs migration, use:

```bash
terraform init -reconfigure
```

If you need to preserve and move an existing local state, use:

```bash
terraform init -migrate-state
```

### State lock error

Another Terraform operation may be active. Confirm no operation is running before considering any recovery procedure. Do not force-unlock unless you have verified the lock is stale and understand the risk.

## 16. Security best practices

- Keep the Storage Account private; do not enable anonymous Blob access.
- Use Microsoft Entra ID authentication instead of storage account keys where possible.
- Grant only the required Blob data role at the narrowest practical scope.
- Restrict who can read and modify the state container.
- Enable appropriate Storage Account protections, monitoring, and recovery options.
- Do not store state backups in public folders or source control.
- Use separate state keys/containers or accounts for different environments.
- Consider versioning and soft delete for state recovery, with suitable retention.
- Protect the VM and its Azure CLI session.

## 17. Final command recap

```bash
# Login and subscription
az login
az account set --subscription "<SUBSCRIPTION_ID>"
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"

# Create backend infrastructure first (if not already present)
az group create --name tfstate12345 --location centralindia

az storage account create \
  --name tfstateblaze \
  --resource-group tfstate12345 \
  --location centralindia \
  --sku Standard_LRS \
  --kind StorageV2 \
  --min-tls-version TLS1_2 \
  --allow-blob-public-access false

az storage container create \
  --name tfstate \
  --account-name tfstateblaze \
  --auth-mode login

# Initialize remote backend
terraform init
terraform validate
terraform plan

# Apply only if resources are new and plan is correct
terraform apply

# Verify
terraform state list
terraform output

az storage blob list \
  --account-name tfstateblaze \
  --container-name tfstate \
  --auth-mode login \
  --output table
```

## 18. Expected learning outcome

Students should be able to explain:

1. What Terraform state is and why it is required.
2. Difference between local and remote state.
3. Why the Azure Storage Account and container must exist before backend initialization.
4. What each argument in `backend "azurerm"` means.
5. How Terraform authenticates to Azure Storage using Microsoft Entra ID.
6. Why Blob data permissions are required.
7. How to verify that state is stored in Azure Blob Storage.
8. How remote state locking helps prevent concurrent state modifications.
9. How to migrate an existing local state to a remote backend.

**End result:** Terraform manages the demo Resource Group and NSG while storing the Terraform state remotely in the Azure Storage Account container.
