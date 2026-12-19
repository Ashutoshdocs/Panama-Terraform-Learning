# Terraform Implicit Dependency Demo (Azure)

This demo shows how Terraform works out the **order of resource creation on its own**, using an *implicit dependency*, without any `depends_on`.

## What it creates

| Resource | Name (from `terraform.tfvars`) |
|---|---|
| Resource Group | `rg-implicit-demo` |
| Storage Account (Standard, LRS) | `storageimplicit12345` |

Region: **Central India**

## How the implicit dependency works

In `main.tf`, the storage account refers to attributes of the resource group:

```hcl
resource "azurerm_storage_account" "storage" {
  name                = var.storage_account_name
  resource_group_name = azurerm_resource_group.rg.name      # <-- reference
  location            = azurerm_resource_group.rg.location  # <-- reference
  ...
}
```

Because `azurerm_storage_account.storage` uses `azurerm_resource_group.rg.name` and `.location`, Terraform knows the storage account **depends on** the resource group. So it will:

- **Create**: Resource Group first, then Storage Account
- **Destroy**: Storage Account first, then Resource Group

No `depends_on` is needed. Terraform reads the reference and builds the dependency graph itself.

> **Implicit vs explicit:** An *implicit* dependency comes from one resource referencing another's attribute. An *explicit* dependency uses `depends_on = [...]` and is only needed when there's a hidden relationship Terraform can't see from references.

## Project structure

```
implicit-demo/
├── main.tf            # Resource group + storage account (the dependency lives here)
├── provider.tf        # azurerm provider, version ~> 4.0
├── variables.tf       # Input variable declarations
├── terraform.tfvars   # Values for the variables
└── README.md
```

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) 1.x
- [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli)
- An Azure subscription

## Running the demo

### 1. Log in to Azure

```bash
az login
az account show --query id -o tsv   # note your subscription ID
```

### 2. Set the subscription ID

The azurerm provider **v4.x requires a subscription ID**. Either export it:

```bash
# Linux / macOS
export ARM_SUBSCRIPTION_ID="<your-subscription-id>"

# Windows PowerShell
$env:ARM_SUBSCRIPTION_ID="<your-subscription-id>"
```

or add it to the provider block in `provider.tf`:

```hcl
provider "azurerm" {
  features {}
  subscription_id = "<your-subscription-id>"
}
```

### 3. Make the storage account name unique

Storage account names must be **globally unique** across Azure, 3–24 characters, **lowercase letters and numbers only**. If `storageimplicit12345` is taken, change it in `terraform.tfvars`.

### 4. Initialise, plan and apply

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply      # type 'yes' to confirm
```

Watch the apply output: the resource group finishes **before** the storage account starts.

```
azurerm_resource_group.rg: Creating...
azurerm_resource_group.rg: Creation complete after 2s
azurerm_storage_account.storage: Creating...
azurerm_storage_account.storage: Creation complete after 25s
```

### 5. See the dependency graph (optional)

```bash
terraform graph
```

To render it as an image (needs [Graphviz](https://graphviz.org/download/)):

```bash
terraform graph | dot -Tpng > graph.png
```

You'll see an edge from `azurerm_storage_account.storage` to `azurerm_resource_group.rg`.

### 6. Clean up

```bash
terraform destroy    # type 'yes' to confirm
```

The storage account is destroyed **first**, then the resource group: the reverse of creation order.

## Troubleshooting

| Error | Fix |
|---|---|
| `subscription ID could not be determined` | Set `ARM_SUBSCRIPTION_ID` or `subscription_id` (step 2) |
| `StorageAccountAlreadyTaken` | Pick a different `storage_account_name` |
| `AccountNameInvalid` | Use only lowercase letters and digits, 3–24 characters |
| `AuthorizationFailed` | Run `az login` and check you have Contributor rights on the subscription |
