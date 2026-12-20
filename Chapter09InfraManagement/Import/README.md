# Terraform Import Practicals - Azure VMs (3 Scenarios)

This project contains three independent labs showing how to bring existing Azure resources under Terraform management.

## Lab overview

| Lab | Starting situation | Import objective |
|---|---|---|
| 01 - VM only | An Azure VM and its supporting resources already exist | Import only the VM resource into Terraform state |
| 02 - VM and all components | A complete VM environment already exists | Import the VM, NIC, VNet, subnet, NSG, public IP, and OS disk as separate Terraform resources |
| 03 - Public IP added manually | Terraform already manages a VM and NIC; someone attaches an existing Public IP out of band | Import the Public IP resource and update Terraform configuration to manage the NIC association |

**Important:** Terraform import does not create Azure resources. It associates an existing remote object with a Terraform resource address in state. A matching resource configuration is still required, and you must review `terraform plan` before applying.

## Prerequisites

- Azure subscription and permissions to read and manage the resources.
- Azure CLI and Terraform installed.
- Terraform 1.5+ recommended for import blocks and generated configuration.
- AzureRM provider 4.x.
- Sign in and select the correct subscription:

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
terraform version
```

Use the same subscription in the Terraform provider and Azure CLI. The examples use Bash syntax. In PowerShell, replace shell variable assignments and command substitutions with equivalent PowerShell syntax.

## Important import concepts

- **Azure resource ID:** The full ARM ID, not the resource name.
- **Terraform address:** The address where Terraform will manage the resource, such as `azurerm_linux_virtual_machine.vm`.
- **State:** The mapping between Terraform addresses and real Azure objects.
- **Import:** Adds the mapping to state; it does not automatically write a complete, correct `.tf` configuration.
- **Plan:** Confirms whether the configuration matches the imported object.

For each lab, first copy the example tfvars file:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit the subscription ID and resource names/IDs to match your environment. Do not commit `terraform.tfvars`, state files, or saved plan files.

---

# Lab 01 - Import only the Virtual Machine

## Objective

Import only the Azure VM into Terraform state. The VM's NIC, VNet, subnet, NSG, Public IP, and disks remain existing Azure resources but are not imported as separate Terraform resources in this lab.

This is useful when you want Terraform to manage the VM resource itself, while other infrastructure is managed elsewhere or is intentionally outside this Terraform configuration.

## Step 1 - Identify the existing VM

```bash
az vm list -d --output table
```

Set the VM details in `01-vm-only/terraform.tfvars`.

Get the VM resource ID:

```bash
az vm show \
  --resource-group "<RESOURCE_GROUP>" \
  --name "<VM_NAME>" \
  --query id \
  --output tsv
```

## Step 2 - Generate an initial configuration from the existing VM

Move into the lab:

```bash
cd 01-vm-only
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your subscription ID, resource group, and VM name.

Initialize the provider:

```bash
terraform init
```

Generate configuration using an import block:

```bash
terraform plan -generate-config-out=generated.tf
```

The generated configuration is a starting point. Inspect it carefully, remove provider-computed/read-only attributes if necessary, and keep the resource address `azurerm_linux_virtual_machine.vm`. The AzureRM provider may generate a Linux or Windows VM configuration depending on the VM discovered. If it generates a Windows VM, use the corresponding `azurerm_windows_virtual_machine` resource type and matching import address instead.

Review the generated file and validate:

```bash
terraform fmt
terraform validate
```

## Step 3 - Import the VM

The import block in `import.tf` targets:

```hcl
azurerm_linux_virtual_machine.vm
```

If your VM is Windows, change the target to `azurerm_windows_virtual_machine.vm` and use that resource type in the generated configuration.

Run:

```bash
terraform plan
terraform apply
```

The import block causes Terraform to import the existing VM as part of the apply. Review the plan: it should show an import action, not an attempt to replace or recreate the VM.

## Step 4 - Verify state and configuration

```bash
terraform state list
terraform state show azurerm_linux_virtual_machine.vm
terraform plan
```

Expected state address:

```text
azurerm_linux_virtual_machine.vm
```

The final plan should ideally report no changes. If it proposes changes, inspect differences such as image references, admin settings, patch configuration, boot diagnostics, identity, tags, and disk settings. Do not apply a plan that would unexpectedly replace or modify a production VM.

## What does "VM only" mean?

The VM resource configuration contains references to supporting resource IDs, such as the NIC ID. Importing only the VM does **not** import the NIC, VNet, subnet, NSG, Public IP, or managed disks as separately managed Terraform resources. Those resources can remain unmanaged by this Terraform state.

---

# Lab 02 - Import the VM and all supporting components

## Objective

Import the existing VM environment as individual Terraform resources:

1. Virtual Network
2. Subnet
3. Network Security Group
4. Public IP
5. Network Interface
6. Managed OS Disk
7. Virtual Machine

The example is designed for a Linux VM with one NIC, one subnet, one NSG, one Public IP, and one managed OS disk. Adapt it if your VM has multiple NICs, data disks, multiple IP configurations, availability sets, load balancers, or other dependencies.

## Step 1 - Discover resource IDs

Set your resource group and VM name:

```bash
RG="<RESOURCE_GROUP>"
VM="<VM_NAME>"
```

VM ID:

```bash
az vm show -g "$RG" -n "$VM" --query id -o tsv
```

NIC ID(s):

```bash
az vm show -g "$RG" -n "$VM" --query "networkProfile.networkInterfaces[].id" -o tsv
```

OS disk ID:

```bash
az vm show -g "$RG" -n "$VM" --query "storageProfile.osDisk.managedDisk.id" -o tsv
```

After identifying the NIC name, get its subnet, NSG, and Public IP IDs:

```bash
NIC="<NIC_NAME>"

az network nic show -g "$RG" -n "$NIC" \
  --query "{id:id,subnet:ipConfigurations[0].subnet.id,publicIp:ipConfigurations[0].publicIPAddress.id,nsg:networkSecurityGroup.id}" \
  -o json
```

Use the subnet ID to identify the VNet and subnet names:

```bash
az network vnet subnet list -g "$RG" --vnet-name "<VNET_NAME>" -o table
```

Get the full resource IDs:

```bash
az network vnet show -g "$RG" -n "<VNET_NAME>" --query id -o tsv
az network vnet subnet show -g "$RG" --vnet-name "<VNET_NAME>" -n "<SUBNET_NAME>" --query id -o tsv
az network nsg show -g "$RG" -n "<NSG_NAME>" --query id -o tsv
az network public-ip show -g "$RG" -n "<PUBLIC_IP_NAME>" --query id -o tsv
az network nic show -g "$RG" -n "$NIC" --query id -o tsv
az disk show -g "$RG" -n "<OS_DISK_NAME>" --query id -o tsv
```

Record every full ID. Do not assume the VM, NIC, disk, or networking resources all have the same name.

## Step 2 - Configure import IDs

Move into the lab:

```bash
cd 02-vm-all-components
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and paste the full ARM IDs for all seven resources. The example uses variables in `import.tf`, so the IDs can be entered without hardcoding them in the HCL.

## Step 3 - Generate Terraform configuration

```bash
terraform init
terraform plan -generate-config-out=generated.tf
```

Terraform uses the import blocks to read the existing objects and generate starting resource configuration.

Inspect `generated.tf`. This is a starting point, not a guarantee of a perfect production-ready configuration. In particular:

- Check the VM resource type: Linux or Windows.
- Check the NIC IP configuration and Public IP reference.
- Check the subnet-to-VNet relationship.
- Check the NSG association: it may be on the NIC, subnet, or both.
- Check OS disk caching, storage account type, encryption, and disk settings.
- Check tags and location.
- Check whether additional data disks or NICs exist.

For a Windows VM, change the VM resource type and import target accordingly. For multiple NICs, data disks, or IP configurations, add a resource block and import block for every object you intend to manage.

## Step 4 - Import all components

After reviewing the generated configuration:

```bash
terraform fmt
terraform validate
terraform plan
terraform apply
```

The plan should show imports for all configured resource addresses. It should not propose creating duplicate infrastructure.

## Step 5 - Verify each resource

```bash
terraform state list
```

Expected addresses in the example:

```text
azurerm_linux_virtual_machine.vm
azurerm_network_interface.nic
azurerm_network_security_group.nsg
azurerm_public_ip.pip
azurerm_subnet.subnet
azurerm_virtual_network.vnet
azurerm_managed_disk.osdisk
```

Inspect important objects:

```bash
terraform state show azurerm_linux_virtual_machine.vm
terraform state show azurerm_network_interface.nic
terraform state show azurerm_public_ip.pip
terraform state show azurerm_managed_disk.osdisk
```

Finally:

```bash
terraform plan
```

Aim for a no-change plan before treating the import as complete.

## Dependency and ownership note

Importing each object separately gives Terraform separate ownership of each object. A VM references a NIC; a NIC references a subnet and may reference a Public IP and NSG; the VM references its managed OS disk. Make sure the generated HCL expresses those relationships correctly.

Do not create a second standalone OS disk if the VM already owns a managed OS disk. The OS disk is imported as `azurerm_managed_disk.osdisk` only when you intend to manage that disk resource separately and the provider/resource model supports the configuration for your VM. If the provider reports the OS disk as an attribute of the VM and a separate disk resource configuration would conflict, omit the separate OS disk import and manage it through the VM resource. Validate this carefully for the provider version and disk type in use.

---

# Lab 03 - Terraform-created VM, then a Public IP is attached manually

## Objective

This is a drift-and-import scenario:

1. Terraform already manages a VM and its NIC.
2. Someone creates a new Azure Public IP and attaches it to the VM's NIC through Azure Portal or CLI.
3. Terraform does not yet manage the Public IP as a resource.
4. Import the existing Public IP into Terraform state.
5. Update Terraform configuration so the NIC references the imported Public IP.
6. Verify that Terraform understands the relationship and does not try to create a duplicate Public IP.

**Important concept:** The Public IP is an Azure resource and can be imported as `azurerm_public_ip`. The attachment itself is represented by the NIC's IP configuration (`public_ip_address_id`). There is not a separate `azurerm_public_ip_association` resource for a NIC IP configuration in this pattern.

## Step 1 - Confirm Terraform already manages the VM and NIC

From the original Terraform project that created the VM:

```bash
terraform state list
terraform state show azurerm_linux_virtual_machine.vm
terraform state show azurerm_network_interface.nic
```

The resource addresses in your existing project may be different. Use your real addresses, including module paths if applicable.

Back up state before changing ownership/configuration:

```bash
terraform state pull > state-before-public-ip-import.json
```

Do not edit the state JSON manually.

## Step 2 - Create and attach a Public IP outside Terraform

Create a Standard Static Public IP using Azure CLI (choose a unique name):

```bash
az network public-ip create \
  --resource-group "<RESOURCE_GROUP>" \
  --name "pip-manual-import-demo" \
  --sku Standard \
  --allocation-method Static
```

Find your NIC and IP configuration:

```bash
az network nic show \
  --resource-group "<RESOURCE_GROUP>" \
  --name "<NIC_NAME>" \
  --query "{id:id,ipConfigurations:ipConfigurations[].{name:name,publicIp:publicIPAddress.id,subnet:subnet.id}}" \
  --output json
```

Attach the new Public IP to the existing NIC IP configuration. Use the actual IP configuration name from the command above (commonly `ipconfig1`):

```bash
az network nic ip-config update \
  --resource-group "<RESOURCE_GROUP>" \
  --nic-name "<NIC_NAME>" \
  --name "<IP_CONFIG_NAME>" \
  --public-ip-address "pip-manual-import-demo"
```

Verify the attachment:

```bash
az network nic show \
  --resource-group "<RESOURCE_GROUP>" \
  --name "<NIC_NAME>" \
  --query "ipConfigurations[].{name:name,publicIp:publicIPAddress.id}" \
  --output json
```

This is the out-of-band change. Your Terraform configuration has not yet been updated.

## Step 3 - Find the Public IP resource ID

```bash
az network public-ip show \
  --resource-group "<RESOURCE_GROUP>" \
  --name "pip-manual-import-demo" \
  --query id \
  --output tsv
```

Copy the full ARM resource ID.

## Step 4 - Add the Public IP resource to Terraform configuration

In the existing Terraform project, add a resource block. Match the actual properties returned by Azure:

```hcl
resource "azurerm_public_ip" "vm_pip" {
  name                = "pip-manual-import-demo"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  allocation_method   = "Static"
  sku                 = "Standard"

  # Add the actual tags and any other required settings
  # to match the existing Public IP.
}
```

If the resource group is not managed by this same Terraform state, use the appropriate existing resource reference or a variable for its name and location. Do not add a duplicate resource group.

## Step 5 - Import the Public IP

Use the matching resource address:

```bash
terraform import azurerm_public_ip.vm_pip "<FULL_PUBLIC_IP_RESOURCE_ID>"
```

For example, the ID has this shape:

```text
/subscriptions/<subscription-id>/resourceGroups/<resource-group>/providers/Microsoft.Network/publicIPAddresses/pip-manual-import-demo
```

The example is a shape only; use the exact ID returned by Azure CLI.

Verify:

```bash
terraform state show azurerm_public_ip.vm_pip
terraform state list
```

## Step 6 - Update the NIC configuration to reference the imported Public IP

In the existing `azurerm_network_interface.nic` resource, update the relevant IP configuration:

```hcl
resource "azurerm_network_interface" "nic" {
  # Keep your existing name, resource group, location and other settings.

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.vm_pip.id
  }
}
```

Do not replace your entire existing NIC block with this abbreviated example. Preserve all current NIC settings and IP configurations, and add `public_ip_address_id` to the correct IP configuration.

If your NIC or Public IP resources are inside modules, use the correct module resource addresses and pass the Public IP ID into the module as an input.

## Step 7 - Plan and verify

```bash
terraform fmt
terraform validate
terraform plan
```

Because the Public IP is already attached in Azure and the NIC configuration now references the imported Public IP, the plan should ideally show no changes. If it proposes changes, inspect the NIC IP configuration, SKU, allocation method, zones, tags, domain name label, idle timeout, and other properties before applying.

If the plan proposes a NIC update even though the IP is attached, check that the correct NIC and IP configuration were imported/read and that the HCL matches Azure. Do not apply blindly.

After a no-change plan:

```bash
terraform state list
terraform state show azurerm_public_ip.vm_pip
terraform state show azurerm_network_interface.nic
```

Verify from Azure:

```bash
az network nic show -g "<RESOURCE_GROUP>" -n "<NIC_NAME>" \
  --query "ipConfigurations[].{name:name,publicIp:publicIPAddress.id}" -o json
```

## Teaching explanation

Before the manual action:

- Terraform manages the VM and NIC.
- NIC has no Public IP reference in Terraform configuration.
- No Public IP resource is in Terraform state.

After the manual action:

- Azure has a Public IP resource.
- Azure NIC points to that Public IP.
- Terraform configuration and state do not yet fully represent the new setup.

After importing and updating configuration:

- `azurerm_public_ip.vm_pip` manages the existing Public IP.
- `azurerm_network_interface.nic` references `azurerm_public_ip.vm_pip.id`.
- The Terraform state and configuration describe the actual Azure relationship.

Importing the Public IP alone does not automatically edit the NIC's Terraform configuration. You must express the relationship in HCL.

---

## Troubleshooting and safety checklist

- Confirm the Azure CLI subscription and Terraform provider subscription are the same.
- Confirm every import ID is the full ARM resource ID.
- Confirm the target Terraform address matches the resource type and configuration.
- Do not import the same Azure object into two Terraform addresses or two independent states.
- Do not run `terraform apply` if the plan proposes VM replacement or unexpected NIC changes.
- Check whether the VM is Linux or Windows before choosing the VM resource type.
- Check whether the VM has multiple NICs, data disks, or IP configurations.
- Use a state backup before large imports or refactors.
- Use a remote backend with locking for team environments; do not share a local state file between operators.
- Protect state and plan files because they can contain sensitive information.

## Cleanup

These labs are intended for importing existing infrastructure, so cleanup is deliberately not automated. Do not run `terraform destroy` unless you have confirmed that the Terraform state contains only resources you intend to delete.

For a classroom environment, use disposable resources and delete them manually after the exercise, or remove the lab state/configuration without destroying the imported infrastructure if ownership is being handed back to another team.
