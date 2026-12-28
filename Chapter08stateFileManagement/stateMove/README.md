# Terraform State Move Demo – Root Resource to Child Module

## 1. Objective

This practical demonstrates `terraform state mv` by moving the Terraform state address of an existing Azure Resource Group from the root module into a child module.

**The Azure Resource Group is not moved, deleted, or recreated.** Only its address in Terraform state changes.

The supplied ZIP is based on your uploaded project and retains:

- Resource Group name: `RG-StateMove-Demo3`
- Azure region: `Central India`
- Initial Terraform address: `azurerm_resource_group.rg`
- Destination Terraform address: `module.resource_group.azurerm_resource_group.rg`

## 2. What does terraform state mv do?

Initially, the resource is declared directly in the root module:

```hcl
resource "azurerm_resource_group" "rg" {
  name     = "RG-StateMove-Demo3"
  location = "Central India"
}
```

Terraform tracks it at:

```text
azurerm_resource_group.rg
```

Later, we refactor the configuration into a child module:

```hcl
module "resource_group" {
  source = "./modules/rg"
}
```

The resource is then declared inside `modules/rg/main.tf`, and its new Terraform address becomes:

```text
module.resource_group.azurerm_resource_group.rg
```

We use:

```bash
terraform state mv \
  azurerm_resource_group.rg \
  module.resource_group.azurerm_resource_group.rg
```

This tells Terraform that the same real Azure object is now represented by a different address in the configuration.

## 3. Architecture

```text
PHASE 1 – BEFORE
Root module
└── azurerm_resource_group.rg
       |
       v
Terraform state tracks:
azurerm_resource_group.rg


             terraform state mv
                     |
                     v


PHASE 2 – AFTER
Root module
└── module.resource_group
       └── azurerm_resource_group.rg

Terraform state tracks:
module.resource_group.azurerm_resource_group.rg
```

**Important distinction:** `terraform state mv` does not move an Azure resource between Resource Groups or regions. It moves the resource's address within Terraform state.

## 4. Project structure

```text
terraform-state-mv-demo/
├── provider.tf
├── main.tf
├── outputs.tf
├── phase2-main.tf.example
└── modules/
    └── rg/
        ├── main.tf
        └── outputs.tf
```

- `main.tf`: Phase 1 root resource configuration.
- `phase2-main.tf.example`: Module configuration to use in Phase 2.
- `modules/rg/main.tf`: Resource declaration inside the child module.
- `modules/rg/outputs.tf`: Outputs exported by the child module.
- `provider.tf`: AzureRM provider configuration.

## 5. Prerequisites

- Terraform CLI 1.5 or later.
- Azure CLI installed.
- Azure subscription.
- Permission to create and manage Resource Groups.
- A dedicated demo environment.

Check tools:

```bash
terraform version
az version
```

Sign in:

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

AzureRM provider 4.x requires the subscription ID. In Linux or Git Bash:

```bash
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
```

In PowerShell:

```powershell
$env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)
```

## 6. Step 1 – Start with the root resource

Extract the ZIP and open the project directory in your terminal.

Review `main.tf`. In Phase 1 it contains:

```hcl
resource "azurerm_resource_group" "rg" {
  name     = "RG-StateMove-Demo3"
  location = "Central India"
}
```

The module block is not enabled yet.

Initialize:

```bash
terraform init
```

Format and validate:

```bash
terraform fmt -recursive
terraform validate
```

## 7. Step 2 – Create the Resource Group and local state

Run:

```bash
terraform plan
```

Review the plan. If this is a dedicated new demo Resource Group and the name is not already in use in the selected subscription, create it:

```bash
terraform apply
```

Confirm the resource address:

```bash
terraform state list
```

Expected:

```text
azurerm_resource_group.rg
```

Inspect the state entry:

```bash
terraform state show azurerm_resource_group.rg
```

The Resource Group now exists in Azure and is tracked by the local Terraform state.

If the Resource Group already exists but is not in state, do not apply a create plan. Import it first:

```bash
RG_ID=$(az group show \
  --name RG-StateMove-Demo3 \
  --query id -o tsv)

terraform import azurerm_resource_group.rg "$RG_ID"
```

Then verify the state before proceeding.

## 8. Step 3 – Back up the state

Before changing the resource address, make a backup:

```bash
cp terraform.tfstate terraform.tfstate.before-state-mv.backup
```

Confirm:

```bash
ls -lh terraform.tfstate*
```

Treat the state and backup as sensitive. Do not commit them to Git.

## 9. Step 4 – Refactor the configuration into a module

Now change the root configuration.

Open `main.tf` and remove/comment out the original root resource block:

```hcl
resource "azurerm_resource_group" "rg" {
  name     = "RG-StateMove-Demo3"
  location = "Central India"
}
```

Replace it with the module call:

```hcl
module "resource_group" {
  source = "./modules/rg"
}
```

The child module already contains the resource declaration in:

```text
modules/rg/main.tf
```

It declares the same Resource Group with the same name and location.

**Do not run `terraform apply` at this point.** The state still has the old address, while the configuration now expects the new module address. First move the state address.

## 10. Step 5 – Initialize the module

Run:

```bash
terraform init
```

Terraform will load the local child module. The AzureRM provider configuration in the root module is inherited by the child module.

Validate:

```bash
terraform validate
```

## 11. Step 6 – Run terraform state mv

Run this exact command from the project root directory:

```bash
terraform state mv \
  azurerm_resource_group.rg \
  module.resource_group.azurerm_resource_group.rg
```

Windows PowerShell or Command Prompt: use one line:

```powershell
terraform state mv azurerm_resource_group.rg module.resource_group.azurerm_resource_group.rg
```

Explain each part:

| Part | Meaning |
|---|---|
| `terraform state mv` | Moves a resource address in Terraform state |
| `azurerm_resource_group.rg` | Old address in the root module |
| `module.resource_group.azurerm_resource_group.rg` | New address inside the child module |

Expected output indicates that the resource instance was moved.

## 12. Step 7 – Verify the new state address

Run:

```bash
terraform state list
```

Expected:

```text
module.resource_group.azurerm_resource_group.rg
```

The old address should no longer appear.

Inspect the new address:

```bash
terraform state show module.resource_group.azurerm_resource_group.rg
```

This confirms that the existing Resource Group is now tracked at the module address.

## 13. Step 8 – Run Terraform plan

Run:

```bash
terraform plan
```

Expected:

```text
No changes. Your infrastructure matches the configuration.
```

This is the most important proof of the practical:

- The Resource Group was not recreated.
- The Resource Group was not deleted.
- The Resource Group was not moved in Azure.
- Only the Terraform state address changed.

If Terraform proposes destroy/create actions, stop and inspect the addresses and configuration. Do not apply until the mismatch is resolved.

## 14. Step 9 – Enable root outputs (optional)

After the module is enabled, uncomment the outputs in root `outputs.tf`:

```hcl
output "resource_group_name" {
  value = module.resource_group.name
}

output "resource_group_id" {
  value = module.resource_group.id
}

output "resource_group_location" {
  value = module.resource_group.location
}
```

Run:

```bash
terraform fmt
terraform validate
terraform plan
terraform output
```

## 15. Rollback demonstration

If you want to demonstrate moving the state address back, first change root `main.tf` back to the original root resource block and remove the module call.

Then run:

```bash
terraform state mv \
  module.resource_group.azurerm_resource_group.rg \
  azurerm_resource_group.rg
```

Verify:

```bash
terraform state list
terraform plan
```

The plan should show no infrastructure changes if the configuration and state are correctly restored.

Do not run both the root resource and module declaration for the same Azure Resource Group at the same time.

## 16. Common mistakes

### Error: Invalid source address

Check the old address:

```bash
terraform state list
```

Use the exact address shown by Terraform.

### Error: Invalid destination address

Confirm the module block exists in root `main.tf`:

```hcl
module "resource_group" {
  source = "./modules/rg"
}
```

Then run:

```bash
terraform init
```

### Terraform plan wants to destroy and recreate the Resource Group

Possible causes:

- The state move was not performed.
- The destination address is incorrect.
- The resource name or location differs between old and new configurations.
- The old resource block remains enabled alongside the module.

Do not apply until the plan is understood.

### State lock error

Another Terraform process may be operating on the same state. Wait for it to finish. Do not force-unlock an active operation.

### Wrong state file or workspace

Confirm you are in the intended working directory and workspace:

```bash
pwd
terraform workspace show
terraform state list
```

## 17. Safety notes

- `terraform state mv` changes Terraform state; it does not change the Azure resource itself.
- Back up state before moving addresses.
- Use the correct source and destination addresses.
- Do not run `terraform apply` between refactoring the configuration and moving the state address.
- Do not manually edit the state JSON.
- If using a remote backend, run the command against the correct backend and workspace. Terraform will use the backend's locking mechanism where supported.
- Avoid running two state-changing operations concurrently.

## 18. Final command recap

```bash
# Phase 1 – Root resource
terraform init
terraform validate
terraform plan
terraform apply

# Inspect old address
terraform state list
terraform state show azurerm_resource_group.rg

# Back up state
cp terraform.tfstate terraform.tfstate.before-state-mv.backup

# Edit main.tf: replace root resource with module call
# Initialize module
terraform init
terraform validate

# Move state address
terraform state mv \
  azurerm_resource_group.rg \
  module.resource_group.azurerm_resource_group.rg

# Verify new address
terraform state list
terraform state show module.resource_group.azurerm_resource_group.rg

# Verify no infrastructure changes
terraform plan
```

## 19. Expected learning outcome

Students should be able to explain:

1. What a Terraform resource address is.
2. What a root module and child module are.
3. Why state addresses change when refactoring a configuration.
4. How `terraform state mv` works.
5. Why a state backup is important.
6. How to verify the new address with `terraform state list`.
7. Why a successful no-change plan proves the refactor was completed without recreating the Azure resource.

**Final result:** The existing Azure Resource Group `RG-StateMove-Demo3` is managed through the `resource_group` child module, and its Terraform state address has changed from `azurerm_resource_group.rg` to `module.resource_group.azurerm_resource_group.rg`.
