# Terraform – Deploy to Multiple Azure Subscriptions Using Provider Aliases

## 1. Practical objective

This practical is based on the uploaded Terraform configuration. It demonstrates how one Terraform configuration can manage resources in **two different Azure subscriptions** by defining multiple AzureRM provider configurations with aliases.

The deployment creates:

| Subscription | Provider alias | Region | Resources |
|---|---|---|---|
| Subscription 1 | `azurerm.mysub` | Central US | Resource Group + VNet |
| Subscription 2 | `azurerm.mysecondsub` | East US | Resource Group + VNet |

The virtual networks use different address spaces:

- Subscription 1: `10.10.0.0/16`
- Subscription 2: `10.20.0.0/16`

This is a provider-alias demonstration. It does **not** create VNet peering or connect the two networks.

## 2. Architecture

```text
                    One Terraform Configuration
                              |
                    providers.tf / aliases
                       /             \
                      /               \
        azurerm.mysub                 azurerm.mysecondsub
        Subscription 1               Subscription 2
        Service Principal 1           Service Principal 2
              |                             |
        Resource Group                 Resource Group
        rg-mysub                        rg-mysecondsub
              |                             |
        VNet: vnet-mysub                VNet: vnet-mysecondsub
        10.10.0.0/16                    10.20.0.0/16
        Region: Central US              Region: East US
```

Terraform maintains both provider configurations in the same root module and uses the `provider` meta-argument on each resource to select the target subscription.

## 3. Project files

| File | Purpose |
|---|---|
| `versions.tf` | Terraform and AzureRM provider version requirements |
| `providers.tf` | Two aliased AzureRM provider configurations |
| `variables.tf` | Credentials and subscription variables |
| `terraform.tfvars.example` | Example values for both subscriptions |
| `main.tf` | Resource groups and VNets in both subscriptions |
| `outputs.tf` | Outputs grouped by subscription |
| `.gitignore` | Prevents state and secret tfvars files from being committed |

## 4. Prerequisites

You need:

1. Access to two Azure subscriptions.
2. Permission to create resource groups and virtual networks in both subscriptions.
3. Two service principals, each authorized to deploy to its target subscription.
4. Terraform CLI 1.6 or later.
5. Azure CLI for checking subscriptions and service-principal access.

Check tools:

```powershell
terraform version
az version
```

### Important: subscriptions and tenants

The two subscriptions may be:
- In the same Microsoft Entra tenant, or
- In different Microsoft Entra tenants.

If they are in different tenants, each service principal must be created in and authenticated against the tenant that owns or has access to the corresponding subscription.

The service principal used for Subscription 1 must have suitable RBAC permissions on Subscription 1. The service principal used for Subscription 2 must have suitable permissions on Subscription 2. A common lab assignment is Contributor at the individual subscription scope, subject to your organization's policy.

## 5. Understand provider aliases

A normal Terraform configuration often has one default provider:

```hcl
provider "azurerm" {
  features {}
}
```

This practical declares two configurations of the same provider:

```hcl
provider "azurerm" {
  alias           = "mysub"
  subscription_id = var.sub1_subscription_id
  tenant_id       = var.sub1_tenant_id
  client_id       = var.sub1_client_id
  client_secret   = var.sub1_client_secret

  features {}
}

provider "azurerm" {
  alias           = "mysecondsub"
  subscription_id = var.sub2_subscription_id
  tenant_id       = var.sub2_tenant_id
  client_id       = var.sub2_client_id
  client_secret   = var.sub2_client_secret

  features {}
}
```

### What does `alias` mean?

`alias` gives a provider configuration a name so the same provider can be configured more than once.

- `azurerm.mysub` means the first aliased provider configuration.
- `azurerm.mysecondsub` means the second aliased provider configuration.

### How does a resource select a subscription?

```hcl
resource "azurerm_resource_group" "rg1" {
  provider = azurerm.mysub

  name     = "rg-mysub"
  location = "Central US"
}
```

The `provider` argument selects the first provider alias. Therefore, this resource is deployed using Subscription 1's credentials and subscription ID.

For Subscription 2:

```hcl
resource "azurerm_resource_group" "rg2" {
  provider = azurerm.mysecondsub

  name     = "rg-mysecondsub"
  location = "East US"
}
```

The explicit provider selection is the key concept of this lab.

## 6. Create service principals

Create or obtain one service principal for each subscription. Your organization may already provide application registrations and secrets; use those if available.

A lab administrator can create a service principal and assign it Contributor at the subscription scope using Azure CLI.

First identify the subscription IDs:

```powershell
az account list --output table
```

For Subscription 1:

```powershell
az ad sp create-for-rbac `
  --name "terraform-sub1-sp" `
  --role Contributor `
  --scopes "/subscriptions/<SUBSCRIPTION-1-ID>"
```

For Subscription 2:

```powershell
az ad sp create-for-rbac `
  --name "terraform-sub2-sp" `
  --role Contributor `
  --scopes "/subscriptions/<SUBSCRIPTION-2-ID>"
```

The command returns values including:
- `appId` – service principal client ID
- `password` – client secret
- `tenant` – tenant ID

Record the output securely. The secret is sensitive and should not be placed in a shared document or source repository.

If the subscriptions belong to different tenants, run the service-principal creation in the appropriate tenant context and ensure the principal has access to the intended subscription.

## 7. Configure Terraform variables

Copy the example file:

```powershell
Copy-Item .\terraform.tfvars.example .\terraform.tfvars
```

Edit `terraform.tfvars` and populate all eight values:

```hcl
sub1_subscription_id = "SUBSCRIPTION-1-ID"
sub1_tenant_id       = "TENANT-1-ID"
sub1_client_id       = "SERVICE-PRINCIPAL-1-CLIENT-ID"
sub1_client_secret   = "SERVICE-PRINCIPAL-1-CLIENT-SECRET"

sub2_subscription_id = "SUBSCRIPTION-2-ID"
sub2_tenant_id       = "TENANT-2-ID"
sub2_client_id       = "SERVICE-PRINCIPAL-2-CLIENT-ID"
sub2_client_secret   = "SERVICE-PRINCIPAL-2-CLIENT-SECRET"
```

Do not leave the empty values from the original uploaded file. Terraform will not be able to authenticate with blank credentials.

### Security note

The client secrets are marked `sensitive` in Terraform variables, which suppresses normal CLI display. This does not make it safe to commit `terraform.tfvars` or expose Terraform state and logs. Keep the file out of Git, restrict access to the working directory, and use a secure secret-management approach for team/CI environments. Rotate any secret that has been exposed.

## 8. Validate access before deployment

You can test each service principal independently.

Example for Subscription 1:

```powershell
az login --service-principal `
  --username "<SUB1-CLIENT-ID>" `
  --password "<SUB1-CLIENT-SECRET>" `
  --tenant "<SUB1-TENANT-ID>"

az account set --subscription "<SUB1-SUBSCRIPTION-ID>"
az account show --output table
```

Repeat with the second service principal and its tenant/subscription values.

These commands change the active Azure CLI login context. The Terraform provider aliases, however, use the credentials configured in their respective provider blocks and do not depend on the currently selected Azure CLI subscription.

## 9. Run Terraform

From the project directory:

```powershell
terraform init
terraform fmt -recursive
terraform validate
terraform plan
```

Review the plan carefully. Confirm that the resources are associated with the intended provider aliases and regions.

Deploy:

```powershell
terraform apply
```

Type `yes` when prompted.

For a disposable lab only, you can use:

```powershell
terraform apply -auto-approve
```

Terraform will authenticate independently through each provider alias and create resources in both subscriptions.

## 10. Verify deployment

Show outputs:

```powershell
terraform output
```

Check Subscription 1 in Azure CLI:

```powershell
az login --service-principal `
  --username "<SUB1-CLIENT-ID>" `
  --password "<SUB1-CLIENT-SECRET>" `
  --tenant "<SUB1-TENANT-ID>"

az account set --subscription "<SUB1-SUBSCRIPTION-ID>"
az group show --name "rg-mysub" --output table
az network vnet show `
  --resource-group "rg-mysub" `
  --name "vnet-mysub" `
  --output table
```

Check Subscription 2:

```powershell
az login --service-principal `
  --username "<SUB2-CLIENT-ID>" `
  --password "<SUB2-CLIENT-SECRET>" `
  --tenant "<SUB2-TENANT-ID>"

az account set --subscription "<SUB2-SUBSCRIPTION-ID>"
az group show --name "rg-mysecondsub" --output table
az network vnet show `
  --resource-group "rg-mysecondsub" `
  --name "vnet-mysecondsub" `
  --output table
```

You can also verify each resource group and VNet in the Azure Portal by switching to the corresponding subscription.

## 11. Terraform state verification

List resources:

```powershell
terraform state list
```

Expected addresses include:

```text
azurerm_resource_group.rg1
azurerm_virtual_network.vnet1
azurerm_resource_group.rg2
azurerm_virtual_network.vnet2
```

Provider aliases are part of the resource configuration and Terraform state records the provider association needed to manage each object.

## 12. Classroom demonstrations

### Demo A – Same Terraform code, two subscriptions

Point out that there is only one Terraform root configuration, but two provider aliases. Terraform can manage both targets in one plan/apply operation.

### Demo B – Provider alias selection

Temporarily change:

```hcl
provider = azurerm.mysub
```

to:

```hcl
provider = azurerm.mysecondsub
```

on a resource, then inspect `terraform plan`. Do not apply unless you intentionally want to move/recreate the resource in the other subscription. Explain that provider selection is explicit and can affect resource replacement and management.

Restore the correct alias afterward.

### Demo C – Different tenants

Explain that each provider alias has its own tenant ID and service-principal credentials. This lets one root module authenticate to subscriptions in different tenants, provided the principals have the necessary permissions.

### Demo D – Add a third subscription

To extend the lab:
1. Add four variables for Subscription 3.
2. Add a third provider configuration with `alias = "thirdsub"`.
3. Add resources with `provider = azurerm.thirdsub`.
4. Add outputs for the third subscription.

This demonstrates that provider aliases can scale to multiple provider configurations, although large multi-subscription environments may benefit from separate root modules and deployment pipelines for clearer isolation.

## 13. Troubleshooting

### Authentication failed

Check:
- Correct subscription ID, tenant ID, client ID, and client secret.
- Secret has not expired.
- Service principal exists in the specified tenant.
- The principal has access to the target subscription.

### AuthorizationFailed

Authentication succeeded, but the principal may lack the required Azure RBAC role or scope. Assign appropriate permissions to the correct service principal on the correct subscription.

### Resource deployed to the wrong subscription

Inspect the resource's `provider` argument and the subscription ID in the matching provider alias. Do not assume the active Azure CLI subscription controls aliased provider configurations.

### Provider registration or resource-provider error

The subscription may need the relevant Azure resource provider registered, or the identity may lack permission to register it. Ask the subscription administrator to verify provider registration and permissions.

### Empty variable values

Ensure `terraform.tfvars` has all eight values filled and is in the root project directory.

## 14. Cleanup

Destroy the resources while the same credentials and provider aliases remain configured:

```powershell
terraform destroy
```

Review the destroy plan. It should remove both resource groups and the VNets they contain.

For a disposable lab:

```powershell
terraform destroy -auto-approve
```

Verify both subscriptions in Azure Portal or Azure CLI to confirm that the resource groups are gone.

Do not remove or change provider aliases/credentials from the configuration before destroying resources; Terraform needs the provider configurations to manage and delete the objects it created.

## 15. Important design and security notes

- This example uses service-principal client secrets for teaching. Prefer workload identity federation or managed identity where supported, especially in CI/CD.
- Do not commit `terraform.tfvars`, secrets, or state files.
- Keep the same backend/state for the resources managed by this configuration. Protect remote state with access controls, encryption, and locking.
- Provider aliases select authentication and target subscription; they do not establish network connectivity between VNets.
- The two VNets have non-overlapping CIDRs, but no peering is configured.
- For production, consider separating subscription deployments into independently governed state files and pipelines when isolation, ownership, or blast-radius control is important.

## 16. Learning outcomes

By the end of the practical, students should be able to explain:

1. Why multiple provider configurations are needed.
2. What a provider alias is.
3. How `provider = azurerm.alias_name` selects a subscription.
4. How separate service principals authenticate to separate subscriptions.
5. How one Terraform plan can manage resources in multiple subscriptions.
6. How to verify and destroy resources in both subscriptions.
