# Terraform Azure Linux VM + Nginx Provisioners Practical

## 1. Objective

This practical demonstrates three Terraform provisioner types in one Azure deployment:

1. **File provisioner** – uploads `install.sh` and `index.html` from the computer running Terraform to the Azure Linux VM.
2. **Remote-exec provisioner** – connects to the VM over SSH, runs the uploaded installation script, and creates `marker.txt`.
3. **Local-exec provisioner** – runs `echo VM Successfully Created` on the machine executing Terraform.

Terraform creates an Azure Resource Group, VNet, Subnet, Public IP, NSG, NIC, and Ubuntu 22.04 Linux VM. The installation script installs Nginx and publishes the HTML page.

Open `http://<PUBLIC-IP>` after a successful apply.

## 2. Architecture

```text
Terraform execution machine (Windows / Linux)
   |
   | terraform apply
   |
   +---- Azure Resource Group: Provisioner-RG
           |
           +---- VNet: 10.0.0.0/16
           |      +---- Subnet: 10.0.1.0/24
           |
           +---- Public IP
           +---- NSG
           |      +---- TCP 22: SSH from your public IP CIDR
           |      +---- TCP 80: HTTP website
           +---- NIC
           +---- Ubuntu 22.04 VM: ProvisionerVM
                    |
                    | SSH connection from Terraform host
                    |
                    +---- File provisioner
                    |      +---- /home/azureuser/install.sh
                    |      +---- /home/azureuser/index.html
                    |
                    +---- Remote-exec
                    |      +---- Runs install.sh
                    |      +---- Installs Nginx
                    |      +---- Copies HTML into /var/www/html
                    |      +---- Creates marker.txt
                    |
                    +---- Nginx serves website on TCP 80

Terraform host also runs local-exec:
    echo VM Successfully Created
```

## 3. Project files

| File | Purpose |
|---|---|
| `providers.tf` | Terraform and AzureRM provider configuration |
| `variables.tf` | Subscription, region, username, password, SSH source CIDR |
| `terraform.tfvars.example` | Example variable values |
| `main.tf` | Resource group, network, public IP, NSG, NIC |
| `vm.tf` | Linux VM and all three provisioners |
| `outputs.tf` | Public IP, website URL, SSH command |
| `install.sh` | Installs Nginx and copies the website |
| `index.html` | Web page served by Nginx |
| `.gitignore` | Excludes state and secret variable files |

## 4. Prerequisites

### Local machine

Install:
- Terraform CLI 1.6 or later
- Azure CLI
- SSH client
- PowerShell on Windows or a terminal on Linux/macOS

Check:

```powershell
terraform version
az version
ssh -V
```

### Azure access

The Azure identity must have permission to create a resource group, virtual network, subnet, public IP, NSG, NIC, and Linux VM in the selected subscription. A Contributor role at the appropriate scope is commonly used, subject to your organization's policy.

Login:

```powershell
az login
az account list --output table
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

Use the subscription ID shown by the last command.

### Determine your public IP

Find your current public IPv4 address using an approved IP-check service or your organization's network team. Convert it to a single-host CIDR, for example `203.0.113.25/32`. Do not use that documentation address literally.

## 5. Configure the project

Open the folder:

```powershell
cd D:\1PANAMA_ACADEMY\TERRAFORM\Terraform-Provisioner-Practical
```

Or change to the directory where you extracted this ZIP.

Copy the example file:

```powershell
Copy-Item terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:

```hcl
subscription_id           = "YOUR-SUBSCRIPTION-ID"
location                  = "Central India"
username                  = "azureuser"
password                  = "YOUR-STRONG-UNIQUE-PASSWORD"
ssh_source_address_prefix = "YOUR-PUBLIC-IP/32"
```

Keep `username = "azureuser"` for this lab because the supplied `install.sh` copies the website from `/home/azureuser/index.html`.

**Password safety:** The source command notes contained a literal VM password. This practical intentionally does not reuse it. Supply a new strong, unique password. Do not commit `terraform.tfvars` to Git. Terraform state may contain sensitive values; protect the state file and use a secured remote backend for team environments.

## 6. Understand the three provisioners

### A. File provisioner

In `vm.tf`:

```hcl
provisioner "file" {
  source      = "${path.module}/install.sh"
  destination = "/home/${var.username}/install.sh"
}
```

- `source` is on the machine running Terraform.
- `destination` is on the remote Linux VM.
- Terraform transfers the file over SSH/SFTP.

A second file provisioner uploads `index.html`.

### B. Remote-exec provisioner

The remote-exec provisioner runs commands on the Azure VM:

```hcl
provisioner "remote-exec" {
  inline = [
    "chmod +x /home/azureuser/install.sh",
    "bash /home/azureuser/install.sh",
    "echo 'Terraform Provisioner Successful' > /home/azureuser/marker.txt"
  ]
}
```

The complete project also lists the uploaded files, normalizes Windows line endings, displays the marker, hostname, and uptime.

The uploaded `install.sh`:
1. Updates Ubuntu package indexes.
2. Installs Nginx.
3. Copies `index.html` to `/var/www/html/index.html`.
4. Enables and restarts the Nginx service.

### C. Local-exec provisioner

```hcl
provisioner "local-exec" {
  command = "echo VM Successfully Created"
}
```

This command executes on the computer where Terraform is running. It does **not** execute inside the Azure VM.

On Windows, the local command is run by the local shell Terraform selects. The simple `echo` command is compatible with the standard Windows command environment.

## 7. Execute the practical

Run each command from the project directory.

### Step 1 – Initialize

```powershell
terraform init
```

Purpose:
- Downloads provider plugins.
- Creates the `.terraform` directory.
- Creates/updates the dependency lock file.

### Step 2 – Format

```powershell
terraform fmt -recursive
```

Purpose: formats Terraform files consistently.

### Step 3 – Validate

```powershell
terraform validate
```

Purpose: checks Terraform configuration syntax and internal consistency.

### Step 4 – Plan

```powershell
terraform plan
```

Review the resources Terraform proposes to create.

### Step 5 – Apply

```powershell
terraform apply
```

Type `yes` when prompted. For a disposable lab only, you can use:

```powershell
terraform apply -auto-approve
```

Terraform creates the Azure infrastructure and then runs the VM provisioners. Wait for the apply to finish.

## 8. Understand the apply sequence

The high-level sequence is:

1. Terraform initializes and evaluates the configuration.
2. Terraform creates the Azure resource group and network resources.
3. Terraform creates the VM and waits for it to become reachable.
4. Terraform establishes SSH connectivity to the VM.
5. File provisioners upload `install.sh` and `index.html`.
6. Remote-exec runs the commands inside the VM.
7. The installation script installs Nginx and publishes the HTML page.
8. Remote-exec creates `marker.txt` and displays system information.
9. Local-exec runs on the Terraform execution machine.
10. Terraform reports outputs.

The exact Azure resource creation order is determined by Terraform's dependency graph; the list above explains the teaching workflow.

## 9. Verify outputs and website

Show all outputs:

```powershell
terraform output
terraform output public_ip
terraform output -raw website_url
```

Open the website URL in a browser:

```text
http://<PUBLIC-IP>
```

Expected page content:
- Terraform Provisioner Practical
- Nginx Installed Successfully
- Provisioner Executed Successfully
- Run provisioner again

## 10. Verify from SSH

Connect:

```powershell
ssh azureuser@<PUBLIC-IP>
```

Enter the password configured in `terraform.tfvars`.

Check uploaded files and marker:

```bash
ls -l /home/azureuser
cat /home/azureuser/marker.txt
```

Expected marker content:

```text
Terraform Provisioner Successful
```

Check Nginx:

```bash
sudo systemctl status nginx
sudo systemctl is-enabled nginx
curl http://localhost
```

Check the deployed page:

```bash
sudo cat /var/www/html/index.html
```

Exit:

```bash
exit
```

## 11. Teaching demonstrations

### Demo A – File provisioner

Explain that Terraform reads files from the local project directory and transfers them to the remote VM. Ask students to identify the local `source` and remote `destination` paths.

### Demo B – Remote-exec

SSH into the VM and inspect the uploaded script and marker file. Explain that the remote commands execute inside the VM, not on the laptop.

### Demo C – Local-exec

Observe the Terraform apply terminal for:

```text
VM Successfully Created
```

Explain that this message is printed by the local machine's shell. It is not printed by the VM's Linux shell.

### Demo D – Re-run provisioners

Provisioners attached to a resource's create lifecycle generally run when Terraform creates that resource. Editing `index.html` and running `terraform apply` does not necessarily rerun the provisioners on an existing VM.

For a disposable classroom environment, force VM replacement to demonstrate the create-time provisioners again:

```powershell
terraform plan -replace="azurerm_linux_virtual_machine.vm"
terraform apply -replace="azurerm_linux_virtual_machine.vm"
```

This replaces the VM and can cause downtime/data loss on that VM. Use only in this lab. A safer alternative for a live VM is to SSH in and update the website manually, or use a configuration-management/deployment mechanism.

## 12. Terraform state verification

List managed resources:

```powershell
terraform state list
```

Inspect the VM resource:

```powershell
terraform state show azurerm_linux_virtual_machine.vm
```

Explain that Terraform state tracks the Azure resources. The marker file and Nginx configuration are guest operating-system changes and are not separate Terraform-managed Azure resources.

## 13. Troubleshooting

### SSH connection timeout

Check:
- VM is running and has a public IP.
- NSG allows TCP 22 from your current public IP CIDR.
- Your network allows outbound SSH.
- Username and password are correct.

If your public IP changed, update `ssh_source_address_prefix` and apply the change.

### File provisioner fails

Confirm the files are present locally:

```powershell
Test-Path .\install.sh
Test-Path .\index.html
```

Run Terraform from the extracted project folder. Confirm SSH works and the remote user can write to `/home/azureuser`.

### Script fails due to line endings

The remote-exec commands include:

```bash
sed -i 's/\r$//' /home/azureuser/install.sh
```

This removes Windows CRLF carriage returns before executing the Bash script.

### Nginx does not load in browser

On the VM:

```bash
sudo systemctl status nginx
sudo journalctl -u nginx --no-pager
curl -I http://localhost
```

In Azure, verify the NSG allows inbound TCP 80 and the browser uses `http://`, not `https://`.

### VM size unavailable

The original lab uses `Standard_B1s`. If unavailable or quota-restricted in the selected region, choose a supported size and update the `size` property in `vm.tf`. Check current quota and regional availability first.

## 14. Cleanup

Destroy the resources after the practical:

```powershell
terraform destroy
```

For a disposable lab:

```powershell
terraform destroy -auto-approve
```

Verify that the `Provisioner-RG` resource group has been removed in Azure Portal.

## 15. Important security and production notes

- The uploaded configuration originally allowed SSH from `*`. This version restricts SSH to the supplied `ssh_source_address_prefix`.
- HTTP port 80 is public so the class can browse to the website. Restrict it if public access is not required.
- Use a unique strong password; never reuse the sample password from a command note.
- Do not commit `.tfvars` or state files. State may contain secrets even when variables are marked sensitive.
- Password-based SSH is used here to make the connection flow easy to observe. Prefer SSH keys or managed access in production.
- Terraform provisioners are a last resort. Prefer cloud-init/custom data, VM extensions, Ansible, configuration management, or prebuilt images for repeatable production configuration.
- A running VM and Standard Public IP may incur charges. Destroy the lab when finished.

## 16. Learning outcomes

Students should be able to explain:
1. What Terraform provisioners are.
2. The difference between file, remote-exec, and local-exec.
3. Where each provisioner executes.
4. How Terraform connects to a Linux VM using SSH.
5. How a shell script installs and configures Nginx.
6. How an NSG permits inbound SSH and HTTP traffic.
7. Why provisioners are lifecycle-bound and why they should be used cautiously.
