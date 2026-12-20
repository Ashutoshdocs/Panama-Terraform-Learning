# Terraform Import Demo – Import Existing Azure Resource Group and VNet

## 1. Practical objective

In this practical, you will learn how to bring **existing Azure resources under Terraform management** without recreating them.

We will import two resources that already exist in Azure:

1. Azure Resource Group: `terraform-demo-rg`
2. Azure Virtual Network: `terraform-demo-vnet`

Terraform will associate those real Azure objects with the resource addresses already declared in `main.tf`:

- `azurerm_resource_group.rg`
- `azurerm_virtual_network.vnet`

> **Important:** Terraform import does not create the Azure resources. The Resource Group and VNet must already exist. Import writes their identities and attributes into Terraform state so Terraform can manage them.

## 2. Understand the import concept

Before import, Azure owns the resources, but Terraform state does not know about them.

After import, Terraform state tracks the existing resources and Terraform configuration describes the desired settings.

```text
Azure subscription
  |
  +-- terraform-demo-rg       (already exists)
        |
        +-- terraform-demo-vnet (already exists)

Terraform configuration
  main.tf
    azurerm_resource_group.rg
    azurerm_virtual_network.vnet

terraform import
  |
  +-- Reads the existing Azure objects
  +-- Associates them with the resource addresses above
  +-- Records them in terraform.tfstate
```

### Import versus create

| Operation | What it does |
|---|---|
| `terraform apply` before import | Attempts to create resources declared in configuration |
| `terraform import` | Associates an existing remote resource with a Terraform resource address |
| `terraform plan` after import | Compares configuration, state, and actual Azure settings |
| `terraform apply` after reviewing plan | Applies any proposed changes |

Do not run `terraform apply` before importing these resources for this demo. Otherwise Terraform may attempt to create resources that already exist.

## 3. Project files

| File | Purpose |
|---|---|
| `providers.tf` | Terraform version and AzureRM provider |
| `variables.tf` | Input variable declarations |
| `terraform.tfvars` | Demo values |
| `main.tf` | Resource blocks describing the existing Resource Group and VNet |
| `outputs.tf` | Displays imported resource details |
| `.gitignore` | Excludes local state and generated files from Git |

## 4. Prerequisites

- An Azure subscription.
- Azure CLI installed.
- Terraform CLI 1.5 or later.
- Permission to read the resources and manage Terraform state. For the import operation, your Azure identity must have sufficient read access to the target resources; subsequent changes require appropriate write permissions.
- The Resource Group and VNet must already exist.

Sign in:

```bash
az login
az account list --output table
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

Set the subscription environment variable for AzureRM provider v4:

### Linux / Azure Cloud Shell

```bash
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
```

### PowerShell

```powershell
$env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)
```

The AzureRM 4.x provider requires a subscription ID. This project reads it from `ARM_SUBSCRIPTION_ID`, so do not hardcode credentials in Terraform files.

## 5. Step 1 – Verify the resources already exist

Check the Resource Group:

```bash
az group show \
  --name terraform-demo-rg \
  --output table
```

Check the Virtual Network:

```bash
az network vnet show \
  --resource-group terraform-demo-rg \
  --name terraform-demo-vnet \
  --output table
```

If either command reports that the resource does not exist, stop here. Create the resources first or update the demo names to match resources that already exist.

Inspect the actual VNet address space:

```bash
az network vnet show \
  --resource-group terraform-demo-rg \
  --name terraform-demo-vnet \
  --query addressSpace.addressPrefixes \
  --output json
```

**Important configuration check:** `terraform.tfvars` currently specifies `["10.0.0.0/16"]`. Change this value to match the VNet's actual address space before planning. Also ensure the configured Resource Group location matches Azure.

## 6. Step 2 – Get Azure resource IDs

Get the Resource Group ID:

```bash
az group show \
  --name terraform-demo-rg \
  --query id \
  --output tsv
```

Get the VNet ID:

```bash
az network vnet show \
  --resource-group terraform-demo-rg \
  --name terraform-demo-vnet \
  --query id \
  --output tsv
```

The IDs look similar to:

```text
/subscriptions/<subscription-id>/resourceGroups/terraform-demo-rg
```

```text
/subscriptions/<subscription-id>/resourceGroups/terraform-demo-rg/providers/Microsoft.Network/virtualNetworks/terraform-demo-vnet
```

Use the IDs returned by your own Azure subscription. Do not copy an example subscription ID.

## 7. Step 3 – Initialize Terraform

From the project directory:

```bash
terraform init
```

Validate the configuration:

```bash
terraform validate
```

At this point, Terraform has loaded the provider and configuration. The resources are **not imported yet**.

## 8. Step 4 – Import the existing Resource Group

Run:

```bash
terraform import azurerm_resource_group.rg \
  "/subscriptions/<subscription-id>/resourceGroups/terraform-demo-rg"
```

Replace `<subscription-id>` with the real subscription ID.

PowerShell can run the same command on one line:

```powershell
terraform import azurerm_resource_group.rg "/subscriptions/<subscription-id>/resourceGroups/terraform-demo-rg"
```

Explain the command:

| Part | Meaning |
|---|---|
| `terraform import` | Import an existing remote object into Terraform state |
| `azurerm_resource_group.rg` | Terraform resource address from `main.tf` |
| Resource ID | The existing Azure Resource Group's full ID |

Expected result: Terraform reports that the import was successful and the resource is recorded in state.

## 9. Step 5 – Import the existing Virtual Network

Run:

```bash
terraform import azurerm_virtual_network.vnet \
  "/subscriptions/<subscription-id>/resourceGroups/terraform-demo-rg/providers/Microsoft.Network/virtualNetworks/terraform-demo-vnet"
```

PowerShell one-line version:

```powershell
terraform import azurerm_virtual_network.vnet "/subscriptions/<subscription-id>/resourceGroups/terraform-demo-rg/providers/Microsoft.Network/virtualNetworks/terraform-demo-vnet"
```

Explain the address:

- `azurerm_virtual_network` is the AzureRM resource type.
- `vnet` is the local Terraform name from `main.tf`.
- The final argument is the existing VNet's Azure Resource Manager ID.

## 10. Step 6 – Verify Terraform state

List tracked resources:

```bash
terraform state list
```

Expected addresses:

```text
azurerm_resource_group.rg
azurerm_virtual_network.vnet
```

Inspect the Resource Group:

```bash
terraform state show azurerm_resource_group.rg
```

Inspect the VNet:

```bash
terraform state show azurerm_virtual_network.vnet
```

Explain to students that the state file now contains Terraform's record of these existing Azure resources. Keep state secure: it can contain sensitive information.

## 11. Step 7 – Run Terraform plan

Run:

```bash
terraform plan
```

The objective is to reach a plan with no proposed changes:

```text
No changes. Your infrastructure matches the configuration.
```

If Terraform proposes updates, do not immediately apply them. Compare the planned values with the actual Azure configuration.

Common differences include:

- Resource Group location.
- VNet location.
- VNet address space.
- Other settings that may be managed by the selected provider version.

Update the Terraform configuration to reflect the intended real-world configuration, then run `terraform plan` again. Do not blindly change Azure to match an incorrect teaching example.

## 12. Step 8 – Display outputs

Run:

```bash
terraform output
```

For an individual output:

```bash
terraform output resource_group_name
terraform output vnet_name
terraform output vnet_address_space
terraform output resource_group_id
terraform output vnet_id
```

## 13. Optional – Demonstrate import blocks (Terraform 1.5+)

Terraform also supports declarative import blocks. This is an alternative to running `terraform import` separately.

**Do this as a separate demonstration after the CLI import exercise.** Do not import the same objects again into the same state.

1. Back up the state and use a separate clean working directory/state for this second exercise.
2. Add the following to a file such as `import.tf`:

```hcl
import {
  to = azurerm_resource_group.rg
  id = "/subscriptions/<subscription-id>/resourceGroups/terraform-demo-rg"
}

import {
  to = azurerm_virtual_network.vnet
  id = "/subscriptions/<subscription-id>/resourceGroups/terraform-demo-rg/providers/Microsoft.Network/virtualNetworks/terraform-demo-vnet"
}
```

3. Replace the subscription placeholder.
4. Run:

```bash
terraform init
terraform plan
terraform apply
```

Terraform plans and performs the imports through the configuration. The import blocks can remain in the configuration as a record or be removed after the import is complete.

## 14. Common errors and troubleshooting

### Error: Resource already exists

This commonly occurs when Terraform tries to create a resource that exists in Azure but is not yet in Terraform state.

**Fix:** Confirm the correct resource address and Azure resource ID, then import the existing resource. Do not delete the Azure resource merely to make the apply succeed.

### Error: Resource not found

**Possible causes:**
- Wrong subscription selected.
- Incorrect Resource Group or VNet name.
- Incorrect resource ID.
- Resource does not exist.

Check:

```bash
az account show --output table
az group list --output table
az network vnet list --output table
```

### Error: Subscription ID could not be determined

Set the environment variable again:

Linux:

```bash
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
```

PowerShell:

```powershell
$env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)
```

### Terraform plan shows changes after import

Import does not automatically rewrite your `.tf` configuration to match every setting in Azure. Review the plan and align the configuration with the intended actual settings before applying.

### Import says the address is already managed

Check:

```bash
terraform state list
```

The resource may already be in the current state. Do not import it again into the same state address.

## 15. Important teaching points

1. Terraform configuration describes the desired infrastructure.
2. Terraform state records which real resources are managed by Terraform.
3. Import connects an existing Azure resource to a Terraform resource address.
4. Import does not create, delete, or automatically generate the complete Terraform configuration.
5. The resource block must exist before using the CLI import command.
6. After import, run `terraform plan` and review every proposed change.
7. Terraform state should be stored securely; for team environments, use a remote backend such as Azure Storage.

## 16. Cleanup and safety

This is an import practical, not a resource-creation practical. Do not run `terraform destroy` as a cleanup step: the imported Resource Group and VNet are real Azure resources, and Terraform may delete them.

For a classroom demo, leave the resources in place or use a dedicated disposable subscription/resource group and explain the impact before any deletion.

## 17. Final command recap

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID>"
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"

terraform init
terraform validate

terraform import azurerm_resource_group.rg "<RESOURCE_GROUP_ID>"
terraform import azurerm_virtual_network.vnet "<VNET_ID>"

terraform state list
terraform state show azurerm_resource_group.rg
terraform state show azurerm_virtual_network.vnet

terraform plan
terraform output
```

**End result:** The existing Azure Resource Group and Virtual Network are now tracked by Terraform state and can be managed through the Terraform configuration.
