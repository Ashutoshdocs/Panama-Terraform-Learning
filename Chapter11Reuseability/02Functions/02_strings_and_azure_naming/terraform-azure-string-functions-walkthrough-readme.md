# Terraform String and Encoding Functions with Azure Resource Group

## Instructor-led lecture and practical walkthrough

**Practical focus:** Use Terraform's built-in string and encoding
functions to standardize an Azure Resource Group name, transform
application names, replace text, and Base64-encode a sample string.

------------------------------------------------------------------------

## 1. Learning objectives

By the end of this practical, students should be able to:

1.  Explain Terraform variables, locals, resources, and outputs.
2.  Use `join()` to assemble a resource name from multiple parts.
3.  Use `lower()` and `upper()` to standardize text.
4.  Use `replace()` to substitute part of a string.
5.  Use `base64encode()` to encode text.
6.  Apply local values to real Azure resource configuration.
7.  Deploy and verify an Azure Resource Group and inspect its tags and
    outputs.
8.  Distinguish Base64 encoding from encryption.

## 2. Business scenario

An organization wants consistent Azure Resource Group naming across
environments and applications.

For this example:

-   Environment: `PROD`
-   Application: `PaymentsAPI`
-   Location code: `CentralIndia`

The naming convention is:

``` text
<environment>-<application>-<location>-rg
```

The expected Resource Group name is:

``` text
prod-paymentsapi-centralindia-rg
```

Terraform will construct the name using string functions rather than
requiring someone to type the complete name manually.

The practical also demonstrates uppercase, lowercase, replacement, and
Base64 encoding outputs.

------------------------------------------------------------------------

## 3. Project files

Create a directory:

``` text
terraform-azure-string-functions/
├── main.tf
├── variables.tf
├── terraform.tfvars
└── outputs.tf
```

The original configuration can be split into these files. The examples
below keep the same function logic while making the lecture easier to
follow.

------------------------------------------------------------------------

## 4. Walkthrough: `variables.tf`

``` hcl
variable "subscription_id" {
  type        = string
  description = "Azure subscription ID."
}

variable "environment" {
  type    = string
  default = "PROD"
}

variable "application" {
  type    = string
  default = "PaymentsAPI"
}

variable "location_code" {
  type    = string
  default = "CentralIndia"
}

variable "location" {
  type        = string
  description = "Azure region display name used by the Resource Group."
  default     = "Central India"
}
```

### Instructor explanation

-   `subscription_id` selects the Azure subscription for the provider.
-   `environment` identifies the deployment environment.
-   `application` identifies the application or workload.
-   `location_code` is a naming token used in the Resource Group name.
-   `location` is the Azure region value passed to the Resource Group
    resource.

**Important correction for the practical:** Keep `location_code`
separate from `location`. The supplied example uses `var.location_code`
as the Azure Resource Group `location`, while its default is
`CentralIndia`. AzureRM examples commonly use the Azure region display
name `Central India`. A separate naming code avoids mixing a naming
convention with the provider's region value.

If you want to keep the original exact configuration unchanged, ensure
the `location_code` value supplied to the resource is accepted as an
Azure location in your environment. The split shown above is the
recommended teaching version.

------------------------------------------------------------------------

## 5. Walkthrough: `terraform.tfvars`

``` hcl
subscription_id = "YOUR-AZURE-SUBSCRIPTION-ID"

environment  = "PROD"
application  = "PaymentsAPI"
location_code = "CentralIndia"

location = "Central India"
```

Replace the subscription placeholder with an ID accessible to the Azure
CLI identity you will use.

Do not put passwords, client secrets, or other credentials in this file.
This practical does not require an administrator password.

------------------------------------------------------------------------

## 6. Walkthrough: `main.tf`

### 6.1 Terraform and provider configuration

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

-   Terraform must meet the required CLI version.
-   The configuration uses AzureRM provider version 4.x.
-   The provider connects Terraform to Azure.
-   The provider uses the subscription ID supplied through a variable.
-   In this demo, `az login` supplies the Azure CLI authentication
    identity.

### 6.2 Local values: the main learning section

``` hcl
locals {
  resource_group_name = join("-", [
    lower(var.environment),
    lower(var.application),
    lower(replace(var.location_code, " ", "")),
    "rg"
  ])

  name_uppercase = upper(var.application)
  name_lowercase = lower(var.application)
  replaced_value = replace("payments-api-old", "old", "new")
  demo_encoded   = base64encode("Azure Terraform Functions")

  common_tags = {
    environment = lower(var.environment)
    application = var.application
    managed_by  = "Terraform"
    purpose     = "Built-in functions training"
  }
}
```

#### A. `lower()`

``` hcl
lower(var.environment)
```

Converts text to lowercase.

Example:

``` text
PROD -> prod
PaymentsAPI -> paymentsapi
```

In the Resource Group name, this helps standardize naming regardless of
how the input was typed.

#### B. `replace()`

``` hcl
replace(var.location_code, " ", "")
```

Replaces every matching space with an empty string.

Example:

``` text
Central India -> CentralIndia
```

The separate demonstration is:

``` hcl
replace("payments-api-old", "old", "new")
```

Result:

``` text
payments-api-new
```

Explain the three arguments:

``` text
replace(string, substring_to_find, replacement)
```

#### C. `join()`

``` hcl
join("-", [
  lower(var.environment),
  lower(var.application),
  lower(replace(var.location_code, " ", "")),
  "rg"
])
```

`join()` combines a list of strings using the separator supplied as its
first argument.

For the default inputs, Terraform evaluates the list as:

``` text
[
  "prod",
  "paymentsapi",
  "centralindia",
  "rg"
]
```

It then joins the values using a hyphen:

``` text
prod-paymentsapi-centralindia-rg
```

This result is assigned to `local.resource_group_name` and used by the
actual Azure Resource Group resource.

#### D. `upper()`

``` hcl
upper(var.application)
```

Converts the application name to uppercase.

Example:

``` text
PaymentsAPI -> PAYMENTSAPI
```

#### E. `base64encode()`

``` hcl
base64encode("Azure Terraform Functions")
```

Converts the input text into its Base64 representation.

Expected result:

``` text
QXp1cmUgVGVycmFmb3JtIEZ1bmN0aW9ucw==
```

**Important:** Base64 is an encoding format, not encryption. It does not
protect secrets and can be decoded without a key. Never use Base64 as a
way to secure passwords, tokens, or sensitive configuration.

### 6.3 Common tags

``` hcl
common_tags = {
  environment = lower(var.environment)
  application = var.application
  managed_by  = "Terraform"
  purpose     = "Built-in functions training"
}
```

Explain that tags are metadata attached to the Azure Resource Group. The
environment tag is normalized to lowercase using `lower()`.

### 6.4 Azure Resource Group

``` hcl
resource "azurerm_resource_group" "demo" {
  name     = local.resource_group_name
  location = var.location
  tags     = local.common_tags
}
```

This is where the calculated name becomes part of a real Azure resource.

Key points:

-   `name` uses the local value produced by `join()`, `lower()`, and
    `replace()`.
-   `location` uses the Azure region input.
-   `tags` uses the reusable map in `local.common_tags`.

The Terraform resource address is:

``` text
azurerm_resource_group.demo
```

------------------------------------------------------------------------

## 7. Walkthrough: `outputs.tf`

``` hcl
output "resource_group_name" {
  value = azurerm_resource_group.demo.name
}

output "resource_group_id" {
  value = azurerm_resource_group.demo.id
}

output "uppercase_application" {
  value = local.name_uppercase
}

output "lowercase_application" {
  value = local.name_lowercase
}

output "replace_example" {
  value = local.replaced_value
}

output "base64_encoded_demo_text" {
  value       = local.demo_encoded
  description = "Encoding only; not encryption."
}

output "resource_group_tags" {
  value = azurerm_resource_group.demo.tags
}
```

Explain that outputs make values visible after deployment. They do not
create additional Azure resources.

Expected values for the defaults:

  Output                       Expected result
  ---------------------------- ----------------------------------------
  `resource_group_name`        `prod-paymentsapi-centralindia-rg`
  `uppercase_application`      `PAYMENTSAPI`
  `lowercase_application`      `paymentsapi`
  `replace_example`            `payments-api-new`
  `base64_encoded_demo_text`   `QXp1cmUgVGVycmFmb3JtIEZ1bmN0aW9ucw==`

The Resource Group ID is generated by Azure and will be specific to the
subscription and deployment.

------------------------------------------------------------------------

## 8. Full deployment walkthrough

### Prerequisites

-   An Azure subscription.
-   Azure CLI installed.
-   Terraform CLI installed.
-   Permission to create Resource Groups in the selected subscription.

### Step 1: Sign in to Azure

``` powershell
az login
```

List subscriptions:

``` powershell
az account list --output table
```

Select the subscription:

``` powershell
az account set --subscription "YOUR-AZURE-SUBSCRIPTION-ID"
```

Verify:

``` powershell
az account show --output table
```

Make sure the active subscription matches `subscription_id` in
`terraform.tfvars`.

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

Explain:

-   `fmt` formats the HCL files.
-   `validate` checks configuration syntax and consistency.
-   Neither command creates Azure resources.

### Step 4: Review the plan

``` powershell
terraform plan
```

Ask students to identify the calculated Resource Group name in the
planned resource.

### Step 5: Deploy

``` powershell
terraform apply
```

Review the plan and type `yes` when prompted.

### Step 6: Display outputs

``` powershell
terraform output
```

Compare the actual output with the expected values in the outputs
section.

------------------------------------------------------------------------

## 9. Verify the Resource Group in Azure

Show the Resource Group:

``` powershell
az group show `
  --name prod-paymentsapi-centralindia-rg `
  --output json
```

Show only its tags:

``` powershell
az group show `
  --name prod-paymentsapi-centralindia-rg `
  --query tags `
  --output json
```

List Resource Groups:

``` powershell
az group list --output table
```

Students should see the Resource Group created with the calculated name
and tags.

------------------------------------------------------------------------

## 10. Classroom experiments

Change the input values in `terraform.tfvars`, run `terraform plan`, and
predict the Resource Group name before applying.

### Exercise A: Change the environment

``` hcl
environment = "DEV"
```

Expected name:

``` text
dev-paymentsapi-centralindia-rg
```

### Exercise B: Change the application

``` hcl
application = "OrderService"
```

Expected name:

``` text
prod-orderservice-centralindia-rg
```

### Exercise C: Change the location code

``` hcl
location_code = "West Europe"
```

Expected name:

``` text
prod-paymentsapi-westeurope-rg
```

The Azure region itself remains `Central India` unless the separate
`location` variable is changed too. This is why the naming code and
Azure location are separate inputs.

### Exercise D: Change the replacement example

Change:

``` hcl
replaced_value = replace("payments-api-old", "old", "new")
```

to:

``` hcl
replaced_value = replace("orders-api-test", "test", "prod")
```

Expected result:

``` text
orders-api-prod
```

### Exercise E: Encode another message

Change:

``` hcl
demo_encoded = base64encode("Azure Terraform Functions")
```

to:

``` hcl
demo_encoded = base64encode("Terraform Training")
```

Run `terraform plan` and inspect the output value. Remind students that
the result is encoding, not encryption.

------------------------------------------------------------------------

## 11. Important teaching clarifications

### Does `join()` create an Azure resource?

No. It combines strings. Its result is used as the Resource Group name
by the Azure resource block.

### Does `lower()` change the original variable?

No. It returns a lowercase string for that expression. The input
variable itself is not modified.

### Does `replace()` replace only the first match?

Terraform's `replace()` replaces occurrences of the requested substring
in the input string. For this example, the target substring `old` occurs
once.

### Is Base64 secure encryption?

No. Base64 is reversible encoding. Anyone can decode it. It must not be
used to protect secrets.

### Why use locals?

Locals allow calculated values to be defined once and reused. Here, the
calculated Resource Group name and common tags are referenced by the
resource.

### Does changing the Resource Group name replace the resource?

A Resource Group name is an identity property. Changing it generally
causes Terraform to replace the Resource Group rather than rename it in
place. Review the plan carefully before applying. If the Resource Group
contains resources, deleting it can have a significant impact.

------------------------------------------------------------------------

## 12. Cleanup

When the practical is complete:

``` powershell
terraform destroy
```

Review the destruction plan and confirm when prompted.

This deletes the Resource Group managed by this configuration.

------------------------------------------------------------------------

## 13. Lecture recap

  -----------------------------------------------------------------------
  Function                Purpose                 Practical use
  ----------------------- ----------------------- -----------------------
  `join()`                Combines a list of      Builds the Resource
                          strings with a          Group name
                          separator               

  `lower()`               Converts text to        Normalizes environment
                          lowercase               and application names

  `upper()`               Converts text to        Produces an uppercase
                          uppercase               application label

  `replace()`             Replaces matching text  Removes spaces from a
                                                  location code and
                                                  changes sample text

  `base64encode()`        Encodes text as Base64  Demonstrates encoding
                                                  and output inspection
  -----------------------------------------------------------------------

**Final takeaway:** Terraform string functions help standardize naming,
transform input values, and generate reusable configuration. In this
practical, the calculated Resource Group name is used directly to create
a real Azure resource, while the other function results are displayed as
outputs.
