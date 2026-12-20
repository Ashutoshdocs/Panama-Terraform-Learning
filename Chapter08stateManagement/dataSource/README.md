# Terraform Azure Data Source Demo

## 1. Practical objective

In this practical, Terraform reads an **already existing Azure Resource Group** by using a Terraform **data source**, and then creates a new **Azure Storage Account** inside that Resource Group.

This practical teaches the difference between:

- **Data source:** Reads information about an existing resource. It does not create or manage that resource.
- **Resource block:** Creates, updates, and manages a resource through Terraform.

### Expected architecture

```text
Existing Azure Resource Group
          |
          | Read by Terraform data source
          v
data.azurerm_resource_group.existing_rg
          |
          | Supplies Resource Group name and location
          v
azurerm_storage_account.storage
          |
          v
New Azure Storage Account
(created inside the existing Resource Group)
```

> Important: The Resource Group must exist before you run this practical. Terraform will not create it.

---

## 2. Project files

```text
terraform-azure-data-source-demo/
├── data.tf
├── main.tf
├── outputs.tf
├── providers.tf
├── variables.tf
├── terraform.tfvars
├── terraform.tfvars.example
├── .gitignore
└── README.md
```

| File | Purpose |
|---|---|
| `providers.tf` | Declares Terraform and the AzureRM provider |
| `variables.tf` | Declares input variables, including the Azure subscription ID |
| `terraform.tfvars` | Supplies values for the variables |
| `data.tf` | Reads the existing Azure Resource Group |
| `main.tf` | Creates the Storage Account |
| `outputs.tf` | Displays the Resource Group and Storage Account details |

Terraform automatically loads `.tf` files in the working directory. The filenames are organized by purpose; Terraform does not require these exact filenames.

---

## 3. Prerequisites

Install the following:

1. Terraform CLI (version 1.5 or later).
2. Azure CLI.
3. An Azure subscription.
4. An existing Azure Resource Group.
5. An identity with permission to read the Resource Group and create/manage Storage Accounts in it.

Check the installations:

```bash
terraform version
az version
```

### Sign in to Azure

```bash
az login
```

If you have multiple subscriptions, list them:

```bash
az account list --output table
```

Select the correct subscription:

```bash
az account set --subscription "<SUBSCRIPTION_ID>"
```

Get its ID:

```bash
az account show --query id --output tsv
```

Copy that value into `subscription_id` in `terraform.tfvars`. The AzureRM 4.x provider configuration in this project explicitly uses this subscription ID.

Verify the active subscription:

```bash
az account show --output table
```

Terraform's AzureRM provider can use the Azure CLI authentication context for this local demonstration. For automated environments, use an appropriately configured service principal or workload identity.

---

## 4. STEP 1 — Create or verify the existing Resource Group

For this demo, the `terraform.tfvars` file uses:

```hcl
resource_group_name = "firewalltest"
```

Check whether it exists:

```bash
az group show --name firewalltest --output table
```

If it does not exist, create it for the practical:

```bash
az group create \
  --name firewalltest \
  --location centralindia
```

You can use another location if required. The Storage Account will inherit the location returned by the Resource Group data source.

Verify again:

```bash
az group show --name firewalltest \
  --query "{name:name,location:location,id:id}" \
  --output table
```

---

## 5. STEP 2 — Understand the input variables

Open `variables.tf`:

```hcl
variable "resource_group_name" {
  description = "Name of the existing Azure Resource Group."
  type        = string
}

variable "storage_account_name" {
  description = "Globally unique Azure Storage Account name."
  type        = string
}
```

The variables allow us to reuse the same Terraform configuration with different Resource Group and Storage Account names.

Open `terraform.tfvars`:

```hcl
subscription_id      = "YOUR_SUBSCRIPTION_ID"
resource_group_name  = "firewalltest"
storage_account_name = "tfdsdemo2026abc"
environment          = "demo"
```

**Important:** Azure Storage Account names must be globally unique across Azure, 3–24 characters long, and contain only lowercase letters and numbers. Change the example name if it is already taken.

---

## 6. STEP 3 — Understand the Data Source

Open `data.tf`:

```hcl
data "azurerm_resource_group" "existing_rg" {
  name = var.resource_group_name
}
```

Breakdown:

| Expression | Meaning |
|---|---|
| `data` | Declares a Terraform data source |
| `azurerm_resource_group` | AzureRM data source type |
| `existing_rg` | Local Terraform reference name |
| `var.resource_group_name` | Resource Group name supplied through a variable |

Terraform uses this data source to look up the existing Resource Group.

It can then access attributes such as:

```hcl
data.azurerm_resource_group.existing_rg.name
data.azurerm_resource_group.existing_rg.location
data.azurerm_resource_group.existing_rg.id
```

### Teaching point

Compare these two blocks:

**Data source — reads an existing Resource Group**

```hcl
data "azurerm_resource_group" "existing_rg" {
  name = var.resource_group_name
}
```

**Resource — creates a new Resource Group**

```hcl
resource "azurerm_resource_group" "example" {
  name     = "my-new-rg"
  location = "Central India"
}
```

The first block does not create the Resource Group. The second block does.

Do not add the second block to this practical unless you intentionally want to change the exercise.

---

## 7. STEP 4 — Understand the Storage Account resource

Open `main.tf`:

```hcl
resource "azurerm_storage_account" "storage" {
  name                     = var.storage_account_name
  resource_group_name      = data.azurerm_resource_group.existing_rg.name
  location                 = data.azurerm_resource_group.existing_rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
}
```

Notice these two references:

```hcl
resource_group_name = data.azurerm_resource_group.existing_rg.name
location            = data.azurerm_resource_group.existing_rg.location
```

Terraform gets both values from the existing Resource Group.

This creates an implicit dependency: Terraform must read the Resource Group data source before it can create the Storage Account.

### Storage Account configuration

| Property | Value | Meaning |
|---|---|---|
| Account tier | Standard | Standard performance tier |
| Replication | LRS | Locally redundant storage |
| HTTPS only | true | Requires secure HTTPS traffic |
| Minimum TLS | TLS 1.2 | Minimum TLS version |
| Public nested items | false | Prevents anonymous public access to containers/blobs |

---

## 8. STEP 5 — Initialize Terraform

Run all commands from the project directory.

```bash
terraform init
```

What happens?

- Terraform initializes the working directory.
- The AzureRM provider is downloaded.
- Provider requirements are checked.
- The `.terraform` directory and dependency lock file are created.

Expected result: Terraform initialization completes successfully.

---

## 9. STEP 6 — Validate the configuration

```bash
terraform validate
```

This checks the Terraform configuration for syntax and internal consistency.

Expected result:

```text
Success! The configuration is valid.
```

---

## 10. STEP 7 — Format the configuration

```bash
terraform fmt -recursive
```

This formats the Terraform files using standard Terraform formatting rules.

---

## 11. STEP 8 — Generate an execution plan

```bash
terraform plan
```

Terraform will:

1. Read the existing Resource Group.
2. Retrieve its name and location.
3. Calculate the Storage Account configuration.
4. Show the proposed changes.

You should see a plan containing a new Storage Account resource.

Look for an output similar to:

```text
Plan: 1 to add, 0 to change, 0 to destroy.
```

The Resource Group should not appear as a resource to be created.

If the Storage Account name is already in use, choose another globally unique name in `terraform.tfvars` and run the plan again.

---

## 12. STEP 9 — Apply the configuration

```bash
terraform apply
```

Review the plan and enter:

```text
yes
```

Terraform will create the Storage Account inside the existing Resource Group.

You can also save a plan first:

```bash
terraform plan -out=tfplan
terraform apply tfplan
```

---

## 13. STEP 10 — Verify in Azure

### Using Terraform outputs

```bash
terraform output
```

Individual outputs:

```bash
terraform output resource_group_name
terraform output resource_group_location
terraform output storage_account_name
terraform output storage_account_id
terraform output primary_blob_endpoint
```

### Using Azure CLI

Verify the Storage Account:

```bash
az storage account show \
  --name "<YOUR_STORAGE_ACCOUNT_NAME>" \
  --resource-group firewalltest \
  --output table
```

List Storage Accounts in the Resource Group:

```bash
az storage account list \
  --resource-group firewalltest \
  --output table
```

### Using Azure Portal

1. Open the Azure Portal.
2. Search for **Resource Groups**.
3. Open `firewalltest`.
4. Open the **Resources** section.
5. Find the newly created Storage Account.
6. Open it and inspect its configuration.

---

## 14. STEP 11 — Understand Terraform State

Run:

```bash
terraform state list
```

You should see the managed Storage Account:

```text
azurerm_storage_account.storage
```

The existing Resource Group is read through a data source. It is not a Terraform-managed resource in this configuration.

You can inspect the Storage Account state:

```bash
terraform state show azurerm_storage_account.storage
```

You can also inspect the data source information in the state:

```bash
terraform state show data.azurerm_resource_group.existing_rg
```

Terraform state may contain sensitive information. Do not commit state files to Git or share them publicly.

---

## 15. STEP 12 — Modify the Resource Group variable

This is a useful classroom exercise.

Change the Resource Group name in `terraform.tfvars` to another existing Resource Group:

```hcl
resource_group_name = "another-existing-rg"
```

Keep a globally unique Storage Account name.

Run:

```bash
terraform plan
```

Observe that Terraform now reads the other Resource Group and proposes to update the Storage Account's Resource Group/location configuration.

**Warning:** Moving a Storage Account between Resource Groups or locations is not generally an in-place operation. Terraform may propose replacement. Review the plan carefully and do not apply unless you intend to perform that change.

For a clean second demonstration, use a new Storage Account name and a separate copy of the project, or destroy the first demo Storage Account before proceeding.

---

## 16. STEP 13 — Destroy the demo resource

When the practical is complete:

```bash
terraform destroy
```

Review the proposed destruction and enter:

```text
yes
```

This configuration manages the Storage Account, not the existing Resource Group. Therefore, Terraform should destroy the Storage Account but leave the Resource Group intact.

Verify:

```bash
az group show --name firewalltest --output table
```

The Resource Group should still exist.

> Do not manually delete the Resource Group if it contains other resources or workloads.

---

## 17. Common errors and troubleshooting

### Error 1: Resource Group not found

Possible cause: Incorrect Resource Group name or wrong subscription.

Check:

```bash
az account show --output table
az group list --output table
```

Correct the subscription or `resource_group_name` value.

### Error 2: Storage Account name already exists

Azure Storage Account names are globally unique.

Change:

```hcl
storage_account_name = "anotherunique123"
```

The new name must satisfy Azure's naming rules.

### Error 3: Authorization failed

The signed-in identity may not have permission to read the Resource Group or create the Storage Account.

Check the active identity:

```bash
az account show
```

Ask the subscription administrator to assign the necessary permissions at an appropriate scope.

### Error 4: Provider initialization issue

Run:

```bash
terraform init -upgrade
```

This refreshes provider selection within the configured version constraints. Review the provider lock-file changes before committing them.

### Error 5: Wrong Azure subscription

Check:

```bash
az account list --output table
```

Select the intended subscription:

```bash
az account set --subscription "<SUBSCRIPTION_ID>"
```

Then rerun the Terraform plan.

---

## 18. Classroom questions

1. What is a Terraform data source?
2. Does a data source create an Azure Resource Group?
3. What is the difference between `data` and `resource`?
4. How does Terraform retrieve the Resource Group location?
5. Why are we using `var.resource_group_name`?
6. What happens if the Resource Group does not exist?
7. Why must the Storage Account name be globally unique?
8. Why does Terraform read the data source before creating the Storage Account?
9. Will `terraform destroy` delete the existing Resource Group?
10. What is the purpose of Terraform state?

## 19. Final command revision

```bash
# Sign in
az login

# Select subscription
az account set --subscription "<SUBSCRIPTION_ID>"

# Initialize
terraform init

# Format
terraform fmt -recursive

# Validate
terraform validate

# Plan
terraform plan

# Apply
terraform apply

# View outputs
terraform output

# Inspect state
terraform state list

# Destroy demo resource
terraform destroy
```

## 20. Expected learning outcome

After completing this practical, students should understand how Terraform can integrate with resources that already exist in Azure.

The key concept is:

**Data Source = Read existing resource**

**Resource Block = Create and manage resource**

This is especially useful in real-world Terraform projects where teams already have Resource Groups, VNets, subnets, Key Vaults, and other shared infrastructure that new deployments need to reference rather than recreate.
