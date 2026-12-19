# Terraform Explicit Dependency Demo (Azure)

This demo shows how to tell Terraform the **order of resource creation yourself**, using an *explicit dependency* (`depends_on`).

## What it creates

| Resource | Name (from `terraform.tfvars`) |
|---|---|
| Resource Group | `rg-explicit-demo` |
| Storage Account (Standard, LRS) | `storageexplicit12345` |

Region: **Central India**

## How the explicit dependency works

In `main.tf`, the storage account takes its resource group name and location from **variables**, not from the resource group resource:

```hcl
resource "azurerm_storage_account" "storage" {
  name                = var.storage_account_name
  resource_group_name = var.resource_group_name   # <-- variable, not a reference
  location            = var.location              # <-- variable, not a reference
  ...

  depends_on = [
    azurerm_resource_group.rg                     # <-- explicit dependency
  ]
}
```

Because nothing in the storage account refers to `azurerm_resource_group.rg`, Terraform **can't see** that the two are related. Without help, it would try to create both at the same time, and the storage account would fail because its resource group doesn't exist yet.

`depends_on` fills that gap. It tells Terraform to:

- **Create**: Resource Group first, then Storage Account
- **Destroy**: Storage Account first, then Resource Group

## Explicit vs implicit

| | Implicit | Explicit |
|---|---|---|
| How | Reference another resource's attribute, e.g. `azurerm_resource_group.rg.name` | Add `depends_on = [azurerm_resource_group.rg]` |
| Terraform sees the link from | The reference itself | The `depends_on` list |
| When to use | Almost always: it's the preferred way | Only when there's a hidden relationship Terraform can't see from references |

> **Good practice:** In real code, referencing `azurerm_resource_group.rg.name` (implicit) is cleaner. Keep `depends_on` for cases with no attribute to reference, such as waiting for a role assignment or a policy to take effect before another resource is created.

### Try it: remove `depends_on`

To see why it matters, comment out the `depends_on` block, run `terraform destroy` (if already applied), then `terraform apply` again. Terraform will create both resources in parallel and the storage account will likely fail with a `ResourceGroupNotFound` error.

## Project structure

```
explicit-demo/
├── main.tf            # Resource group + storage account with depends_on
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

Storage account names must be **globally unique** across Azure, 3–24 characters, **lowercase letters and numbers only**. If `storageexplicit12345` is taken, change it in `terraform.tfvars`.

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

You'll see an edge from `azurerm_storage_account.storage` to `azurerm_resource_group.rg`, created by `depends_on`.

### 6. Clean up

```bash
terraform destroy    # type 'yes' to confirm
```

The storage account is destroyed **first**, then the resource group: the reverse of creation order.

## Troubleshooting

| Error | Fix |
|---|---|
| `subscription ID could not be determined` | Set `ARM_SUBSCRIPTION_ID` or `subscription_id` (step 2) |
| `ResourceGroupNotFound` | Check the `depends_on` block is present in `main.tf` |
| `StorageAccountAlreadyTaken` | Pick a different `storage_account_name` |
| `AccountNameInvalid` | Use only lowercase letters and digits, 3–24 characters |
| `AuthorizationFailed` | Run `az login` and check you have Contributor rights on the subscription |
