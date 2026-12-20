# Azure Linux VM using Terraform and Azure Key Vault

## 1. What this practical builds

This practical creates a Linux VM in an **existing Azure Resource Group**. It retrieves the VM administrator username and password from an **existing Azure Key Vault**.

Terraform creates:

- Virtual Network
- Subnet
- Public IP
- Network Security Group
- SSH inbound security rule
- Network Interface
- NIC-to-NSG association
- Ubuntu 22.04 Linux Virtual Machine

Terraform reads (but does not create):

- Existing Resource Group
- Existing Key Vault
- Key Vault secret `vm-admin-user`
- Key Vault secret `vm-admin-password`

The VM uses a Standard_B2s size, a Standard static Public IP, and a Standard_LRS OS disk.

## 2. Understand the architecture

```text
Existing Azure Resource Group: RG-KeyVault
|
+-- Existing Key Vault: kvterraformdemo1234
|   +-- Secret: vm-admin-user
|   +-- Secret: vm-admin-password
|
+-- Terraform creates:
    +-- VNet: Lab-VNET
    |   +-- Subnet: Lab-Subnet
    +-- Public IP: vm-pip
    +-- NSG: vm-nsg
    |   +-- AllowSSH (TCP/22 from your public IP/CIDR)
    +-- NIC: vm-nic
    |   +-- Subnet association
    |   +-- Public IP association
    |   +-- NSG association
    +-- Linux VM: linux-vm01
        +-- Ubuntu Server 22.04
        +-- Credentials read from Key Vault
```

## 3. Very important - what must be done before running Terraform?

Do not start with `terraform init` until these prerequisites are completed. The Resource Group, Key Vault, and two secrets must already exist.

### Prerequisite 1 - Install tools

Install:

- Terraform 1.7 or later
- Azure CLI
- A terminal (Azure Cloud Shell, Linux VM, or local terminal)

Check versions:

```bash
terraform version
az version
```

### Prerequisite 2 - Sign in to Azure

```bash
az login
az account list --output table
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

Make sure the selected subscription is the one containing the existing Resource Group and Key Vault.

The provider in this project uses `var.subscription_id`, so set the same subscription ID in `terraform.tfvars`.

### Prerequisite 3 - Confirm the Resource Group already exists

This project uses a Terraform **data source** to look up the Resource Group. It does not create it.

```bash
az group show --name RG-KeyVault --output table
```

If it does not exist, create it before continuing:

```bash
az group create \
  --name RG-KeyVault \
  --location centralindia
```

If you use a different Resource Group name, update `terraform.tfvars`.

### Prerequisite 4 - Confirm the Key Vault already exists

The Key Vault must exist in the Resource Group specified in `terraform.tfvars`.

```bash
az keyvault show \
  --name kvterraformdemo1234 \
  --resource-group RG-KeyVault \
  --output table
```

Key Vault names are globally unique in Azure. If you use a different vault, update `keyvault_name`.

### Prerequisite 5 - Create the two secrets before Terraform runs

The configuration expects these exact secret names:

- `vm-admin-user`
- `vm-admin-password`

Create them in the existing Key Vault.

Example:

```bash
az keyvault secret set \
  --vault-name kvterraformdemo1234 \
  --name vm-admin-user \
  --value "azureadmin"

az keyvault secret set \
  --vault-name kvterraformdemo1234 \
  --name vm-admin-password \
  --value "<A-STRONG-VM-PASSWORD>"
```

Replace the example password with a strong password that satisfies Azure Linux VM requirements and your organization's password policy. Do not put the password in Terraform files, command history, Git, or screenshots. For a classroom environment, use a disposable credential and rotate/delete it after the exercise.

Confirm that the secret names exist (this displays metadata, not secret values):

```bash
az keyvault secret list \
  --vault-name kvterraformdemo1234 \
  --query "[].{name:name,enabled:attributes.enabled}" \
  --output table
```

### Prerequisite 6 - Give your Terraform identity permission to read Key Vault secrets

Terraform authenticates as the identity used by Azure CLI (or another configured Azure identity). That identity needs permission to read secret values.

For a Key Vault using Azure RBAC, assign **Key Vault Secrets User** at the vault scope to the identity running Terraform. An administrator can do this in Azure Portal:

1. Open the Key Vault.
2. Select **Access control (IAM)**.
3. Select **Add role assignment**.
4. Choose **Key Vault Secrets User**.
5. Select the user/service principal/managed identity that runs Terraform.
6. Review and assign.

For a Key Vault using the legacy access-policy model, the identity needs the **Get** secret permission (and List if required by your workflow). Do not mix the two permission models; check the vault's configured permission model.

Also ensure the identity has Azure permissions to create networking and compute resources in the target Resource Group (for example, appropriate Contributor permissions). Role assignments may take a few minutes to propagate.

### Prerequisite 7 - Confirm Key Vault networking permits access

If the Key Vault has firewall rules, private endpoint-only access, or selected-network restrictions, the machine running Terraform must be able to reach the vault endpoint and be allowed by its network configuration.

A successful `az login` alone does not guarantee Key Vault data-plane access.

### Prerequisite 8 - Set your SSH source IP

The NSG allows TCP port 22 only from the CIDR configured in `ssh_source_address_prefix`.

Find your current public IPv4 address using a trusted IP-check service, then enter it as `/32`, for example:

```text
203.0.113.25/32
```

The address above is documentation-only; replace it with your real public IP. If you connect through a corporate VPN or NAT, use the egress IP seen by Azure.

Do not use `*` for SSH in a real environment. If your public IP changes, update the variable and apply the reviewed plan.

### Prerequisite 9 - Check VM size quota and regional availability

This practical uses `Standard_B2s` in Central India. Confirm that the size is available for your subscription and that you have quota.

```bash
az vm list-skus \
  --location centralindia \
  --size Standard_B2s \
  --all \
  --output table
```

If the SKU is unavailable or quota is insufficient, change the VM size in `vm.tf` to a size available to your subscription.

### Prerequisite 10 - Prepare the Terraform variables file

Copy the example:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and enter:

- Correct subscription ID
- Existing Resource Group name
- Existing Key Vault name
- Region
- Unique names for the VNet, subnet, and VM
- Your SSH source IP/CIDR

Example:

```hcl
subscription_id           = "YOUR-SUBSCRIPTION-ID"
resource_group_name       = "RG-KeyVault"
location                  = "Central India"
keyvault_name             = "kvterraformdemo1234"
vnet_name                 = "Lab-VNET"
subnet_name               = "Lab-Subnet"
vm_name                   = "linux-vm01"
ssh_source_address_prefix = "YOUR_PUBLIC_IP/32"
```

Do not use the uploaded file's original name `terraform(9).tfvars`. Terraform auto-loads `terraform.tfvars` (or `*.auto.tfvars`), so rename it to exactly `terraform.tfvars`.

## 4. Review the Terraform files

| File | Purpose |
|---|---|
| `providers.tf` | Terraform version, AzureRM provider, subscription |
| `variables.tf` | Input variables |
| `terraform.tfvars.example` | Example values; copy to `terraform.tfvars` |
| `data.tf` | Looks up existing Resource Group, Key Vault, and secrets |
| `network.tf` | Creates VNet, subnet, Public IP, NSG, rule, NIC and association |
| `vm.tf` | Creates Ubuntu Linux VM using Key Vault credentials |
| `outputs.tf` | Displays Public IP and sensitive credential outputs |
| `.gitignore` | Excludes state, local variables and plan files |

### Data source versus resource

This is an important teaching concept:

```hcl
data "azurerm_resource_group" "rg" {
  name = var.resource_group_name
}
```

The `data` block looks up an existing Resource Group. It does not create one.

```hcl
data "azurerm_key_vault_secret" "password" {
  name         = "vm-admin-password"
  key_vault_id = data.azurerm_key_vault.kv.id
}
```

This reads an existing secret from Key Vault. It does not create or update the secret.

By contrast:

```hcl
resource "azurerm_linux_virtual_machine" "vm" {
  # ...
}
```

A `resource` block tells Terraform to manage the lifecycle of the VM.

## 5. Run Terraform - only after completing the prerequisites

From the project directory:

```bash
terraform init
terraform fmt
terraform validate
terraform plan
```

Review the plan carefully. It should propose creating the VNet, subnet, Public IP, NSG, SSH rule, NIC, NIC association, and Linux VM. It should not propose creating the existing Resource Group or Key Vault because those are data sources.

If the plan is correct:

```bash
terraform apply
```

Type `yes` when prompted.

## 6. Verify deployment

Check Terraform outputs:

```bash
terraform output
terraform output public_ip
```

The username and password outputs are marked sensitive. To explicitly reveal a sensitive output, Terraform requires an explicit command such as:

```bash
terraform output -raw username
terraform output -raw password
```

Avoid displaying the password in shared terminals, recordings, screenshots, or logs. You can also connect using the username and password stored in your approved secret manager workflow without printing them.

Check the VM:

```bash
az vm show \
  --resource-group RG-KeyVault \
  --name linux-vm01 \
  --show-details \
  --output table
```

Check the Public IP:

```bash
az network public-ip show \
  --resource-group RG-KeyVault \
  --name vm-pip \
  --query ipAddress \
  --output tsv
```

Check the NSG rule:

```bash
az network nsg rule list \
  --resource-group RG-KeyVault \
  --nsg-name vm-nsg \
  --output table
```

Connect to the VM:

```bash
ssh azureadmin@<PUBLIC_IP>
```

Use the actual username from your Key Vault secret. If password authentication is enabled, SSH will prompt for the password. Ensure your client IP matches the NSG source CIDR.

## 7. Important security notes for teaching

1. **Terraform state can contain secrets.** Marking an output `sensitive = true` hides it in normal CLI output; it does not encrypt or remove the value from state. Protect local state or use a secured remote backend with restricted access and encryption.
2. **Password-based SSH is used here for demonstration.** For production, prefer SSH public-key authentication or a stronger identity-based access approach.
3. **Restrict SSH.** The NSG rule in this project uses the configured source CIDR. Avoid opening port 22 to the whole internet.
4. **Key Vault permissions are data-plane permissions.** Resource Group Contributor alone does not necessarily grant permission to read secret values.
5. **Secret retrieval is not secret-free state.** Terraform data source values can be stored in state. Treat state backups, plan files, and output logs as sensitive.
6. **Public IP and VM incur costs.** Review the VM size, disk, and Public IP pricing for your subscription and region before applying.

## 8. Troubleshooting

### Resource Group not found

Check subscription and spelling:

```bash
az account show --output table
az group show -n RG-KeyVault
```

### Key Vault not found

Confirm the vault name and Resource Group. Key Vault names are globally unique.

### Forbidden / permission denied reading secret

Check whether the Key Vault uses Azure RBAC or access policies. Grant the Terraform identity the required secret read permission, then retry after role propagation.

### Secret not found

Check exact secret names:

```bash
az keyvault secret list --vault-name kvterraformdemo1234 -o table
```

Names are case-insensitive in Key Vault, but must match the expected secret identifiers.

### Key Vault firewall or private endpoint error

Run Terraform from a network that is permitted to reach the Key Vault data endpoint. Check Key Vault networking configuration and DNS resolution.

### VM deployment fails due to password

Check password policy, username restrictions, and whether the supplied secret values are correct. Never paste secret values into shared logs.

### SSH connection times out

Check that the Public IP is attached to the NIC, the NSG allows TCP/22 from your current public IP, and the VM is running.

## 9. Cleanup

This project uses an existing Resource Group and Key Vault. Do not delete either as part of cleanup.

To remove only the resources created by this Terraform project, run:

```bash
terraform plan -destroy
```

Review the plan carefully. Confirm it includes only the VNet, subnet, Public IP, NSG, security rule, NIC, association, and VM created by this project.

If correct:

```bash
terraform destroy
```

The Resource Group and Key Vault are data sources and should not be deleted by this project.

After cleanup, consider rotating or deleting the temporary Key Vault credentials created for the lab, according to your security policy.

## 10. Classroom sequence

1. Show the existing Resource Group in Azure Portal.
2. Show the existing Key Vault and the two secret names (do not reveal secret values).
3. Explain the difference between `data` and `resource`.
4. Explain how Terraform authenticates to Azure and how Key Vault permissions work.
5. Configure `terraform.tfvars`.
6. Run `terraform init`, `validate`, and `plan`.
7. Identify which resources are looked up and which are created.
8. Apply and verify the VM and Public IP.
9. Explain why state and plan files must be protected.
10. Destroy only the resources created by this Terraform project.

## Final takeaway

Before running Terraform, prepare the **existing Resource Group**, **existing Key Vault**, **two Key Vault secrets**, **Azure identity permissions**, **Key Vault network access**, and **correct `terraform.tfvars` values**. Terraform then reads the existing prerequisites and creates the VM and its networking components.
