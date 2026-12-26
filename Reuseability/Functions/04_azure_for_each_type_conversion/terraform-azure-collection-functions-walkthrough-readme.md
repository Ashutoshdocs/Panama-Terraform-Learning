# Terraform Collection and Type Conversion Functions with Azure Subnets

## Instructor-led lecture and practical walkthrough

**Practical focus:** Use Terraform `toset()`, `tomap()`, `tolist()`, and
`tostring()` with Azure subnet deployment. Demonstrate how duplicate
subnet names are removed and how `for_each` creates one subnet per
unique map key.

------------------------------------------------------------------------

## 1. Learning objectives

By the end of this practical, students should be able to:

1.  Understand Terraform collection types: list, set, and map.
2.  Explain the difference between a list and a set, especially
    duplicate handling.
3.  Use `toset()` to remove duplicate values.
4.  Use `tomap()` to define a map of subnet names to CIDR prefixes.
5.  Use `tolist()` to convert a set into a list and understand that set
    ordering is not guaranteed.
6.  Use `tostring()` to convert a number to text.
7.  Use `for_each` with a map to create Azure subnets.
8.  Verify the created Azure networking resources and Terraform outputs.

## 2. Business scenario

A network team receives a list of subnet names:

``` hcl
["web", "app", "web", "data"]
```

The list contains `web` twice. A subnet name should identify one subnet,
so duplicate names must not create duplicate Azure subnet resources.

Terraform will:

1.  Convert the list into a set using `toset()`.
2.  Use a map to associate each unique subnet name with a CIDR prefix.
3.  Use `for_each` to create one Azure subnet for each map entry.
4.  Convert the set to a list using `tolist()` for demonstration.
5.  Convert a number to a string using `tostring()`.

Expected unique subnet names:

``` text
web
app
data
```

Expected Azure subnets:

  Subnet name   CIDR
  ------------- ----------------
  `web-snet`    `10.30.1.0/24`
  `app-snet`    `10.30.2.0/24`
  `data-snet`   `10.30.3.0/24`

## 3. Understand Terraform collection types

### List

A list is an ordered collection. It can contain duplicate values.

``` hcl
subnet_names = ["web", "app", "web", "data"]
```

The duplicate `web` value remains in the list.

### Set

A set contains unique values. Duplicate entries are removed, and set
ordering is not guaranteed.

``` hcl
unique_subnet_names = toset(var.subnet_names)
```

The resulting set contains:

``` text
web
app
data
```

The order shown is illustrative; do not rely on it.

### Map

A map stores values under unique keys. In this practical, the key is the
subnet name and the value is its CIDR prefix.

``` hcl
subnet_prefixes = tomap({
  web  = "10.30.1.0/24"
  app  = "10.30.2.0/24"
  data = "10.30.3.0/24"
})
```

Conceptually:

``` text
web  -> 10.30.1.0/24
app  -> 10.30.2.0/24
data -> 10.30.3.0/24
```

------------------------------------------------------------------------

## 4. Project files

Create this project structure:

``` text
terraform-azure-collection-functions/
├── main.tf
├── variables.tf
├── terraform.tfvars
└── outputs.tf
```

The files below separate inputs, resources and outputs for a clear
classroom walkthrough.

------------------------------------------------------------------------

## 5. Walkthrough: `variables.tf`

``` hcl
variable "subscription_id" {
  type        = string
  description = "Azure subscription ID."
}

variable "location" {
  type    = string
  default = "Central India"
}

variable "subnet_names" {
  description = "Desired subnet names; duplicate entries demonstrate toset()."
  type        = list(string)
  default     = ["web", "app", "web", "data"]
}
```

### Instructor explanation

-   `subscription_id` identifies the Azure subscription.
-   `location` specifies the Azure region.
-   `subnet_names` is a list of strings.
-   The list intentionally includes `web` twice to demonstrate duplicate
    removal.

Ask students: **Will Terraform create two web subnets from this list?**

Expected answer: No. The list is converted to a set before the
`for_each` map is built.

------------------------------------------------------------------------

## 6. Walkthrough: `terraform.tfvars`

``` hcl
subscription_id = "YOUR-AZURE-SUBSCRIPTION-ID"

location = "Central India"

subnet_names = ["web", "app", "web", "data"]
```

Replace the subscription placeholder with an Azure subscription
accessible to the identity used by Azure CLI.

------------------------------------------------------------------------

## 7. Walkthrough: `main.tf`

### 7.1 Terraform and provider configuration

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

-   Terraform CLI version must meet the declared constraint.
-   AzureRM provider version is constrained to the 4.x major version.
-   The provider uses the subscription ID supplied as a variable.
-   In this practical, `az login` supplies the Azure CLI authentication
    identity.

### 7.2 Local values and conversion functions

``` hcl
locals {
  unique_subnet_names = toset(var.subnet_names)

  subnet_prefixes = tomap({
    web  = "10.30.1.0/24"
    app  = "10.30.2.0/24"
    data = "10.30.3.0/24"
  })

  unique_names_as_list = tolist(local.unique_subnet_names)
  training_number_text = tostring(12345)
}
```

#### A. `toset()`

``` hcl
unique_subnet_names = toset(var.subnet_names)
```

Converts the list to a set.

Input:

``` text
["web", "app", "web", "data"]
```

Result contains these unique values:

``` text
web
app
data
```

The duplicate is removed because a set stores unique values. Set order
is not guaranteed.

#### B. `tomap()`

``` hcl
subnet_prefixes = tomap({
  web  = "10.30.1.0/24"
  app  = "10.30.2.0/24"
  data = "10.30.3.0/24"
})
```

Converts the object into a map whose keys identify subnet names and
whose values contain CIDR prefixes.

Explain that the map is useful because each subnet needs two related
pieces of information: a stable name and its address prefix.

#### C. `tolist()`

``` hcl
unique_names_as_list = tolist(local.unique_subnet_names)
```

Converts the set back into a list.

Important: converting a set to a list does not restore the original list
order. Students should not rely on a particular order when the source is
a set.

#### D. `tostring()`

``` hcl
training_number_text = tostring(12345)
```

Converts the number `12345` into the string `"12345"`.

This is a simple type-conversion demonstration. The result is text, not
a numeric value.

### 7.3 Resource Group

``` hcl
resource "azurerm_resource_group" "demo" {
  name     = "tf-functions-foreach-rg"
  location = var.location
}
```

This creates the Resource Group that contains the VNet and subnets.

Terraform resource address:

``` text
azurerm_resource_group.demo
```

### 7.4 Virtual Network

``` hcl
resource "azurerm_virtual_network" "demo" {
  name                = "tf-functions-foreach-vnet"
  address_space       = ["10.30.0.0/16"]
  location            = azurerm_resource_group.demo.location
  resource_group_name = azurerm_resource_group.demo.name
}
```

The VNet has the address space `10.30.0.0/16`.

The references to the Resource Group create an implicit dependency, so
Terraform creates the Resource Group before the VNet.

### 7.5 Create subnets using `for_each`

``` hcl
resource "azurerm_subnet" "demo" {
  for_each = {
    for subnet_name in local.unique_subnet_names :
    subnet_name => local.subnet_prefixes[subnet_name]
  }

  name                 = "${each.key}-snet"
  resource_group_name  = azurerm_resource_group.demo.name
  virtual_network_name = azurerm_virtual_network.demo.name
  address_prefixes     = [each.value]
}
```

This is the central resource example.

First, the `for` expression iterates over the unique subnet names and
constructs a map:

``` hcl
{
  web  = "10.30.1.0/24"
  app  = "10.30.2.0/24"
  data = "10.30.3.0/24"
}
```

Then `for_each` creates one subnet resource for each map entry.

-   `each.key` is the subnet name.
-   `each.value` is its CIDR prefix.

Terraform resource instances:

``` text
azurerm_subnet.demo["web"]
azurerm_subnet.demo["app"]
azurerm_subnet.demo["data"]
```

The keys are stable identifiers for the instances.

**Why use a map instead of only a list?** Each subnet needs both a name
and an associated CIDR. A map provides the relationship directly.

------------------------------------------------------------------------

## 8. Walkthrough: `outputs.tf`

``` hcl
output "input_subnet_names" {
  value = var.subnet_names
}

output "unique_subnet_names" {
  value = local.unique_subnet_names
}

output "unique_names_as_list" {
  value       = local.unique_names_as_list
  description = "List conversion from a set; ordering is not guaranteed."
}

output "training_number_as_string" {
  value = local.training_number_text
}

output "created_subnet_ids" {
  value = {
    for key, subnet in azurerm_subnet.demo :
    key => subnet.id
  }
}
```

Explain each output:

-   `input_subnet_names`: shows the original list, including the
    duplicate.
-   `unique_subnet_names`: shows the set after duplicate removal.
-   `unique_names_as_list`: shows the set converted back to a list;
    order is not guaranteed.
-   `training_number_as_string`: shows the string conversion result.
-   `created_subnet_ids`: uses a `for` expression to create a map of
    subnet keys to Azure subnet IDs.

------------------------------------------------------------------------

## 9. Full deployment walkthrough

### Prerequisites

-   An Azure subscription.
-   Azure CLI installed.
-   Terraform CLI installed.
-   Permission to create Resource Groups, VNets and subnets.

### Step 1: Sign in to Azure

``` powershell
az login
```

List available subscriptions:

``` powershell
az account list --output table
```

Select the intended subscription:

``` powershell
az account set --subscription "YOUR-AZURE-SUBSCRIPTION-ID"
```

Verify:

``` powershell
az account show --output table
```

Ensure the active subscription matches the ID in `terraform.tfvars`.

### Step 2: Initialize Terraform

``` powershell
terraform init
```

This downloads the AzureRM provider and initializes the working
directory.

### Step 3: Format and validate

``` powershell
terraform fmt -recursive
terraform validate
```

Explain that these commands format and validate the configuration; they
do not deploy resources.

### Step 4: Review the plan

``` powershell
terraform plan
```

Ask students to count the planned subnet resources. There should be
three, not four, because the duplicate `web` entry is removed.

### Step 5: Deploy

``` powershell
terraform apply
```

Review the plan and type `yes` when prompted.

### Step 6: Inspect outputs

``` powershell
terraform output
```

Expected conceptual results:

``` text
input_subnet_names = [
  "web",
  "app",
  "web",
  "data",
]

unique_subnet_names = toset([
  "app",
  "data",
  "web",
])

training_number_as_string = "12345"
```

The exact order shown for set-derived values can vary. The output also
contains the created Azure subnet IDs.

------------------------------------------------------------------------

## 10. Verify resources in Azure

List the Resource Group:

``` powershell
az group show `
  --name tf-functions-foreach-rg `
  --output table
```

Show the VNet:

``` powershell
az network vnet show `
  --resource-group tf-functions-foreach-rg `
  --name tf-functions-foreach-vnet `
  --output table
```

List subnets:

``` powershell
az network vnet subnet list `
  --resource-group tf-functions-foreach-rg `
  --vnet-name tf-functions-foreach-vnet `
  --output table
```

Students should see three subnets:

``` text
web-snet   10.30.1.0/24
app-snet   10.30.2.0/24
data-snet  10.30.3.0/24
```

------------------------------------------------------------------------

## 11. Classroom exercises

### Exercise A: Remove the duplicate from the input

Change:

``` hcl
subnet_names = ["web", "app", "web", "data"]
```

to:

``` hcl
subnet_names = ["web", "app", "data"]
```

Ask students whether the number of subnet resources changes.

Expected answer: No. Both inputs produce the same unique set and
therefore the same three subnet instances.

### Exercise B: Add a new subnet

Add a matching CIDR entry to the map:

``` hcl
subnet_prefixes = tomap({
  web     = "10.30.1.0/24"
  app     = "10.30.2.0/24"
  data    = "10.30.3.0/24"
  shared  = "10.30.4.0/24"
})
```

Then add `"shared"` to `subnet_names`.

Expected: Terraform plans one additional subnet, `shared-snet`.

### Exercise C: Demonstrate a missing map key

Add `"management"` to `subnet_names` but do not add a `management` entry
to `subnet_prefixes`.

Ask students to predict what happens.

Expected: Terraform cannot find the requested map key when evaluating
`local.subnet_prefixes[subnet_name]`. Add the matching key and CIDR to
correct it.

### Exercise D: Change the number conversion

Change:

``` hcl
training_number_text = tostring(12345)
```

to:

``` hcl
training_number_text = tostring(98765)
```

Expected output:

``` text
"98765"
```

The output remains a string.

### Exercise E: Compare list and set

Temporarily output both:

``` hcl
output "original_list" {
  value = var.subnet_names
}

output "deduplicated_set" {
  value = toset(var.subnet_names)
}
```

Ask students to compare duplicate handling and ordering.

------------------------------------------------------------------------

## 12. Important teaching clarifications

### Does `toset()` change the original variable?

No. It creates a set value from the input list. The original variable
remains a list and retains its duplicates.

### Is set ordering guaranteed?

No. A set is an unordered collection. Do not use its displayed order as
an identifier or rely on it for resource naming.

### Why use a map with `for_each`?

The map provides stable keys and associates each subnet name with its
CIDR. Terraform tracks each subnet by its key, for example
`azurerm_subnet.demo["web"]`.

### Does `tomap()` create an Azure resource?

No. It converts a value into a map. The Azure subnet resource uses the
map values to create infrastructure.

### Does `tostring()` make a value numeric?

No. It converts the value to text. For example, `"12345"` is a string,
whereas `12345` is a number.

### What if the same subnet name appears twice?

The input list can contain duplicates, but `toset()` removes them before
the `for_each` map is built. Only one subnet instance is created for
that unique name.

------------------------------------------------------------------------

## 13. Cleanup

When the practical is complete:

``` powershell
terraform destroy
```

Review the destruction plan and confirm when prompted.

This removes the Resource Group and the networking resources managed by
this configuration.

------------------------------------------------------------------------

## 14. Lecture recap

  -----------------------------------------------------------------------
  Function / feature                  Purpose in this practical
  ----------------------------------- -----------------------------------
  `toset()`                           Removes duplicate subnet names

  `tomap()`                           Represents subnet name-to-CIDR
                                      mappings

  `tolist()`                          Converts a set into a list

  `tostring()`                        Converts a number into text

  `for_each`                          Creates one subnet for each map
                                      entry

  `for` expression                    Builds the map used by `for_each`
                                      and the subnet ID output

  `each.key`                          Provides the subnet name

  `each.value`                        Provides the subnet CIDR

  Outputs                             Display input, converted values and
                                      created subnet IDs
  -----------------------------------------------------------------------

**Final takeaway:** Terraform collection functions help transform input
data into a shape that is suitable for resource creation. In this
practical, `toset()` removes duplicate names, `tomap()` associates names
with CIDRs, and `for_each` turns those unique map entries into real
Azure subnet resources.
