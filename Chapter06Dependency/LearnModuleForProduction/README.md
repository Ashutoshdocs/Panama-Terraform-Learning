# Terraform Azure Modular Load Balancer Teaching Project

This project teaches Terraform module composition through four runnable subprojects.

## Architecture

- **01-vmmodule** — creates one resource group, VNet/subnet, NSG, and two Ubuntu VMs. Each VM has its own Standard static public IP and serves a different Nginx page on TCP `30080`.
- **02-lbmodule** — creates a Standard public Azure Load Balancer and an empty backend pool. It deliberately does not attach NICs or create rules.
- **03-lb-config** — accepts an existing Load Balancer backend-pool ID, frontend configuration name, and two VM NIC IDs. It associates the NICs with the pool and creates the health probe and load-balancing rule.
- **04-fresh** — composes all three modules in dependency order. This is the end-to-end deployment.

The `fresh` deployment exposes:
- `http://<vm1-public-ip>:30080` — VM 1 page
- `http://<vm2-public-ip>:30080` — VM 2 page
- `http://<load-balancer-public-ip>/` — load-balanced page on frontend port 80, forwarded to VM port 30080

## Prerequisites

- Terraform `>= 1.5.0`
- Azure CLI logged in: `az login`
- An Azure subscription and permission to create networking and compute resources
- An SSH public key

Set your subscription ID and a strong Linux administrator password in each project's `terraform.tfvars` (or pass it with `-var`). Password authentication is enabled for the lab. Do not commit `terraform.tfvars` or real credentials.

## Deploy the complete solution

```bash
cd projects/04-fresh
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars: subscription_id, location, admin_password
terraform init
terraform validate
terraform plan
terraform apply
```

When the apply completes, Terraform prints the two VM URLs and the Load Balancer URL. Nginx installation uses cloud-init and may take a couple of minutes after VM provisioning before the pages respond.

Destroy when finished:

```bash
terraform destroy
```

## Teach the modules individually

### 1. VM module

```bash
cd projects/01-vmmodule
cp terraform.tfvars.example terraform.tfvars
# Edit required values
terraform init && terraform plan && terraform apply
```

This project creates the VMs and their public IPs only. It does not create a Load Balancer.

### 2. Load Balancer module

```bash
cd projects/02-lbmodule
cp terraform.tfvars.example terraform.tfvars
# Edit subscription_id
terraform init && terraform plan && terraform apply
```

Inspect the empty backend pool in Azure Portal. No NICs or rules are attached yet.

### 3. Load Balancer configuration module

This module is intentionally a configuration stage: it attaches the two NICs to an already-created backend pool and creates a probe and rule. Supply the IDs from subprojects 01 and 02.

```bash
cd projects/03-lb-config
cp terraform.tfvars.example terraform.tfvars
# Paste the IDs from the outputs of projects 01 and 02
terraform init && terraform plan && terraform apply
```

The VM NICs and Load Balancer must be in the same Azure region and compatible virtual network. The VMs created by project 01 and Load Balancer created by project 02 use separate resource groups but the same region; use the same VNet for a real deployment. For a hands-on, end-to-end deployment with guaranteed compatible networking, use **04-fresh**.

> Azure Standard Load Balancer backend pools require backend NICs to be in the same virtual network as the Load Balancer backend pool. Therefore, project 03 is a wiring exercise and its inputs must refer to compatible resources. The `04-fresh` project is the recommended complete working deployment.

## Module layout

```text
modules/
  vm/          # network + two VMs + public IPs + Nginx cloud-init
  lb/          # public Standard Load Balancer + empty backend pool
  lb_config/   # NIC associations + probe + LB rule

projects/
  01-vmmodule/
  02-lbmodule/
  03-lb-config/
  04-fresh/
```

## Key teaching points

1. A module is a reusable folder containing Terraform configuration.
2. Inputs are declared with `variable` blocks and passed through a `module` block.
3. Outputs expose resource attributes to a parent module or root module.
4. `depends_on` expresses an explicit dependency when Terraform cannot infer one.
5. `04-fresh` demonstrates composition: VM/network module → Load Balancer module → Load Balancer configuration module.
6. The Load Balancer frontend listens on TCP 80 and forwards to backend TCP 30080. The probe checks HTTP `/` on port 30080.

## Security and cost notes

- TCP `30080` is open to the internet on the VM public IPs for this teaching demo. Restrict the NSG source range before using this pattern beyond a lab.
- SSH is not opened by default. Add a narrowly scoped SSH NSG rule if you need direct SSH access.
- Public IPs, VMs, disks, and Load Balancer resources can incur charges. Run `terraform destroy` after the lab.
- The demo uses Linux username/password authentication. The password is marked sensitive in Terraform variables, but Terraform state can still contain sensitive values; protect your state file and never commit it.


## Nginx provisioning troubleshooting

Nginx is installed and configured by Terraform-provided cloud-init in
`modules/vm/cloud-init.yaml.tftpl`. The template installs Nginx, writes each
VM's unique HTML page, writes the Nginx listener configuration for TCP 30080,
then enables and starts the service. Installation and service checks are
written to `/var/log/cloud-init-output.log`.

If you change the cloud-init template after a VM already exists, changing
`custom_data` normally causes the Azure Linux VM resource to be replaced.
Review `terraform plan` and confirm the VM replacement before applying. For an
explicit rebuild from `projects/04-fresh`, you can use:

```powershell
terraform apply -replace='module.vm.azurerm_linux_virtual_machine.this["vm1"]' -replace='module.vm.azurerm_linux_virtual_machine.this["vm2"]'
```

This replaces both VMs. Their public IP resources are separate Terraform
resources and are not intentionally replaced by this command. After apply,
allow cloud-init to finish before testing `http://<vm-public-ip>:30080/`.
