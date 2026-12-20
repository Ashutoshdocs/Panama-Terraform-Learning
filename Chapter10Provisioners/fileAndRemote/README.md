# Terraform + Azure Linux VM + Docker + Nginx Provisioners Practical

## 1. Practical objective

In this lab, Terraform will provision an Azure Linux VM and its networking components. During VM creation, Terraform will use:

- **File provisioner** to upload `Dockerfile`, `index.html`, and `install.sh` from the machine running Terraform to the Azure VM.
- **Remote-exec provisioner** to run the uploaded installation script on the Azure VM over SSH.
- **Docker** to build an Nginx image and start a container.
- **Azure Public IP + NSG** to make the containerized web page reachable from a browser.

At the end, open:

`http://<VM-PUBLIC-IP>:30080`

The page should display **Docker Container Created Using Terraform**.

> Teaching note: Terraform provisioners are a last-resort mechanism for post-creation configuration. For production deployments, prefer cloud-init/custom data, VM extensions, configuration management, or an image-building pipeline where appropriate. Provisioners can make Terraform runs less predictable and are not automatically re-run just because a script file changes.

---

## 2. Architecture

```text
Your laptop / Terraform execution machine
    |
    | terraform init / plan / apply
    |
    +---- Azure Resource Group
            |
            +---- Virtual Network: 10.0.0.0/16
            |       |
            |       +---- Subnet: 10.0.1.0/24
            |
            +---- Network Security Group
            |       +---- SSH 22 (restricted to your CIDR)
            |       +---- HTTP 80
            |       +---- Application 30080
            |
            +---- Public IP
            |
            +---- NIC
            |
            +---- Ubuntu 24.04 Linux VM
                    |
                    | SSH connection from Terraform host
                    |
                    +---- File provisioner uploads:
                    |       Dockerfile
                    |       index.html
                    |       install.sh
                    |
                    +---- Remote-exec runs install.sh
                            |
                            +---- Installs Docker
                            +---- Builds terraform-nginx image
                            +---- Runs terraform-container
                                    |
                                    +---- Host port 30080 -> container port 80
```

## 3. Files in this project

| File | Purpose |
|---|---|
| `providers.tf` | Terraform version, AzureRM provider and subscription |
| `variables.tf` | Input variables |
| `terraform.tfvars.example` | Example values to copy and customize |
| `main.tf` | Resource group, public IP, NIC and NSG association |
| `network.tf` | VNet and subnet |
| `security.tf` | NSG rules for SSH, HTTP and app port |
| `vm.tf` | Linux VM and file/remote-exec provisioners |
| `outputs.tf` | Public IP, URL and SSH command |
| `Dockerfile` | Builds an Nginx image with the demo HTML page |
| `index.html` | Web page served by Nginx |
| `install.sh` | Installs Docker and runs the container |

## 4. Prerequisites

### On your local machine

Install and verify:

1. Terraform CLI version 1.6 or later.
2. Azure CLI.
3. An SSH client.
4. Internet access to Azure and to the VM's public IP.
5. The project files must remain together in the same directory because Terraform's file provisioners use local file paths.

Check versions:

```powershell
terraform version
az version
ssh -V
```

### Azure permissions

The signed-in identity needs permission to create the resource group and networking/compute resources in the selected subscription. A Contributor role at the relevant scope is commonly sufficient, subject to organizational policy.

### Azure login

PowerShell:

```powershell
az login
az account list --output table
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

Copy the subscription ID from `az account show` into `terraform.tfvars`.

### Find your public IPv4 address

Find your current public IPv4 address using your organization's approved IP-check method. Enter it as a single-host CIDR, for example:

```text
203.0.113.25/32
```

Do not copy the example address literally. The NSG uses this value to restrict SSH (port 22). If your public IP changes, update the variable before connecting again.

## 5. Configure the lab

Open the project directory:

```powershell
cd .\terraform-azure-docker-provisioners-practical
```

Copy the example variables file:

```powershell
Copy-Item .\terraform.tfvars.example .\terraform.tfvars
```

Edit `terraform.tfvars`:

```hcl
subscription_id           = "YOUR-AZURE-SUBSCRIPTION-ID"
location                  = "Central India"
resource_group            = "terraform-docker-rg"
username                  = "azureuser"
password                  = "Use-A-Strong-Unique-Lab-Password"
ssh_source_address_prefix = "YOUR-PUBLIC-IP/32"
vm_size                   = "Standard_B2s"
```

Use a strong, unique password that meets Azure Linux VM password requirements. Do not commit `terraform.tfvars` to Git. Terraform state can contain sensitive values; protect local state and use an appropriately secured remote backend for team usage.

## 6. Understand the Terraform configuration

### Step 1: Infrastructure resources

`main.tf`, `network.tf`, and `security.tf` create:

- Resource group
- Virtual network and subnet
- Standard static public IP
- Network interface
- Network security group
- NSG association

The NIC connects the VM to the subnet and associates the public IP.

### Step 2: Linux VM

`vm.tf` creates an Ubuntu 24.04 VM and attaches the NIC. Password-based SSH is enabled for this teaching lab.

The VM provisioners use an SSH connection:

```hcl
connection {
  type     = "ssh"
  host     = azurerm_public_ip.pip.ip_address
  user     = var.username
  password = var.password
}
```

The connection is made from the machine running Terraform. Therefore, the Terraform machine must be able to reach the VM's public IP on TCP port 22.

### Step 3: File provisioner

Example:

```hcl
provisioner "file" {
  source      = "${path.module}/Dockerfile"
  destination = "/home/${var.username}/Dockerfile"
}
```

- `source` is a path on the Terraform execution machine.
- `destination` is a path on the remote Azure VM.
- Terraform transfers the file over SSH/SFTP.

The same pattern uploads `index.html` and `install.sh`.

### Step 4: Remote-exec provisioner

```hcl
provisioner "remote-exec" {
  inline = [
    "chmod +x /home/${var.username}/install.sh",
    "sudo /home/${var.username}/install.sh"
  ]
}
```

Terraform connects to the VM over SSH and runs these commands remotely. The script installs Docker, builds the image, removes an old container with the same name if present, and starts the new container.

### Step 5: Dockerfile

```dockerfile
FROM nginx:latest
COPY index.html /usr/share/nginx/html/index.html
EXPOSE 80
```

This creates a custom image based on Nginx and copies the demo page into Nginx's default web root.

### Step 6: Port mapping

The installation script runs:

```bash
docker run -d --name terraform-container -p 30080:80 terraform-nginx
```

Meaning:

- VM host port: `30080`
- Container port: `80`
- Nginx listens inside the container on port 80.
- Browser requests reach the VM on port 30080 and are forwarded to container port 80.

## 7. Run Terraform

Run the commands in order:

```powershell
terraform init
terraform fmt -recursive
terraform validate
terraform plan
```

Review the plan. It should include the resource group, VNet, subnet, public IP, NSG, NIC, and Linux VM.

Create the infrastructure:

```powershell
terraform apply
```

Type `yes` when prompted.

The VM creation can take several minutes. Terraform then waits for SSH connectivity, uploads the three files, and executes `install.sh`. Keep the Terraform terminal open until the apply completes.

Get outputs:

```powershell
terraform output
terraform output public_ip
terraform output application_url
```

## 8. Verify the application

### Browser verification

Open the URL returned by:

```powershell
terraform output -raw application_url
```

Expected page text:

- Docker Container Created Using Terraform
- Provisioners Successfully Uploaded Files
- Running inside Azure VM

### SSH verification

Connect using the output command or:

```powershell
ssh azureuser@<PUBLIC-IP>
```

On the VM:

```bash
ls -l /home/azureuser/
cat /home/azureuser/install.sh
docker images
docker ps
docker logs terraform-container
curl http://localhost:30080
```

Expected container name: `terraform-container`.

## 9. Classroom demonstrations

### Demo A: Show where file provisioner runs

Explain that `source` is read from the Terraform execution host, while `destination` is written to the Azure VM.

Temporarily rename `index.html` locally and run a new apply only after understanding the replacement behavior. A file provisioner is associated with the VM resource lifecycle; changing a local file alone does not guarantee Terraform will re-run the provisioner on an already-created VM.

Restore the file name after the demonstration.

### Demo B: Show remote-exec

SSH into the VM and inspect:

```bash
cat /home/azureuser/install.sh
docker ps
```

Explain that `remote-exec` runs commands on the remote machine, not on the laptop.

### Demo C: Show Docker port mapping

On the VM:

```bash
docker port terraform-container
```

Expected mapping includes container port `80/tcp` published on host port `30080`.

### Demo D: Change the web page

1. Edit `index.html` on your Terraform machine.
2. SSH into the VM and copy the updated file into the running container's web root, or rebuild/re-run the container manually for a simple live demonstration:

```bash
cd /home/azureuser
docker build -t terraform-nginx .
docker rm -f terraform-container
docker run -d --name terraform-container --restart unless-stopped -p 30080:80 terraform-nginx
```

This manual step is intentional for teaching: changing a local source file does not automatically cause a provisioner to execute again.

## 10. Troubleshooting

### A. Terraform times out while connecting over SSH

Check:

- VM has a public IP.
- NSG allows TCP 22 from your current public IPv4 CIDR.
- Your ISP/VPN/firewall permits outbound SSH.
- Username and password are correct.
- VM provisioning completed successfully.

If your public IP changed, update `ssh_source_address_prefix` and apply the NSG change.

### B. File provisioner cannot find a local file

Run Terraform from the project directory and confirm these files exist:

```powershell
Get-ChildItem
Test-Path .\Dockerfile
Test-Path .\index.html
Test-Path .\install.sh
```

### C. Remote-exec fails

SSH to the VM and inspect:

```bash
sudo systemctl status ssh
sudo systemctl status docker
sudo journalctl -u cloud-init --no-pager
```

You can run the uploaded script manually to see its error:

```bash
sudo bash -x /home/azureuser/install.sh
```

### D. Browser cannot open the page

Check:

```bash
docker ps
docker logs terraform-container
curl -I http://localhost:30080
```

Also verify the NSG allows inbound TCP 30080 and that you are using the URL output by Terraform.

### E. Azure VM size is unavailable

If `Standard_B2s` is unavailable in the selected region or subscription, choose an available VM size and update `vm_size` in `terraform.tfvars`. Check quota and regional availability before applying.

### F. Docker image pull fails

The VM needs outbound connectivity to retrieve the `nginx:latest` image. Check DNS, outbound internet access, and Docker service status.

## 11. Cleanup

Destroy the Azure resources when the lab is complete:

```powershell
terraform destroy
```

Type `yes` to confirm.

Verify in Azure Portal that the resource group has been removed. Review the subscription for any separately retained resources or costs.

## 12. Important security and production notes

- This is a teaching lab, not a production deployment.
- SSH is restricted to `ssh_source_address_prefix`; do not use `0.0.0.0/0` for SSH.
- The demo web application port 30080 is open to the internet. Restrict it to your own IP if public access is not required.
- Password-based SSH is used to make the provisioner workflow visible. Prefer SSH keys or managed access in production.
- Do not store real passwords in source control.
- Terraform state may contain sensitive values even when variables are marked `sensitive`.
- Provisioners are not a configuration-management system. Prefer cloud-init/custom data, VM extensions, Ansible, or prebuilt VM images for repeatable production configuration.
- Pin container image versions/digests rather than using `latest` in production.
- Standard Public IPs and running VMs can incur Azure charges. Destroy the lab after use.

## 13. Expected learning outcomes

After completing the lab, students should be able to explain:

1. How Terraform creates Azure networking and compute resources.
2. The difference between file and remote-exec provisioners.
3. The meaning of local `source` and remote `destination`.
4. How Terraform connects to a Linux VM over SSH.
5. How Docker builds an image from a Dockerfile.
6. How Nginx serves static HTML inside a container.
7. How Docker host-to-container port mapping works.
8. Why provisioners should be used cautiously in production.
