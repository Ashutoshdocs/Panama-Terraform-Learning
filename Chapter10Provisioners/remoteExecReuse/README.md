# Terraform Reusable Provisioners with null_resource – Azure Practical

## 1. What this practical demonstrates

This lab builds on the uploaded Terraform provisioner example and introduces a key concept: **separating VM creation from VM configuration**.

Terraform creates an Azure Linux VM and its networking. A separate `null_resource.configure_vm` performs the configuration task:

- Upload `install.sh` to `/home/azureuser/install.sh`.
- Upload `index.html` to `/home/azureuser/index.html`.
- Connect to the VM over SSH.
- Run the script to install Nginx and publish the website.
- Create `/home/azureuser/marker.txt`.
- Run a local command on the machine executing Terraform.

The important teaching point is that `null_resource` does not create an Azure resource. It provides a Terraform-managed lifecycle for provisioner actions and can be replaced when its triggers change.

## 2. Why do we use null_resource?

Consider the direct-provisioner approach:

```hcl
resource "azurerm_linux_virtual_machine" "vm" {
  # VM configuration...

  provisioner "file" {
    # upload file
  }

  provisioner "remote-exec" {
    # configure VM
  }
}
```

The provisioners are attached to the VM resource lifecycle. If the VM already exists, editing a local script does not inherently mean Terraform will run those creation-time provisioners again.

A separate `null_resource` solves this lifecycle separation:

```hcl
resource "null_resource" "configure_vm" {
  depends_on = [azurerm_linux_virtual_machine.vm]

  triggers = {
    vm_id = azurerm_linux_virtual_machine.vm.id
  }

  # connection and provisioners...
}
```

Now the VM and the configuration task have separate Terraform addresses and separate lifecycles.

### Reasons to use it in this teaching pattern

1. **Separate responsibilities:** VM infrastructure is in `azurerm_linux_virtual_machine.vm`; guest configuration is in `null_resource.configure_vm`.
2. **Re-run configuration without intentionally replacing the VM:** Change a trigger to replace the null resource and execute its create-time provisioners again.
3. **React to file changes:** Hash local files and use those hashes as triggers.
4. **React to VM replacement:** Track the VM ID so a newly created VM causes the configuration task to run again.
5. **Teach lifecycle and dependency behavior:** `depends_on` ensures the VM is created before the configuration task begins.

### Important limitation

`null_resource` is not a modern configuration-management system. It still relies on provisioners, SSH connectivity, and imperative commands. Provisioners can fail partway through and may not provide reliable rollback. For new production designs, consider cloud-init/custom data, VM extensions, Ansible, configuration management, or prebuilt images. The newer built-in `terraform_data` resource can replace many `null_resource` use cases when using a sufficiently recent Terraform version; this practical retains `null_resource` because the uploaded example explicitly uses the `hashicorp/null` provider.

## 3. Architecture

```text
Terraform execution machine
   |
   | terraform apply
   |
   +---- Azure Resource Group: Provisioner-RG
           |
           +---- VNet: 10.0.0.0/16
           |      +---- Subnet: 10.0.1.0/24
           +---- Public IP
           +---- NSG: SSH 22 (restricted), HTTP 80
           +---- NIC
           +---- Ubuntu 22.04 VM: ProvisionerVM
                    |
                    +---- SSH connection
                           |
                           +---- null_resource.configure_vm
                                  |
                                  +---- File provisioner: install.sh
                                  +---- File provisioner: index.html
                                  +---- Remote-exec: execute install.sh
                                  +---- Create marker.txt
                                  +---- Local-exec runs on Terraform host
                                           |
                                           +---- echo VM Successfully Configured

Browser ---- HTTP ----> VM Public IP:80 ----> Nginx ----> /var/www/html/index.html
```

## 4. Project files

| File | Purpose |
|---|---|
| `providers.tf` | AzureRM and Null provider configuration |
| `variables.tf` | Subscription, location, credentials and trigger mode |
| `terraform.tfvars.example` | Example values |
| `main.tf` | Resource group and networking |
| `vm.tf` | VM and reusable `null_resource` provisioner task |
| `outputs.tf` | Public IP, website URL and SSH command |
| `install.sh` | Installs Nginx and copies the web page |
| `index.html` | Website content |
| `.gitignore` | Excludes state and secret files |

## 5. Prerequisites

Install:
- Terraform CLI 1.6 or later
- Azure CLI
- SSH client
- An Azure subscription with permission to create resource groups, networking resources, and a Linux VM

Check:

```powershell
terraform version
az version
ssh -V
```

Login to Azure:

```powershell
az login
az account list --output table
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

Find your current public IPv4 address and express it as a single-host CIDR, for example `203.0.113.25/32`. Replace this documentation example with your real current public IP.

## 6. Configure variables

Copy the example file:

```powershell
Copy-Item .\terraform.tfvars.example .\terraform.tfvars
```

Edit `terraform.tfvars`:

```hcl
subscription_id               = "YOUR-SUBSCRIPTION-ID"
location                      = "Central India"
username                      = "azureuser"
password                      = "YOUR-STRONG-UNIQUE-LAB-PASSWORD"
ssh_source_address_prefix     = "YOUR-PUBLIC-IP/32"
rerun_provisioner_every_apply = false
```

The supplied installation script uses `/home/azureuser`, so retain that username for this lab.

Do not reuse the password shown in the original command notes. Use a new strong password and do not commit `terraform.tfvars` to source control. Terraform state can contain sensitive values; secure it appropriately.

## 7. Understand triggers – the central concept

A `null_resource` is replaced when its `triggers` map changes. Replacing the resource runs its create-time provisioners again.

This project uses four trigger values:

```hcl
triggers = {
  vm_id             = azurerm_linux_virtual_machine.vm.id
  install_sh_sha256 = filesha256("${path.module}/install.sh")
  index_html_sha256 = filesha256("${path.module}/index.html")
  always_run        = var.rerun_provisioner_every_apply ? timestamp() : "disabled"
}
```

### Trigger 1 – VM ID

```hcl
vm_id = azurerm_linux_virtual_machine.vm.id
```

If the VM is replaced, its ID changes. Terraform detects the changed trigger and replaces `null_resource.configure_vm`, so the configuration task is run against the new VM.

### Trigger 2 – installation script hash

```hcl
install_sh_sha256 = filesha256("${path.module}/install.sh")
```

Terraform calculates a hash of the local script. If the script content changes, its hash changes and the null resource is replaced.

### Trigger 3 – HTML file hash

```hcl
index_html_sha256 = filesha256("${path.module}/index.html")
```

If the local web page changes, Terraform detects the new hash and runs the file upload and remote configuration provisioners again.

### Trigger 4 – optional timestamp

```hcl
always_run = var.rerun_provisioner_every_apply ? timestamp() : "disabled"
```

- When the variable is `false`, the trigger remains stable unless another tracked input changes.
- When it is `true`, `timestamp()` changes on each evaluation/apply, causing the null resource to be replaced and its provisioners to run again.

**Teaching distinction:** A timestamp trigger is useful to demonstrate an unconditional rerun, but it also means every apply will re-run the configuration task. The file-hash + VM-ID pattern is more selective and is the default in this lab.

## 8. Initialize and deploy

From the project folder:

```powershell
terraform init
terraform fmt -recursive
terraform validate
terraform plan
```

Review the plan. Then deploy:

```powershell
terraform apply
```

Type `yes` when prompted.

Terraform creates the Azure infrastructure and VM. After the VM is available, `null_resource.configure_vm` connects over SSH, uploads both files, runs the script, writes the marker, and runs local-exec.

For a disposable classroom environment, you may use:

```powershell
terraform apply -auto-approve
```

## 9. Verify the deployment

Show outputs:

```powershell
terraform output
terraform output public_ip
terraform output -raw website_url
```

Open the website URL in a browser:

```text
http://<PUBLIC-IP>
```

Expected headings:
- Terraform Provisioner Practical
- Nginx Installed Successfully
- Provisioner Executed Successfully
- Reusable null_resource Configuration

SSH to the VM:

```powershell
ssh azureuser@<PUBLIC-IP>
```

On the VM:

```bash
ls -l /home/azureuser
cat /home/azureuser/marker.txt
sudo systemctl status nginx
curl http://localhost
```

Expected marker:

```text
Terraform Provisioner Successful
```

## 10. Practical demonstration – reuse the provisioner

### Demo A – Re-run only when the HTML file changes

1. Keep `rerun_provisioner_every_apply = false`.
2. Apply once and confirm the website loads.
3. Edit `index.html` on your local machine. For example, change the text in the final heading.
4. Run:

```powershell
terraform plan
```

Terraform should show that `null_resource.configure_vm` must be replaced because `index_html_sha256` changed. The VM itself should not need replacement.

5. Apply:

```powershell
terraform apply
```

6. Refresh the browser. The updated page should appear.

**Why this works:** Terraform compares the previous trigger value in state with the newly calculated file hash. A changed hash causes the null resource to be replaced, which reruns its provisioners.

### Demo B – Re-run only when install.sh changes

1. Edit `install.sh`, for example add an extra `echo` message.
2. Run `terraform plan`.
3. Observe that the `install_sh_sha256` trigger changes and the null resource is replaced.
4. Run `terraform apply`.
5. Review the apply output and the remote VM.

### Demo C – Force the provisioner to run on every apply

Set this in `terraform.tfvars`:

```hcl
rerun_provisioner_every_apply = true
```

Then run:

```powershell
terraform plan
terraform apply
```

Run `terraform apply` again. The timestamp trigger changes, so Terraform replaces `null_resource.configure_vm` again.

This is similar to the original uploaded configuration:

```hcl
triggers = {
  always_run = timestamp()
}
```

**Why use this mode?** It is useful when you intentionally want the configuration script to execute on every apply, such as a classroom demonstration or a simple repeatable check.

**Why not use it all the time?** It creates a change on every apply even when no input changed. That makes plans noisy, increases execution time, and may repeat disruptive commands unnecessarily.

### Demo D – Replace the VM and automatically configure the replacement

Run:

```powershell
terraform plan -replace="azurerm_linux_virtual_machine.vm"
```

Then:

```powershell
terraform apply -replace="azurerm_linux_virtual_machine.vm"
```

The VM ID changes. Because the null resource tracks the VM ID, it is replaced and its provisioners run against the replacement VM.

This destroys/recreates the VM and causes downtime. Use only in this disposable lab.

## 11. Inspect the Terraform state

List resources:

```powershell
terraform state list
```

You should see addresses similar to:

```text
azurerm_linux_virtual_machine.vm
null_resource.configure_vm
```

Inspect the provisioner task:

```powershell
terraform state show null_resource.configure_vm
```

Explain:
- The VM is a real Azure resource.
- The `null_resource` is a Terraform state object used to manage the provisioner lifecycle.
- It does not create an Azure resource.
- Its trigger values determine when Terraform replaces it.

## 12. Troubleshooting

### SSH timeout

Check:
- VM is running and has a public IP.
- NSG allows TCP 22 from your current public IP CIDR.
- Your network permits outbound SSH.
- Username/password are correct.

Update `ssh_source_address_prefix` if your public IP changes.

### Provisioner cannot find a local file

Run Terraform from the project directory and check:

```powershell
Test-Path .\install.sh
Test-Path .\index.html
```

### Script fails due to Windows line endings

The remote-exec command normalizes CRLF:

```bash
sed -i 's/\r$//' /home/azureuser/install.sh
```

Then it makes the script executable and runs it with Bash.

### Website does not open

On the VM:

```bash
sudo systemctl status nginx
sudo journalctl -u nginx --no-pager
curl -I http://localhost
```

Confirm the NSG permits inbound TCP 80 and use `http://<PUBLIC-IP>`.

### Null resource does not rerun

Check:
- Did the file content actually change?
- Did `terraform plan` detect a changed file hash?
- Is `rerun_provisioner_every_apply` set to `true` if you expect every-apply behavior?
- Are you running Terraform in the same project directory with the same state?

A file timestamp-only change with identical content does not change `filesha256`; this is intentional.

## 13. Cleanup

Destroy all resources:

```powershell
terraform destroy
```

For a disposable lab:

```powershell
terraform destroy -auto-approve
```

Confirm `Provisioner-RG` is removed in Azure Portal.

## 14. Production considerations

- This lab is for learning provisioner lifecycle behavior, not a recommended production deployment architecture.
- SSH is restricted to the configured source CIDR. Do not open SSH to `*` or `0.0.0.0/0`.
- HTTP is public for the demo; restrict it if the website should not be internet-facing.
- Use SSH keys or managed access instead of password-based SSH for production.
- Never commit passwords, `.tfvars`, or state files. Sensitive variables do not prevent secrets from being stored in state.
- Prefer cloud-init/custom data, VM extensions, Ansible, or prebuilt images for production configuration.
- Provisioner failures can leave partially configured infrastructure; Terraform does not automatically undo arbitrary commands run inside the VM.
- A running VM and Standard Public IP can incur charges. Destroy the lab after use.

## 15. Summary – when and why to reuse a provisioner task

| Requirement | Trigger approach | Result |
|---|---|---|
| Reconfigure when VM is replaced | Track VM ID | Task runs for the new VM |
| Redeploy website when HTML changes | Track `filesha256(index.html)` | Upload/configuration runs again |
| Re-run installation when script changes | Track `filesha256(install.sh)` | Script is uploaded and executed again |
| Run provisioners every apply | Track `timestamp()` | Task is replaced on every apply |
| Keep plans quiet when nothing changed | Stable hashes and VM ID | No unnecessary rerun |

The main lesson: **keep infrastructure creation and configuration execution separate, then use meaningful triggers to decide when the configuration task should run again.**
