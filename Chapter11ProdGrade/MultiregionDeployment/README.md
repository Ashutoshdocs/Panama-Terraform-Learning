# Terraform Azure Multi-Region Deployment Practical

## 1. Objective

This practical teaches how to deploy Azure infrastructure in multiple Azure regions using one Terraform configuration.

Terraform will deploy the same reusable network module three times:

| Region key | Azure region | Resource group | VNet CIDR | Subnet CIDR |
|---|---|---|---|---|
| `centralindia` | Central India | `rg-demo-centralindia` | `10.10.0.0/16` | `10.10.1.0/24` |
| `eastus` | East US | `rg-demo-eastus` | `10.20.0.0/16` | `10.20.1.0/24` |
| `westeurope` | West Europe | `rg-demo-westeurope` | `10.30.0.0/16` | `10.30.1.0/24` |

Each region gets:
- One Resource Group
- One Virtual Network
- One Subnet

This is an infrastructure deployment exercise. It does **not** create VNet peering, VPN connectivity, load balancing, or application failover between regions.

## 2. Architecture

```text
                    Terraform (one root configuration)
                                |
                       module "regional_network"
                           for_each = regions
                                |
             +------------------+------------------+
             |                  |                  |
        Central India         East US          West Europe
             |                  |                  |
        Resource Group      Resource Group     Resource Group
             |                  |                  |
        VNet 10.10/16       VNet 10.20/16      VNet 10.30/16
             |                  |                  |
        Subnet /24          Subnet /24         Subnet /24
```

The three VNets are independent. Non-overlapping address ranges make future connectivity easier, but no network connectivity is created by this lab.

## 3. Project structure

```text
terraform-azure-multi-region-deployment-practical/
|
+-- versions.tf
+-- providers.tf
+-- variables.tf
+-- main.tf
+-- outputs.tf
+-- terraform.tfvars.example
+-- modules/
    +-- regional-network/
        +-- main.tf
        +-- variables.tf
        +-- outputs.tf
```

The `modules/regional-network` folder contains the reusable network module. The root `main.tf` calls that module once per entry in the `regions` map.

## 4. Prerequisites

Install:
- Terraform CLI 1.6 or later
- Azure CLI
- An Azure subscription
- Permission to create Resource Groups, VNets and Subnets

Check:

```powershell
terraform version
az version
```

Login and select the subscription:

```powershell
az login
az account list --output table
az account set --subscription "<SUBSCRIPTION-ID>"
az account show --output table
```

Copy the subscription ID for the Terraform variables file.

## 5. Understand the key concept: one provider, multiple locations

A common misconception is that multiple Azure regions always require multiple provider aliases.

For this lab, all regions are in the **same Azure subscription**, so one AzureRM provider configuration is sufficient:

```hcl
provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}
```

The region is selected at the resource level:

```hcl
resource "azurerm_resource_group" "rg" {
  name     = "rg-demo-centralindia"
  location = "Central India"
}
```

The same provider can manage resources in Central India, East US and West Europe. Provider aliases are generally used when you need separate provider configurations, such as different subscriptions, tenants, credentials, or cloud environments—not simply because the resources are in different regions.

## 6. Understand module reuse and for_each

The root module contains:

```hcl
module "regional_network" {
  for_each = var.regions

  source = "./modules/regional-network"

  environment   = var.environment
  region_key    = each.key
  location      = each.value.location
  address_space = each.value.address_space
  subnet_prefix = each.value.subnet_prefix
}
```

Explanation:

- `source` points to the reusable child module.
- `for_each` iterates over the region map.
- `each.key` is the short region key, such as `centralindia`.
- `each.value.location` supplies the Azure region.
- The same module code creates a resource group, VNet and subnet for every region entry.

This avoids copying and maintaining three separate sets of nearly identical resource blocks.

## 7. Configure the practical

Open the extracted project directory:

```powershell
cd .\terraform-azure-multi-region-deployment-practical
```

Copy the example variables file:

```powershell
Copy-Item .\terraform.tfvars.example .\terraform.tfvars
```

Edit `terraform.tfvars`:

```hcl
subscription_id = "YOUR-AZURE-SUBSCRIPTION-ID"
environment     = "demo"
```

The default region map is already in `variables.tf`. You can keep it for the first run.

## 8. Deploy

Initialize:

```powershell
terraform init
```

Format and validate:

```powershell
terraform fmt -recursive
terraform validate
```

Review the plan:

```powershell
terraform plan
```

You should see resources for all three regions. Review names, locations and CIDR ranges.

Apply:

```powershell
terraform apply
```

Type `yes` when prompted.

For a disposable teaching lab, you may use:

```powershell
terraform apply -auto-approve
```

## 9. Verify the deployment

Show Terraform outputs:

```powershell
terraform output
```

The `regional_deployments` output groups each region's resource group, VNet, subnet and address ranges.

Verify Resource Groups:

```powershell
az group list --query "[?starts_with(name, 'rg-demo-')].{Name:name,Location:location}" --output table
```

Verify VNets:

```powershell
az network vnet list --query "[?starts_with(name, 'vnet-demo-')].{Name:name,Location:location,ResourceGroup:resourceGroup}" --output table
```

Verify a specific VNet:

```powershell
az network vnet show `
  --resource-group "rg-demo-centralindia" `
  --name "vnet-demo-centralindia" `
  --output table
```

Repeat for `rg-demo-eastus` and `rg-demo-westeurope`.

## 10. Classroom demonstrations

### Demo A – Add a fourth region

Add another entry under `regions` in `variables.tf`:

```hcl
southeastasia = {
  location      = "Southeast Asia"
  address_space = ["10.40.0.0/16"]
  subnet_prefix = "10.40.1.0/24"
}
```

Then run:

```powershell
terraform fmt -recursive
terraform plan
```

Terraform should propose one more regional deployment by reusing the same module.

Before applying, check that the region is available for the required resource types in your subscription and that the address range does not overlap.

### Demo B – Change only one region's CIDR

Change the East US VNet address space:

```hcl
address_space = ["10.21.0.0/16"]
subnet_prefix = "10.21.1.0/24"
```

Run:

```powershell
terraform plan
```

Discuss which regional module instance is affected. Changing a VNet address space or subnet prefix may cause an in-place update or replacement depending on the resource/provider behavior and current configuration. Always inspect the actual plan.

### Demo C – Use a different environment name

Change:

```hcl
environment = "demo"
```

to:

```hcl
environment = "dev"
```

The resource names change. Terraform may propose creating new resources and removing old ones because names are part of the resource configuration. Do not apply unless you intend to replace the lab deployment.

### Demo D – Understand state addresses

Run:

```powershell
terraform state list
```

You should see module addresses similar to:

```text
module.regional_network["centralindia"].azurerm_resource_group.rg
module.regional_network["centralindia"].azurerm_virtual_network.vnet
module.regional_network["centralindia"].azurerm_subnet.subnet
module.regional_network["eastus"].azurerm_resource_group.rg
module.regional_network["eastus"].azurerm_virtual_network.vnet
module.regional_network["eastus"].azurerm_subnet.subnet
module.regional_network["westeurope"].azurerm_resource_group.rg
module.regional_network["westeurope"].azurerm_virtual_network.vnet
module.regional_network["westeurope"].azurerm_subnet.subnet
```

Explain that `for_each` keys become part of the Terraform resource addresses.

## 11. Troubleshooting

### Location not available

Not every Azure subscription has capacity or access to every service in every region. Confirm that the selected region is available for your subscription and required resource types. If necessary, change the location value in the region map.

### AuthorizationFailed

The signed-in identity needs permission to create resource groups, virtual networks and subnets at the selected scope.

### Address prefix errors

Check:
- The subnet prefix is contained within the VNet address space.
- The CIDR is valid.
- The VNet address spaces do not overlap if you plan to connect them later.

### Resource naming conflict

Azure resource names may need to be unique within a scope. Change the `environment` value or the naming convention if a name is already in use.

## 12. Cleanup

Destroy all resources:

```powershell
terraform destroy
```

Review the plan and type `yes`.

For a disposable lab:

```powershell
terraform destroy -auto-approve
```

Verify that the three resource groups are removed from Azure Portal or with Azure CLI.

## 13. Important architecture note: multi-region is not automatically high availability

This lab deploys network foundations in multiple regions. It does not automatically provide:
- Application replication
- Database replication
- Traffic distribution
- Regional failover
- Disaster recovery
- Cross-region private connectivity

Those capabilities require additional architecture and services, such as Azure Front Door or Traffic Manager, replicated application deployments, data replication, and appropriate network connectivity.

## 14. Learning outcomes

After this practical, students should be able to explain:

1. How one Terraform provider can deploy resources in multiple Azure regions.
2. Why region is a resource-level property.
3. How reusable Terraform modules reduce duplicated code.
4. How `for_each` deploys the same module multiple times.
5. How to add another region by changing input data.
6. How Terraform state addresses represent module instances.
7. Why multi-region resource deployment alone does not equal high availability or disaster recovery.
