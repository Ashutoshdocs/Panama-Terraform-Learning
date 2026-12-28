# Terraform Practical - Remove a Resource from the State File

## 1. Objective

This practical teaches how to remove a resource from Terraform state without deleting the real Azure resource.

You will learn:

- What Terraform state tracks.
- The difference between `terraform state rm` and `terraform destroy`.
- How to remove one resource from state.
- What happens when a resource remains in `.tf` configuration after state removal.
- How to stop managing a resource safely by removing it from configuration as well.
- How to import the same existing resource again.
- How to use a `removed` block as a configuration-driven alternative.

## 2. Important concept

Terraform maintains a mapping between resource addresses in configuration/state and real infrastructure objects.

`terraform state rm` removes the mapping from the Terraform state. It does **not** delete the real Azure resource.

| Command/action | State mapping | Real Azure resource |
|---|---|---|
| `terraform state rm ADDRESS` | Removed | Remains |
| `terraform destroy -target=ADDRESS` | Removed after destroy | Deleted |
| Remove block from `.tf` only | Still in state initially | Remains until next plan/apply decision |
| `removed` block with `destroy = false` | Removed on apply | Remains |

**Teaching sentence:** `state rm` means "Terraform, stop tracking this object in this state file." It does not mean "delete this object from Azure."

## 3. Prerequisites

- Azure subscription
- Azure CLI
- Terraform 1.5+
- Permission to create a Resource Group, VNet, and subnet

Sign in:

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
terraform version
```

Copy the example variables file:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Update the subscription ID in `terraform.tfvars`.

## 4. Step 1 - Initialize and deploy the lab

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

Enter `yes`.

The project creates:

- Resource Group
- Virtual Network
- Subnet

Verify in Azure:

```bash
az group show -n rg-terraform-state-rm-demo -o table
az network vnet show -g rg-terraform-state-rm-demo -n vnet-state-rm-demo -o table
```

## 5. Step 2 - Inspect Terraform state

List the tracked resources:

```bash
terraform state list
```

Expected addresses:

```text
azurerm_resource_group.demo
azurerm_subnet.demo
azurerm_virtual_network.demo
```

Inspect one resource:

```bash
terraform state show azurerm_virtual_network.demo
```

Back up the current state before the exercise:

```bash
terraform state pull > state-before-rm.json
```

Protect this file. State can contain sensitive values.

## 6. Step 3 - Remove only the VNet from Terraform state

Run:

```bash
terraform state rm azurerm_virtual_network.demo
```

Expected result: Terraform reports that the resource instance was removed from state.

Check again:

```bash
terraform state list
```

The VNet address should no longer appear. The Resource Group and subnet addresses remain in state.

Now check Azure:

```bash
az network vnet show \
  --resource-group rg-terraform-state-rm-demo \
  --name vnet-state-rm-demo \
  --query "{name:name,id:id,addressSpace:addressSpace.addressPrefixes}" \
  --output json
```

The VNet still exists in Azure. `terraform state rm` did not delete it.

## 7. Step 4 - Important: configuration still declares the VNet

At this stage, `main.tf` still contains:

```hcl
resource "azurerm_virtual_network" "demo" {
  name                = "vnet-state-rm-demo"
  address_space       = ["10.50.0.0/16"]
  location            = azurerm_resource_group.demo.location
  resource_group_name = azurerm_resource_group.demo.name
}
```

But the VNet is no longer in state.

Run:

```bash
terraform plan
```

Terraform sees a resource declared in configuration but absent from state. It may propose creating a new VNet with that configuration. Since the original VNet still exists, applying this plan may fail with an Azure name conflict or risk unintended changes.

**Do not apply this plan.** This is the key teaching moment: removing a resource from state alone does not remove its resource declaration from configuration.

## 8. Step 5 - Stop managing the VNet safely

If your intention is to let another team or process manage the existing VNet, remove the VNet resource block from `main.tf`.

Also, the subnet in this lab references the VNet using:

```hcl
virtual_network_name = azurerm_virtual_network.demo.name
```

Change that to a literal name or a variable because the VNet resource block is no longer in this configuration:

```hcl
resource "azurerm_subnet" "demo" {
  name                 = "snet-state-rm-demo"
  resource_group_name  = azurerm_resource_group.demo.name
  virtual_network_name = "vnet-state-rm-demo"
  address_prefixes     = ["10.50.1.0/24"]
}
```

Then run:

```bash
terraform fmt
terraform validate
terraform plan
```

The plan should not attempt to recreate the VNet. The subnet remains tracked by Terraform and refers to the existing VNet by name.

Only proceed if the plan is safe and shows no unexpected subnet replacement or changes:

```bash
terraform apply
```

## 9. Alternative - Use a `removed` block (Terraform 1.7+)

For a configuration-driven workflow, Terraform supports a `removed` block. This is an alternative to manually running `terraform state rm`.

First, restore the VNet resource to the configuration if you removed it in Step 5, then add this block:

```hcl
removed {
  from = azurerm_virtual_network.demo

  lifecycle {
    destroy = false
  }
}
```

Run:

```bash
terraform plan
```

Review that Terraform plans to forget the resource without destroying it. Then:

```bash
terraform apply
```

After apply, the VNet remains in Azure but Terraform no longer manages it through this state.

Remove the old `resource "azurerm_virtual_network" "demo"` block after the removal has been applied, and update any references to it in the remaining configuration. Run `terraform plan` again and ensure it does not propose recreating the VNet.

Do not use both `terraform state rm` and the `removed` block for the same state removal operation.

## 10. Step 6 - Import the VNet again (optional)

To demonstrate that the existing VNet can be brought back under Terraform management, ensure the VNet resource block exists in configuration and run:

```bash
terraform import \
  azurerm_virtual_network.demo \
  "/subscriptions/<SUBSCRIPTION_ID>/resourceGroups/rg-terraform-state-rm-demo/providers/Microsoft.Network/virtualNetworks/vnet-state-rm-demo"
```

Use the actual subscription ID.

Verify:

```bash
terraform state list
terraform state show azurerm_virtual_network.demo
terraform plan
```

A no-change plan is the desired result after the configuration matches the real VNet.

## 11. Compare `state rm`, `destroy`, and `removed`

| Method | Removes from state | Deletes Azure resource | Typical use |
|---|---:|---:|---|
| `terraform state rm` | Yes | No | Imperative state operation |
| `terraform destroy -target=...` | Yes | Yes | Delete a specific managed resource (use with care) |
| `removed` block + `destroy = false` | Yes, on apply | No | Reviewable, configuration-driven handoff |

## 12. Common use cases

- A resource is being transferred to another Terraform state.
- A resource will be managed by another team or tool.
- You accidentally imported a resource into the wrong state.
- You want Terraform to stop managing a resource while leaving it in Azure.
- You are splitting a large Terraform state into smaller states.

If transferring a resource between states, coordinate the source and destination carefully. Back up both states, remove the resource from the source state, and import it into the destination state. Avoid a period where two states both manage the same remote object.

## 13. Cleanup

This lab created a Resource Group, VNet, and subnet. If you want to remove all lab infrastructure, make sure all three resources are managed in the current state first. If you removed the VNet from state, import it again before cleanup, or delete the resource group manually after confirming it contains only disposable lab resources.

If all resources are back under Terraform management:

```bash
terraform destroy
```

Review the destroy plan and confirm only the lab resources will be deleted.

Verify:

```bash
az group exists --name rg-terraform-state-rm-demo
```

## 14. Classroom demonstration flow

1. Deploy the lab with `terraform apply`.
2. Show `terraform state list`.
3. Run `terraform state rm azurerm_virtual_network.demo`.
4. Show that the VNet still exists in Azure.
5. Run `terraform plan` while the resource block remains in configuration.
6. Explain why Terraform proposes to create it again.
7. Remove the VNet resource block and update the subnet reference.
8. Run `terraform plan` again and discuss the result.
9. Demonstrate the `removed` block as the alternative.
10. Optionally import the VNet back into state.

## Key takeaway

`terraform state rm` removes Terraform's tracking record, not the real infrastructure. Always consider both the state file and the `.tf` configuration, and inspect the next plan before applying.
