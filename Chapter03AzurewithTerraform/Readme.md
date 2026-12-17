# Azure Virtual Network with Terraform

Creates a resource group and a virtual network (VNet) in Azure, in the Central India region.

## What gets created

```text
Azure subscription
└── Resource group: rg-demo  (Central India)
    └── Virtual network: demo-vnet
          Address space: 10.0.0.0/16
          Tag: Environment = Dev
```

| Terraform resource | Azure name | Purpose |
|---|---|---|
| `azurerm_resource_group.rg` | `rg-demo` | Container that holds related Azure resources |
| `azurerm_virtual_network.vnet` | `demo-vnet` | Private network for resources such as virtual machines |

The VNet has no subnets yet, so you can't connect a virtual machine to it until you add one. See [Next step](#next-step-add-a-subnet).

## Prerequisites

| Requirement | Check |
|---|---|
| [Terraform](https://developer.hashicorp.com/terraform/install) | `terraform version` |
| [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) | `az version` |
| An Azure subscription where you can create resource groups, such as with the Contributor role | `az account show` |

## Deploy

Save the Terraform code as `main.tf` and run these commands in the same folder.

**1. Sign in and check the subscription.** Terraform uses the Azure CLI's default subscription.

```bash
az login
az account show --output table
```

If it is the wrong one, switch:

```bash
az account set --subscription "<subscription-id>"
```

**2. Download the Azure provider.**

```bash
terraform init
```

**3. Check the code and preview the changes.** The plan should say `2 to add, 0 to change, 0 to destroy`.

```bash
terraform validate
terraform plan
```

**4. Create the resources.** Type `yes` when asked.

```bash
terraform apply
```

## Verify

```bash
az network vnet show --resource-group rg-demo --name demo-vnet --output table
```

You can also open **Resource groups > rg-demo** in the [Azure portal](https://portal.azure.com).

## How the code works

### Provider version

```hcl
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "4.78.0"
    }
  }
}
```

Tells Terraform to download the `azurerm` provider, the plugin that talks to Azure. The version is exact, so everyone gets the same one.

### Provider settings

```hcl
provider "azurerm" {
  features {}
}
```

Configures the provider. The `features` block is required even when it is empty. Empty means "use the default behaviour".

### Resource group

```hcl
resource "azurerm_resource_group" "rg" {
  name     = "rg-demo"
  location = "Central India"
}
```

- `azurerm_resource_group` is the resource type.
- `rg` is the name used only inside Terraform.
- `rg-demo` is the name you see in Azure.

### Virtual network

```hcl
resource "azurerm_virtual_network" "vnet" {
  name                = "demo-vnet"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  address_space = ["10.0.0.0/16"]

  tags = {
    Environment = "Dev"
  }
}
```

- **References:** `location` and `resource_group_name` are read from the resource group. This also tells Terraform to create the resource group first, so `depends_on` is not needed.
- **Address space:** `10.0.0.0/16` covers `10.0.0.0` to `10.0.255.255`, which is 65,536 private addresses. It is a list, so a VNet can have more than one range.
- **Tags:** labels for searching, grouping and cost reports.

## Changing it later

| Change | What Terraform does |
|---|---|
| Tags | Updates the VNet in place |
| Address space | Updates the VNet in place. Azure rejects it if an existing subnet falls outside the new range |
| VNet name | **Deletes and recreates** the VNet |
| Resource group name or location | **Deletes and recreates** both resources |

Read the plan before typing `yes`. `must be replaced` means the resource will be deleted first.

## Next step: add a subnet

Subnets divide the VNet into smaller ranges. Add this to `main.tf` and run `terraform apply` again:

```hcl
resource "azurerm_subnet" "app" {
  name                 = "app-subnet"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}
```

A `/24` has 256 addresses. Azure reserves 5 in every subnet, which leaves 251 to use.

## Clean up

```bash
terraform destroy
```

This deletes both resources. If someone added other resources to `rg-demo` outside Terraform, the provider stops and reports an error instead of deleting them.

## Troubleshooting

| Problem | What to do |
|---|---|
| `subscription ID could not be determined` | Run `az login`, or set the `ARM_SUBSCRIPTION_ID` environment variable |
| `AuthorizationFailed` | Your account lacks permission on the subscription. Ask its administrator for access |
| Error about registering resource providers | Your account can't register them. Add `resource_provider_registrations = "none"` to the `provider` block |
| `a resource with the ID ... already exists` | `rg-demo` already exists. Use another name, or bring it under Terraform with `terraform import` |

## Files to commit

Commit `main.tf`, `README.md` and `.terraform.lock.hcl`. Do not commit `.terraform/` or `terraform.tfstate`, because state files can contain sensitive data.
