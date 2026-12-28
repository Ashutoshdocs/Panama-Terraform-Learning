# Terraform State Migration: Local Backend to Azure Remote Backend

## 1. Objective

This practical demonstrates how to migrate an existing Terraform state file from the local filesystem of an Azure Linux VM to Azure Blob Storage.

The supplied Terraform configuration manages:

- Resource Group: `demo-rg`
- Network Security Group: `demo-nsgwb`
- Location: `Central India`
- NSG rules: `AllowSSH` (TCP 22) and `AllowHTTP` (TCP 80)

The remote backend settings used in this practical are:

| Setting | Value |
|---|---|
| Backend Resource Group | `tfstate12345` |
| Storage Account | `tfstateblaze` |
| Blob container | `tfstate` |
| State blob key | `terraform.tfstate` |

> The backend Storage Account and container must be created before migration. They are the destination for the state and cannot be created by the same Terraform configuration while that configuration is trying to initialize the backend.

## 2. What does state migration mean?

Before migration, Terraform state is local:

```text
Azure Linux VM
└── ~/terraform-migration-demo/
    └── terraform.tfstate
```

After migration, Terraform uses the remote Azure Blob:

```text
Azure Linux VM
└── ~/terraform-migration-demo/
    ├── main.tf
    ├── provider.tf
    ├── backend.tf
    └── .terraform/

Azure Storage Account: tfstateblaze
└── Container: tfstate
    └── terraform.tfstate
```

The infrastructure does not move. Only the location where Terraform stores its state changes.

### Key command

```bash
terraform init -migrate-state
```

This tells Terraform to copy the existing state from the previously configured backend (local, in this exercise) to the newly configured backend (Azure Blob Storage).

## 3. Prerequisites

- Azure subscription.
- Azure Linux VM with Terraform and Azure CLI installed.
- Terraform CLI 1.5 or later.
- Azure CLI authenticated to the intended subscription.
- Permission to create the backend Storage Account/container if they do not exist.
- Blob data-plane access for the identity used by Terraform.
- Existing local Terraform state for this project.

Check versions:

```bash
terraform version
az version
```

Sign in and select the subscription:

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

AzureRM provider 4.x requires the subscription ID. Set it in the current Bash session:

```bash
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
```

## 4. Understand the two independent resource groups

There are two different purposes in this demo:

| Resource | Purpose |
|---|---|
| `demo-rg` | Application/demo Resource Group managed by `main.tf` |
| `tfstate12345` | Backend Resource Group containing the Storage Account |

The backend must exist independently before Terraform migrates its state.

## 5. Step 1 – Create the remote backend infrastructure

First check whether the backend Resource Group exists:

```bash
az group show --name tfstate12345 --output table
```

If it does not exist, create it:

```bash
az group create \
  --name tfstate12345 \
  --location centralindia
```

Check the Storage Account:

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

**Storage Account names are globally unique.** If `tfstateblaze` is unavailable, choose a unique lowercase alphanumeric name (3–24 characters) and update `backend.tf` to match it.

Create the Blob container:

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

## 6. Step 2 – Grant access to the state container

The signed-in identity needs Blob data access. For this demo, assign **Storage Blob Data Contributor** at the Storage Account scope.

```bash
STORAGE_ID=$(az storage account show \
  --resource-group tfstate12345 \
  --name tfstateblaze \
  --query id -o tsv)

USER_OBJECT_ID=$(az ad signed-in-user show --query id -o tsv)

az role assignment create \
  --assignee-object-id "$USER_OBJECT_ID" \
  --assignee-principal-type User \
  --role "Storage Blob Data Contributor" \
  --scope "$STORAGE_ID"
```

If the role is already assigned, verify it rather than creating duplicates. Allow time for RBAC propagation.

Test Blob data access:

```bash
az storage blob list \
  --account-name tfstateblaze \
  --container-name tfstate \
  --auth-mode login \
  --output table
```

A management-plane role such as Contributor alone does not necessarily grant Blob data access. The identity needs a Blob data role.

## 7. Step 3 – Create local state first (initial part of the demo)

This step represents the starting point: a project whose state currently lives on the VM.

For a fresh classroom run, copy the project files into a working directory **without `backend.tf` initially**:

```bash
mkdir -p ~/terraform-migration-demo
cd ~/terraform-migration-demo
```

Place these files in the directory:

- `provider.tf`
- `main.tf`
- `variables.tf`
- `terraform.tfvars`
- `outputs.tf`

Initialize with the default local backend:

```bash
terraform init
terraform validate
```

Review the plan:

```bash
terraform plan
```

If `demo-rg` and `demo-nsgwb` do not already exist and the plan is correct, create them:

```bash
terraform apply
```

Confirm the local state exists:

```bash
ls -lh terraform.tfstate
realpath terraform.tfstate
terraform state list
```

Expected tracked addresses:

```text
azurerm_resource_group.rg
azurerm_network_security_group.nsg
```

If these resources already exist in Azure but are not tracked in state, do not apply a create plan. Import them into the local state first, then verify the plan. See the Import note below.

## 8. Step 4 – Back up the local state before migration

This is a critical teaching step.

```bash
cp terraform.tfstate terraform.tfstate.before-migration.backup
```

Check both files:

```bash
ls -lh terraform.tfstate*
```

Treat the backup as sensitive. Do not commit it to Git or place it in a public directory.

If the project uses state locking metadata, do not manually edit the state file. Let Terraform manage state operations.

## 9. Step 5 – Add backend.tf

Now add the supplied `backend.tf` to the same project directory.

It contains:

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

The settings mean:

- `resource_group_name`: Resource Group containing the backend Storage Account.
- `storage_account_name`: Azure Storage Account name.
- `container_name`: Blob container for state.
- `key`: Blob name used for the state.
- `use_cli`: Authenticate using Azure CLI.
- `use_azuread_auth`: Use Microsoft Entra ID for Blob data access.

The backend block cannot use ordinary Terraform variables such as `var.resource_group_name`. Backend initialization happens before normal resource planning.

## 10. Step 6 – Migrate local state to Azure Blob Storage

Make sure you are in the same directory that contains the existing local `terraform.tfstate`:

```bash
cd ~/terraform-migration-demo
pwd
ls -lh terraform.tfstate backend.tf
```

Confirm Azure CLI authentication and subscription:

```bash
az account show --output table
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
```

Now run:

```bash
terraform init -migrate-state
```

Terraform detects the backend configuration change and asks whether to copy the existing state to the new backend.

Review the prompt and confirm the migration.

**This is the central command of the practical.**

Do not run `terraform init -reconfigure` for this exercise. `-reconfigure` configures the new backend without migrating the existing state. Use `-migrate-state` when the intention is to preserve and move the existing state.

## 11. Step 7 – Verify that state is now remote

List the resources:

```bash
terraform state list
```

Expected:

```text
azurerm_resource_group.rg
azurerm_network_security_group.nsg
```

Inspect remote state through Terraform:

```bash
terraform state pull
```

Check the Blob container:

```bash
az storage blob list \
  --account-name tfstateblaze \
  --container-name tfstate \
  --auth-mode login \
  --output table
```

Expected blob:

```text
terraform.tfstate
```

You can download a separate inspection copy if needed:

```bash
terraform state pull > remote-state-inspection.json
```

This creates a local copy for inspection; it does not change the active backend. Treat the file as sensitive and remove it securely when no longer needed.

## 12. Step 8 – Run plan after migration

```bash
terraform plan
```

If the configuration matches the real Azure infrastructure, the expected result is:

```text
No changes. Your infrastructure matches the configuration.
```

If changes are proposed, review them. State migration does not change the infrastructure or automatically rewrite the Terraform configuration.

## 13. What happens to the old local state file?

After a successful migration:

- Azure Blob Storage becomes the active backend.
- Terraform commands use the remote state.
- The old local state file may remain as a local backup/artifact depending on Terraform version and migration workflow.
- Keep your explicit `terraform.tfstate.before-migration.backup` until the remote state is verified and backed up appropriately.
- Do not assume that a local file remaining in the directory is still the active state.

Use these commands to understand the active backend and state:

```bash
terraform init
terraform state list
terraform state pull
```

Do not manually delete state files until migration is confirmed and backups are secured.

## 14. Troubleshooting

### Error: Backend initialization required

Run:

```bash
terraform init -migrate-state
```

If this is a brand-new project with no existing local state, use ordinary `terraform init` instead.

### Error: 403 / AuthorizationPermissionMismatch

The signed-in identity may lack Blob data access. Assign `Storage Blob Data Contributor` at the Storage Account scope and allow RBAC propagation.

### Error: Storage account not found

Verify the backend Resource Group and Storage Account names:

```bash
az group show --name tfstate12345 --output table
az storage account show --resource-group tfstate12345 --name tfstateblaze --output table
```

### Error: Subscription ID could not be determined

```bash
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
```

### Wrong backend configuration

- Use `terraform init -migrate-state` to preserve and move existing state.
- Use `terraform init -reconfigure` only when intentionally switching backend configuration without migrating the prior state.
- Do not switch backends casually or overwrite a remote state without reviewing the migration prompt.

### Resources missing after migration

Check the remote state:

```bash
terraform state list
terraform state pull
```

Also confirm that you are using the correct Storage Account, container, and `key` in `backend.tf`.

## 15. Optional – Import existing resources before migration

If `demo-rg` and `demo-nsgwb` already exist in Azure but are not in Terraform state, first import them while the project still uses the local backend.

```bash
RG_ID=$(az group show \
  --name demo-rg \
  --query id -o tsv)

NSG_ID=$(az network nsg show \
  --resource-group demo-rg \
  --name demo-nsgwb \
  --query id -o tsv)

terraform import azurerm_resource_group.rg "$RG_ID"
terraform import azurerm_network_security_group.nsg "$NSG_ID"
```

Verify and back up local state, then follow the migration steps above.

## 16. Final command sequence

Assuming the local state already exists and backend infrastructure has been created:

```bash
cd ~/terraform-migration-demo

# Confirm local state and make a backup
terraform state list
cp terraform.tfstate terraform.tfstate.before-migration.backup

# Authenticate
az login
az account set --subscription "<SUBSCRIPTION_ID>"
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"

# Add backend.tf, then migrate
terraform init -migrate-state

# Verify remote state
terraform state list
terraform state pull

az storage blob list \
  --account-name tfstateblaze \
  --container-name tfstate \
  --auth-mode login \
  --output table

# Confirm no unexpected infrastructure changes
terraform plan
```

## 17. Expected learning outcome

Students should be able to explain:

1. What Terraform state migration means.
2. Difference between local and remote backends.
3. Why the destination Azure Storage Account and container must exist first.
4. Why a state backup is important.
5. What `terraform init -migrate-state` does.
6. Difference between `-migrate-state` and `-reconfigure`.
7. How to verify that the state is now stored in Azure Blob Storage.
8. Why migrating state does not recreate or move Azure infrastructure.

**Final result:** The Terraform state for the existing Resource Group and NSG is migrated from the Azure Linux VM's local filesystem to the Azure Blob Storage remote backend.
