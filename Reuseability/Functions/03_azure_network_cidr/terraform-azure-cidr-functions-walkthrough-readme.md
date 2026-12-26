# Terraform CIDR Functions with Azure Virtual Network

## Instructor-led lecture and practical walkthrough

**Practical focus:** Use Terraform's `cidrsubnet()` and `cidrhost()`
functions to calculate subnet address ranges and a host IP, then create
the corresponding Azure Virtual Network and subnets.

------------------------------------------------------------------------

## 1. Learning objectives

By the end of this walkthrough, students should be able to:

1.  Explain IPv4 CIDR notation and network prefixes.
2.  Understand how `cidrsubnet()` divides a larger network into smaller
    subnet ranges.
3.  Understand how `cidrhost()` calculates an IP address at a given host
    offset.
4.  Use Terraform `locals` to keep network calculations reusable.
5.  Use `for_each` to create multiple Azure subnets from a map.
6.  Deploy and verify an Azure Resource Group, VNet, and four subnets.
7.  Inspect Terraform outputs to compare calculated CIDRs with deployed
    subnet address prefixes.

## 2. Business scenario

A team has been allocated the address space:

``` text
10.20.0.0/16
```

They want to divide it into separate network segments for:

-   Web workloads
-   Application workloads
-   Data workloads
-   Management workloads

Rather than manually typing each subnet CIDR, Terraform will calculate
the ranges from the VNet address space.

The design uses `cidrsubnet()` to create four `/20` subnets and
`cidrhost()` to calculate an example IP address inside the web subnet.

## 3. Understand the CIDR notation first

An IPv4 address contains 32 bits.

For example:

``` text
10.20.0.0/16
```

The `/16` means that the first 16 bits identify the network portion. The
remaining 16 bits are available for addresses within that network.

A `/16` network contains:

\[ 2\^{32-16} = 65,536 \]

total IPv4 addresses.

The Terraform expression:

``` hcl
cidrsubnet(local.vnet_cidr, 4, 0)
```

has three arguments:

``` text
cidrsubnet(prefix, newbits, netnum)
```

-   `prefix`: the starting network CIDR.
-   `newbits`: how many additional network bits to add to the prefix.
-   `netnum`: which resulting subnet to calculate, starting at zero.

For a `/16` network with `newbits = 4`:

\[ 16 + 4 = 20 \]

The resulting subnet prefix is `/20`.

A `/20` contains:

\[ 2\^{32-20} = 4,096 \]

total IPv4 addresses.

## 4. What the four calculated subnets look like

The VNet address space is `10.20.0.0/16`. Adding four subnet bits
creates sixteen possible `/20` networks. This practical uses the first
four:

  Purpose        `netnum` Calculated CIDR
  ------------ ---------- -----------------
  Web                   0 `10.20.0.0/20`
  App                   1 `10.20.16.0/20`
  Data                  2 `10.20.32.0/20`
  Management            3 `10.20.48.0/20`

Each subnet has 4,096 total addresses. Azure reserves five IP addresses
in each subnet, so the number available for resources is 4,091.

The subnet ranges do not overlap.

------------------------------------------------------------------------

## 5. Project files

Create a directory with these files:

``` text
terraform-cidr-functions-demo/
├── main.tf
├── variables.tf
└── outputs.tf
```

This project uses Azure CLI authentication. The subscription ID is
supplied to the AzureRM provider as a Terraform variable.

------------------------------------------------------------------------

## 6. Walkthrough: `main.tf`

### 6.1 Terraform and provider requirements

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

Explain:

-   `required_version` specifies the compatible Terraform CLI version.
-   `required_providers` declares the AzureRM provider and its allowed
    version range.
-   `provider "azurerm"` configures the Azure provider.
-   `subscription_id` tells the provider which Azure subscription to
    use.
-   `az login` supplies the Azure CLI identity used by the provider in
    this demo.

### 6.2 Input variables

The original configuration declares the subscription ID and Azure
region. Put them in `variables.tf`:

``` hcl
variable "subscription_id" {
  type        = string
  description = "Azure subscription ID."
}

variable "location" {
  type    = string
  default = "Central India"
}
```

The subscription ID is required. The location defaults to Central India
unless overridden.

### 6.3 Local values and CIDR functions

``` hcl
locals {
  vnet_cidr = "10.20.0.0/16"

  subnet_cidrs = {
    web        = cidrsubnet(local.vnet_cidr, 4, 0)
    app        = cidrsubnet(local.vnet_cidr, 4, 1)
    data       = cidrsubnet(local.vnet_cidr, 4, 2)
    management = cidrsubnet(local.vnet_cidr, 4, 3)
  }

  example_host_ip = cidrhost(local.subnet_cidrs.web, 10)
}
```

#### A. `vnet_cidr`

``` hcl
vnet_cidr = "10.20.0.0/16"
```

This is the parent address range assigned to the Azure VNet.

#### B. `cidrsubnet()`

``` hcl
web = cidrsubnet(local.vnet_cidr, 4, 0)
```

Terraform takes the parent `/16`, adds four subnet bits, and calculates
subnet number zero. The result is:

``` text
10.20.0.0/20
```

The other expressions use subnet numbers 1, 2, and 3:

``` hcl
app        = cidrsubnet(local.vnet_cidr, 4, 1)
data       = cidrsubnet(local.vnet_cidr, 4, 2)
management = cidrsubnet(local.vnet_cidr, 4, 3)
```

Results:

``` text
web        = 10.20.0.0/20
app        = 10.20.16.0/20
data       = 10.20.32.0/20
management = 10.20.48.0/20
```

The `subnet_cidrs` local is a map. Its keys (`web`, `app`, `data`, and
`management`) identify the purpose of each calculated CIDR.

#### C. `cidrhost()`

``` hcl
example_host_ip = cidrhost(local.subnet_cidrs.web, 10)
```

The function signature is:

``` text
cidrhost(prefix, hostnum)
```

-   `prefix` is the subnet CIDR.
-   `hostnum` is the numerical offset within that CIDR.

For the web subnet:

``` text
cidrhost("10.20.0.0/20", 10)
```

The result is:

``` text
10.20.0.10
```

This is an example calculated IP address. The practical does not assign
that IP to a VM or network interface.

**Azure note:** Azure reserves the first four addresses and the last
address in each subnet. `10.20.0.10` is not among those reserved
addresses.

### 6.4 Resource Group

``` hcl
resource "azurerm_resource_group" "network" {
  name     = "tf-functions-network-rg"
  location = var.location

  tags = {
    environment = "training"
    managed_by  = "Terraform"
  }
}
```

This creates the Resource Group that will contain the VNet and subnets.

The Terraform resource address is:

``` text
azurerm_resource_group.network
```

### 6.5 Virtual Network

``` hcl
resource "azurerm_virtual_network" "demo" {
  name                = "tf-functions-vnet"
  address_space       = [local.vnet_cidr]
  location            = azurerm_resource_group.network.location
  resource_group_name = azurerm_resource_group.network.name

  tags = {
    purpose    = "CIDR function demonstration"
    managed_by = "Terraform"
  }
}
```

The VNet uses the CIDR stored in `local.vnet_cidr`.

The references to the Resource Group name and location create an
implicit dependency. Terraform knows the Resource Group must exist
before creating the VNet.

### 6.6 Create four subnets using `for_each`

``` hcl
resource "azurerm_subnet" "demo" {
  for_each = local.subnet_cidrs

  name                 = "${each.key}-snet"
  resource_group_name  = azurerm_resource_group.network.name
  virtual_network_name = azurerm_virtual_network.demo.name
  address_prefixes     = [each.value]
}
```

This is an important Terraform concept.

`for_each` iterates over the `subnet_cidrs` map:

-   `each.key` is the map key: `web`, `app`, `data`, or `management`.
-   `each.value` is the calculated CIDR for that key.

Terraform creates four subnet instances:

``` text
azurerm_subnet.demo["web"]
azurerm_subnet.demo["app"]
azurerm_subnet.demo["data"]
azurerm_subnet.demo["management"]
```

This avoids writing four nearly identical resource blocks.

------------------------------------------------------------------------

## 7. Walkthrough: `outputs.tf`

``` hcl
output "resource_group_name" {
  value = azurerm_resource_group.network.name
}

output "vnet_address_space" {
  value = azurerm_virtual_network.demo.address_space
}

output "calculated_subnet_cidrs" {
  value = local.subnet_cidrs
}

output "created_subnet_ids" {
  value = {
    for key, subnet in azurerm_subnet.demo :
    key => subnet.id
  }
}

output "example_host_ip" {
  value       = local.example_host_ip
  description = "Host offset 10 within the calculated web subnet."
}
```

Explain each output:

-   `resource_group_name`: displays the created Resource Group name.
-   `vnet_address_space`: displays the VNet address space.
-   `calculated_subnet_cidrs`: displays the map of calculated CIDRs.
-   `created_subnet_ids`: uses a `for` expression to build a map of
    subnet names to Azure subnet IDs.
-   `example_host_ip`: displays the IP calculated by `cidrhost()`.

The `created_subnet_ids` output is a useful second example of Terraform
expressions: it iterates over the subnet resources and constructs a map.

------------------------------------------------------------------------

## 8. Deploy the practical

### Prerequisites

-   An Azure subscription.
-   Azure CLI installed.
-   Terraform CLI installed.
-   An identity with permission to create Resource Groups, VNets, and
    subnets.

### Step 1: Sign in

``` powershell
az login
```

List available subscriptions:

``` powershell
az account list --output table
```

Select the intended subscription:

``` powershell
az account set --subscription "YOUR-SUBSCRIPTION-ID"
```

Verify the active subscription:

``` powershell
az account show --output table
```

Use the same subscription ID when supplying the Terraform variable.

### Step 2: Supply the subscription ID

You can use a `terraform.tfvars` file:

``` hcl
subscription_id = "YOUR-AZURE-SUBSCRIPTION-ID"
location        = "Central India"
```

Alternatively, pass the subscription ID as an environment variable:

``` powershell
$env:TF_VAR_subscription_id = "YOUR-AZURE-SUBSCRIPTION-ID"
```

Do not configure the same variable with conflicting values in multiple
places.

### Step 3: Initialize Terraform

``` powershell
terraform init
```

This downloads the AzureRM provider and initializes the Terraform
working directory.

### Step 4: Format and validate

``` powershell
terraform fmt -recursive
terraform validate
```

Explain that formatting and validation do not deploy infrastructure.

### Step 5: Review the plan

``` powershell
terraform plan
```

Ask students to identify:

-   One Resource Group.
-   One Virtual Network.
-   Four subnet instances.
-   The calculated CIDR assigned to each subnet.

### Step 6: Apply the configuration

``` powershell
terraform apply
```

Review the plan and type `yes` when prompted.

------------------------------------------------------------------------

## 9. Expected outputs

Run:

``` powershell
terraform output
```

Expected calculated values:

``` text
calculated_subnet_cidrs = {
  "app"        = "10.20.16.0/20"
  "data"       = "10.20.32.0/20"
  "management" = "10.20.48.0/20"
  "web"        = "10.20.0.0/20"
}

example_host_ip = "10.20.0.10"
```

Terraform also displays the Resource Group name, VNet address space, and
Azure subnet IDs. Actual Azure resource IDs are specific to the
subscription and deployment.

------------------------------------------------------------------------

## 10. Verify the deployment in Azure

List the Resource Group:

``` powershell
az group show `
  --name tf-functions-network-rg `
  --output table
```

Show the VNet and its address space:

``` powershell
az network vnet show `
  --resource-group tf-functions-network-rg `
  --name tf-functions-vnet `
  --output table
```

List all subnets:

``` powershell
az network vnet subnet list `
  --resource-group tf-functions-network-rg `
  --vnet-name tf-functions-vnet `
  --output table
```

Students should see four subnets with the calculated prefixes.

------------------------------------------------------------------------

## 11. Classroom exercises

### Exercise A: Change the parent VNet CIDR

Change:

``` hcl
vnet_cidr = "10.20.0.0/16"
```

to:

``` hcl
vnet_cidr = "10.30.0.0/16"
```

Ask students to predict the four new subnet ranges before running:

``` powershell
terraform plan
```

Expected:

``` text
web        = 10.30.0.0/20
app        = 10.30.16.0/20
data       = 10.30.32.0/20
management = 10.30.48.0/20
```

Applying this change updates the VNet address space and subnet prefixes.
Review the plan carefully because changing address prefixes can affect
existing resources and connectivity.

### Exercise B: Increase `newbits`

Change:

``` hcl
cidrsubnet(local.vnet_cidr, 4, 0)
```

to use `newbits = 5` for all four subnets.

The resulting prefix becomes:

\[ 16 + 5 = /21 \]

Each `/21` contains 2,048 total addresses.

For the first four subnet numbers, the expected ranges are:

``` text
10.20.0.0/21
10.20.8.0/21
10.20.16.0/21
10.20.24.0/21
```

### Exercise C: Change the host offset

Change:

``` hcl
example_host_ip = cidrhost(local.subnet_cidrs.web, 10)
```

to:

``` hcl
example_host_ip = cidrhost(local.subnet_cidrs.web, 25)
```

Expected output:

``` text
10.20.0.25
```

Ask students: Does this expression assign the IP to an Azure NIC?

Expected answer: No. It only calculates and outputs an address.

### Exercise D: Add another subnet

Add a new map entry:

``` hcl
subnet_cidrs = {
  web        = cidrsubnet(local.vnet_cidr, 4, 0)
  app        = cidrsubnet(local.vnet_cidr, 4, 1)
  data       = cidrsubnet(local.vnet_cidr, 4, 2)
  management = cidrsubnet(local.vnet_cidr, 4, 3)
  shared     = cidrsubnet(local.vnet_cidr, 4, 4)
}
```

Because the subnet resource uses `for_each`, Terraform creates the
additional subnet without requiring another resource block.

------------------------------------------------------------------------

## 12. Important teaching clarifications

### Does `cidrsubnet()` create an Azure subnet?

No. It calculates a CIDR string. The `azurerm_subnet` resource uses that
string to create the actual Azure subnet.

### Does `cidrhost()` reserve or assign an IP?

No. It calculates an address from a CIDR prefix and host offset. It does
not allocate the address to an Azure network interface.

### Why use `for_each`?

It allows Terraform to create one subnet resource instance for every
entry in the map. Each subnet has a stable key, making the configuration
easier to extend.

### Why use local values?

The VNet CIDR and calculated subnet CIDRs are defined once and reused.
This reduces duplication and makes network calculations easier to
maintain.

### What does Azure reserve in each subnet?

Azure reserves five IP addresses in every subnet. For a `/20`, there are
4,096 total addresses and 4,091 available to Azure resources.

------------------------------------------------------------------------

## 13. Cleanup

When the practical is complete:

``` powershell
terraform destroy
```

Review the destruction plan and confirm when prompted.

This removes the Resource Group and the VNet and subnets managed inside
it.

------------------------------------------------------------------------

## 14. Lecture recap

  Terraform concept     Purpose in this practical
  --------------------- ------------------------------------------------------
  `cidrsubnet()`        Calculates smaller subnet CIDR ranges
  `cidrhost()`          Calculates a host IP at a specified offset
  `locals`              Stores reusable network calculations
  `for_each`            Creates one subnet per map entry
  `each.key`            Provides the subnet purpose/name
  `each.value`          Provides the calculated CIDR
  `for` expression      Builds a map of subnet IDs
  Resource references   Establish dependencies between Azure resources
  `output`              Displays calculated values and deployed resource IDs

**Final takeaway:** Terraform's CIDR functions calculate network values;
Azure resource blocks use those values to create real network
infrastructure. The combination of `cidrsubnet()`, `cidrhost()`,
`for_each`, and `for` expressions makes network configurations easier to
scale and maintain.
