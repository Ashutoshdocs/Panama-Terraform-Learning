# Terraform Mathematical Functions with Azure VM Scale Set

## Instructor-led lecture and practical walkthrough

> **Practical:** Use `floor()`, `ceil()`, `min()`, and `max()` to
> calculate and control the number of Azure Linux VM Scale Set instances
> based on an application workload.

------------------------------------------------------------------------

## 1. Lecture objectives

By the end of this practical, students should be able to:

1.  Explain Terraform input variables, local values, resources, and
    outputs.
2.  Use `floor()` and `ceil()` to calculate workload capacity.
3.  Use `max()` and `min()` to enforce minimum and maximum
    infrastructure limits.
4.  Understand how a calculated local value can drive an Azure resource
    argument.
5.  Deploy and verify an Azure Resource Group, Virtual Network, Subnet,
    and Linux VM Scale Set.
6.  Change workload inputs and review the resulting Terraform plan.

## 2. Business scenario

An application team needs to run a number of application instances on
Azure Linux VMs. For this teaching example, assume:

-   The application has **17 instances** to host.
-   Each VM is assumed to support **5 application instances**.
-   The platform policy requires at least **2 VMs**.
-   The platform policy permits at most **6 VMs**.
-   Each VM uses the `Standard_B2s` size, which has 2 vCPUs.

The capacity assumption is deliberately simplified for learning. It is
not a performance guarantee. Real VM sizing must be established through
load testing and monitoring.

### Expected calculation

\[ `\text{VMs required}`{=tex} =
`\left`{=tex}`\lceil `{=tex}`\frac{17}{5}`{=tex}
`\right`{=tex}`\rceil`{=tex} = `\lceil 3.4`{=tex} `\rceil `{=tex}= 4 \]

Four VMs provide a nominal capacity of (4 `\times 5`{=tex} = 20)
application instances, leaving 3 unused slots.

The VM count is then constrained by the policy:

\[ `\text{Final VM count}`{=tex} =
`\min`{=tex}(`\max`{=tex}(`\text{calculated VMs}`{=tex}, 2), 6) \]

For this example, the final count is 4.

## 3. Azure architecture

The Terraform configuration creates:

``` text
Azure Subscription
└── Resource Group: rg-terraform-functions-demo
    ├── Virtual Network: vnet-workers (10.0.0.0/16)
    │   └── Subnet: snet-workers (10.0.1.0/24)
    └── Linux Virtual Machine Scale Set: vmss-workers-demo
        ├── Instance 1
        ├── Instance 2
        ├── Instance 3
        └── Instance 4
```

The VM Scale Set instance count is set from `local.selected_workers`.

**Networking and access:** This demo does not configure public IP
addresses, a load balancer, or inbound SSH rules. The instances are
private-network resources. Use an approved private access path such as
Azure Bastion or a VPN if you need to connect to them. Do not expose SSH
to the internet for a classroom shortcut.

## 4. Project files

Keep the following files in one working directory:

``` text
terraform-azure-functions-demo/
├── main.tf
├── variables.tf
├── terraform.tfvars
└── outputs.tf
```

The password is supplied through an environment variable rather than
being written into `terraform.tfvars`.

------------------------------------------------------------------------

## 5. Walkthrough: `variables.tf`

Variables are the inputs to the configuration. They allow the same
Terraform code to be reused with different subscriptions, regions,
workload sizes, and administrator credentials.

``` hcl
variable "subscription_id" {
  description = "Azure Subscription ID"
  type        = string
}

variable "location" {
  description = "Azure deployment region"
  type        = string
  default     = "Central India"
}

variable "resource_group_name" {
  description = "Azure Resource Group name"
  type        = string
  default     = "rg-terraform-functions-demo"
}

variable "application_instances" {
  description = "Total application instances required"
  type        = number
  default     = 17

  validation {
    condition     = var.application_instances >= 1
    error_message = "Application instances must be at least 1."
  }
}

variable "instances_per_vm" {
  description = "Assumed application instances supported per VM"
  type        = number
  default     = 5

  validation {
    condition     = var.instances_per_vm >= 1
    error_message = "Instances per VM must be at least 1."
  }
}

variable "admin_username" {
  description = "Linux administrator username"
  type        = string
  default     = "azureadmin"
}

variable "admin_password" {
  description = "Linux administrator password"
  type        = string
  sensitive   = true
}
```

### Instructor explanation

-   `type = string` means the input must be text.
-   `type = number` means the input must be numeric.
-   `default` supplies a value if the user does not override it.
-   `validation` checks an input before Terraform proceeds.
-   `sensitive = true` redacts the value in normal CLI output; it does
    **not** keep the value out of Terraform state.

Ask students: **What happens if `application_instances` is set to
zero?**

Expected answer: variable validation fails because the workload must be
at least one.

------------------------------------------------------------------------

## 6. Walkthrough: `terraform.tfvars`

This file provides values for the variables.

``` hcl
subscription_id = "YOUR-AZURE-SUBSCRIPTION-ID"

location            = "Central India"
resource_group_name = "rg-terraform-functions-demo"

application_instances = 17
instances_per_vm      = 5

admin_username = "azureadmin"
```

Do not commit real credentials or subscription-specific secrets to a
public repository. Set the password in the shell as shown in the
deployment section.

------------------------------------------------------------------------

## 7. Walkthrough: `main.tf`

### 7.1 Terraform and provider requirements

``` hcl
terraform {
  required_version = ">= 1.4.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0.0, < 5.0.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}
```

Explain that the `terraform` block declares the Terraform and provider
version requirements. The `azurerm` provider is configured for the
subscription supplied by the variable. The provider uses the Azure CLI
identity after the instructor signs in with `az login`.

### 7.2 The `locals` block: the core of the lesson

``` hcl
locals {
  minimum_workers = 2
  maximum_workers = 6

  complete_batches = floor(
    var.application_instances / var.instances_per_vm
  )

  calculated_workers = ceil(
    var.application_instances / var.instances_per_vm
  )

  workers_after_minimum = max(
    local.calculated_workers,
    local.minimum_workers
  )

  selected_workers = min(
    local.workers_after_minimum,
    local.maximum_workers
  )

  total_capacity = local.selected_workers * var.instances_per_vm

  remaining_capacity = max(
    local.total_capacity - var.application_instances,
    0
  )

  vcpus_per_vm = 2
  total_vcpus   = local.selected_workers * local.vcpus_per_vm

  common_tags = {
    Environment = "Demo"
    ManagedBy   = "Terraform"
    Project     = "MathFunctions"
  }
}
```

#### Function A: `floor()`

``` hcl
complete_batches = floor(
  var.application_instances / var.instances_per_vm
)
```

For 17 application instances and 5 instances per VM:

\[ `\text{floor}`{=tex}(17/5) = `\text{floor}`{=tex}(3.4) = 3 \]

`floor()` rounds down to the nearest integer. Here it counts the number
of **complete groups of five**.

Important teaching point: this is not the number of VMs required to host
all 17 instances. Three VMs can host only 15 under the stated
assumption.

#### Function B: `ceil()`

``` hcl
calculated_workers = ceil(
  var.application_instances / var.instances_per_vm
)
```

\[ `\text{ceil}`{=tex}(17/5) = `\text{ceil}`{=tex}(3.4) = 4 \]

`ceil()` rounds up to the nearest integer. It gives enough VM capacity
for the entire workload, assuming the stated per-VM capacity.

This is the calculated VM count used by the policy logic.

#### Function C: `max()`

``` hcl
workers_after_minimum = max(
  local.calculated_workers,
  local.minimum_workers
)
```

For the default scenario:

``` text
max(4, 2) = 4
```

`max()` returns the largest argument. In this expression it prevents the
calculated count from falling below 2.

#### Function D: `min()`

``` hcl
selected_workers = min(
  local.workers_after_minimum,
  local.maximum_workers
)
```

For the default scenario:

``` text
min(4, 6) = 4
```

`min()` returns the smallest argument. In this expression it prevents
the selected count from exceeding 6.

#### Additional capacity calculations

``` hcl
total_capacity = local.selected_workers * var.instances_per_vm

remaining_capacity = max(
  local.total_capacity - var.application_instances,
  0
)
```

For four VMs:

``` text
Total assumed capacity = 4 * 5 = 20
Unused slots           = 20 - 17 = 3
```

`max(..., 0)` prevents the reported unused capacity from becoming
negative if the workload is larger than the capacity permitted by the VM
limit.

### 7.3 Resource Group

``` hcl
resource "azurerm_resource_group" "rg" {
  name     = var.resource_group_name
  location = var.location
  tags     = local.common_tags
}
```

Explain the Terraform resource address:

``` text
azurerm_resource_group.rg
```

-   `azurerm_resource_group` is the resource type.
-   `rg` is the local Terraform name used to reference this resource.

### 7.4 Virtual Network

``` hcl
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-workers"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  address_space       = ["10.0.0.0/16"]
  tags                = local.common_tags
}
```

Point out the references to the Resource Group:

``` hcl
azurerm_resource_group.rg.location
azurerm_resource_group.rg.name
```

Terraform infers the dependency from these references and creates the
Resource Group before the VNet.

### 7.5 Subnet

``` hcl
resource "azurerm_subnet" "subnet" {
  name                 = "snet-workers"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}
```

Explain that the subnet belongs to the VNet and uses a smaller address
range within the VNet address space.

### 7.6 Linux VM Scale Set

``` hcl
resource "azurerm_linux_virtual_machine_scale_set" "workers" {
  name                = "vmss-workers-demo"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  sku      = "Standard_B2s"
  instances = local.selected_workers

  computer_name_prefix = "azworker"

  admin_username                  = var.admin_username
  admin_password                  = var.admin_password
  disable_password_authentication = false

  upgrade_mode = "Manual"

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  network_interface {
    name    = "nic-workers"
    primary = true

    ip_configuration {
      name      = "internal"
      primary   = true
      subnet_id = azurerm_subnet.subnet.id
    }
  }

  tags = local.common_tags
}
```

**The key line for this lesson is:**

``` hcl
instances = local.selected_workers
```

The value calculated using `floor()`, `ceil()`, `max()`, and `min()` is
passed to the Azure VM Scale Set resource. This is the link between
Terraform expressions and real infrastructure.

The VMSS uses password authentication. No public IP is configured in
this example.

------------------------------------------------------------------------

## 8. Walkthrough: `outputs.tf`

``` hcl
output "application_instances" {
  value = var.application_instances
}

output "instances_per_vm" {
  value = var.instances_per_vm
}

output "complete_batches" {
  value = local.complete_batches
}

output "calculated_workers" {
  value = local.calculated_workers
}

output "workers_after_minimum" {
  value = local.workers_after_minimum
}

output "final_deployed_workers" {
  value = azurerm_linux_virtual_machine_scale_set.workers.instances
}

output "total_application_capacity" {
  value = local.total_capacity
}

output "remaining_capacity" {
  value = local.remaining_capacity
}

output "total_vcpus" {
  value = local.total_vcpus
}
```

Explain that outputs make useful values visible after an apply. Outputs
do not create resources; they expose values from the configuration or
provider.

------------------------------------------------------------------------

## 9. Full deployment walkthrough

### Prerequisites

-   An Azure subscription with permission to create the listed
    resources.
-   Azure CLI installed.
-   Terraform CLI installed.
-   PowerShell or another supported shell.
-   VM SKU quota and `Standard_B2s` availability in the chosen region.

### Step 1: Sign in to Azure

``` powershell
az login
```

If needed, select the intended subscription:

``` powershell
az account list --output table
az account set --subscription "YOUR-SUBSCRIPTION-ID"
az account show --output table
```

Make sure the subscription ID in `terraform.tfvars` is the same
subscription selected in Azure CLI and that the signed-in identity has
access to it.

### Step 2: Set the administrator password

In PowerShell:

``` powershell
$env:TF_VAR_admin_password = "Use-A-Unique-Strong-Password!"
```

Use a strong password that meets Azure Linux VM requirements. Do not put
the password in source control.

**State security:** `sensitive = true` masks the value in normal CLI
output, but the provider may store the password in Terraform state.
Protect local state files and use an appropriately secured remote
backend for team or production use.

### Step 3: Initialize Terraform

``` powershell
terraform init
```

This downloads the required AzureRM provider and initializes the working
directory.

### Step 4: Format and validate

``` powershell
terraform fmt -recursive
terraform validate
```

Explain:

-   `fmt` formats Terraform files.
-   `validate` checks configuration syntax and internal consistency.
-   Neither command deploys Azure resources.

### Step 5: Review the plan

``` powershell
terraform plan
```

Ask students to identify the planned Resource Group, VNet, Subnet, and
VM Scale Set, and to find the VMSS `instances` value.

### Step 6: Deploy

``` powershell
terraform apply
```

Review the plan and type `yes` when ready.

### Step 7: Inspect outputs

``` powershell
terraform output
```

For the default workload, expected key values are:

``` text
application_instances          = 17
instances_per_vm               = 5
complete_batches               = 3
calculated_workers             = 4
workers_after_minimum          = 4
final_deployed_workers         = 4
total_application_capacity     = 20
remaining_capacity             = 3
total_vcpus                    = 8
```

The exact formatting of Terraform output may vary.

### Step 8: Verify the VM Scale Set in Azure

``` powershell
az vmss list `
  --resource-group rg-terraform-functions-demo `
  --output table
```

List the VMSS instances:

``` powershell
az vmss list-instances `
  --resource-group rg-terraform-functions-demo `
  --name vmss-workers-demo `
  --output table
```

------------------------------------------------------------------------

## 10. Classroom experiments

After the first successful deployment, change the workload values in
`terraform.tfvars`. Run `terraform plan` before applying each change.

  --------------------------------------------------------------------------
     Application  Instances per      `floor()`       `ceil()` Final VM count
       instances             VM                               
  -------------- -------------- -------------- -------------- --------------
              17              5              3              4              4

              20              5              4              4              4

              21              5              4              5              5

               3              5              0              1              2

              40              5              8              8              6
  --------------------------------------------------------------------------

### Experiment A: Fractional division

Set:

``` hcl
application_instances = 21
instances_per_vm      = 5
```

Ask students to predict the result.

Expected:

``` text
floor(21 / 5) = 4
ceil(21 / 5)  = 5
Final VM count = 5
```

### Experiment B: Minimum VM policy

Set:

``` hcl
application_instances = 3
instances_per_vm      = 5
```

Expected:

``` text
floor(3 / 5) = 0
ceil(3 / 5)  = 1
max(1, 2)    = 2
min(2, 6)    = 2

Final VM count = 2
```

### Experiment C: Maximum VM policy

Set:

``` hcl
application_instances = 40
instances_per_vm      = 5
```

Expected:

``` text
floor(40 / 5) = 8
ceil(40 / 5)  = 8
max(8, 2)     = 8
min(8, 6)     = 6

Final VM count = 6
```

The policy caps the VMSS at six instances. In this scenario, six VMs
provide an assumed capacity of 30, so the workload of 40 exceeds the
configured capacity by 10. The `remaining_capacity` output is zero; it
does not mean the workload has been fully accommodated.

------------------------------------------------------------------------

## 11. Important teaching clarifications

### Do `floor()` and `ceil()` both determine the VM count?

No. Both are calculated to demonstrate the difference:

-   `floor()` counts complete groups.
-   `ceil()` calculates the number of VMs needed to accommodate all
    application instances under the assumed capacity.
-   The `ceil()` result flows through the minimum and maximum policy and
    becomes the VMSS instance count.

### Does Terraform deploy the application instances?

No. This practical calculates VM capacity and provisions the VM Scale
Set. It does not install the application or distribute application
instances across VMs. That would require an additional deployment
mechanism, such as a VMSS extension, cloud-init, configuration
management, or a container platform.

### Does this configure autoscaling?

No. It sets the initial VMSS instance count from Terraform. Azure
Monitor-based VMSS autoscale rules are a separate configuration.

### Does `sensitive = true` encrypt the password in state?

No. It redacts the value in normal Terraform CLI output. State must
still be secured.

### Can students connect directly to the VMs?

The example does not assign public IP addresses. Use a secure private
access method such as Azure Bastion or VPN. Do not open SSH to the
internet just to make the demo easier.

------------------------------------------------------------------------

## 12. Cleanup

When the class is complete, remove the resources:

``` powershell
terraform destroy
```

Review the destruction plan and confirm when prompted.

After the session, clear the PowerShell environment variable:

``` powershell
Remove-Item Env:TF_VAR_admin_password
```

------------------------------------------------------------------------

## 13. Lecture recap

  -----------------------------------------------------------------------
  Terraform concept                   How it is used in this demo
  ----------------------------------- -----------------------------------
  Input variables                     Accept workload, region,
                                      subscription, and credentials

  Local values                        Store intermediate calculations and
                                      tags

  `floor()`                           Count complete workload groups

  `ceil()`                            Calculate the VM count required for
                                      the workload

  `max()`                             Enforce the minimum VM count

  `min()`                             Enforce the maximum VM count

  Resource references                 Connect the Resource Group, VNet,
                                      Subnet, and VMSS

  Outputs                             Display calculations and deployed
                                      resource information
  -----------------------------------------------------------------------

**Final takeaway:** Terraform functions are not limited to printing
mathematical results. Their return values can be used directly in
resource arguments to make infrastructure configuration dynamic and
policy-driven.
