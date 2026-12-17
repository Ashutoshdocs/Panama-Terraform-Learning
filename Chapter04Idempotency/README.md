# Terraform Idempotency Demo – Azure Resource Group

A beginner-friendly practical to demonstrate **idempotency** using Terraform and Microsoft Azure.

In this demo, Terraform creates one Azure Resource Group. You will apply the same configuration more than once and observe that the second apply does not create another resource or make unnecessary changes.

## 1. What is idempotency?

Idempotency means that repeating the same operation with the same desired configuration produces the same final result.

In Terraform:

- You describe the desired infrastructure in `.tf` files.
- Terraform compares that desired configuration with its state and the real Azure infrastructure.
- Terraform calculates only the changes needed to reach the desired state.
- If the infrastructure already matches the configuration, Terraform reports that no changes are required.

### Simple example

Imagine you ask Terraform to ensure that this Resource Group exists:

```text
Resource Group: rg-terraform-idempotency-demo
Location:      Central India
```

First `terraform apply`:
- Terraform creates the Resource Group.

Second `terraform apply`, without changing the configuration:
- Terraform checks the existing Resource Group.
- It finds that the desired configuration is already satisfied.
- It reports: `No changes. Your infrastructure matches the configuration.`

That is the behavior this practical demonstrates.

> Idempotency does not mean Terraform never changes anything. If you change the desired configuration, Terraform plans the changes needed to make Azure match it.

## 2. What will we create?

One Azure Resource Group:

```text
Azure Subscription
└── rg-terraform-idempotency-demo
    └── Location: Central India
        └── Tag: Environment = Demo
```

This demo intentionally uses only a Resource Group so beginners can focus on Terraform behavior rather than a large architecture.

## 3. Requirements

- An Azure subscription.
- Terraform installed.
- Azure CLI installed.
- Permission to create Resource Groups in the selected subscription.

Check the tools:

```bash
terraform version
az version
```

## 4. Understand the project files

```text
terraform-azure-idempotency-demo/
├── README.md
├── versions.tf
├── main.tf
├── variables.tf
├── outputs.tf
└── terraform.tfvars.example
```

- `versions.tf`: declares Terraform and AzureRM provider requirements.
- `main.tf`: defines the Azure Resource Group.
- `variables.tf`: declares configurable values.
- `outputs.tf`: displays the created Resource Group details.
- `terraform.tfvars.example`: sample variable values.

## 5. Step 1 – Sign in to Azure

Run:

```bash
az login
```

If you have multiple subscriptions, list them:

```bash
az account list --output table
```

Select the subscription you want to use:

```bash
az account set --subscription "<SUBSCRIPTION_ID>"
```

Check the selected subscription:

```bash
az account show --output table
```

Set the subscription ID for Terraform.

Linux/macOS:

```bash
export ARM_SUBSCRIPTION_ID="$(az account show --query id --output tsv)"
```

PowerShell:

```powershell
$env:ARM_SUBSCRIPTION_ID = (az account show --query id --output tsv)
```

Keep this terminal open while running Terraform so the environment variable remains available.

## 6. Step 2 – Review the Terraform configuration

Open `versions.tf`:

```hcl
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}
```

Open `main.tf`:

```hcl
resource "azurerm_resource_group" "demo" {
  name     = var.resource_group_name
  location = var.location

  tags = {
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}
```

Terraform uses the AzureRM provider to communicate with Azure APIs.

The Resource Group resource declares the desired state: its name, location and tags.

## 7. Step 3 – Configure the values

Open `variables.tf` to understand the input variables.

Create a file named `terraform.tfvars` using the example:

Linux/macOS:

```bash
cp terraform.tfvars.example terraform.tfvars
```

PowerShell:

```powershell
Copy-Item terraform.tfvars.example terraform.tfvars
```

The example values are:

```hcl
subscription_id     = "YOUR-SUBSCRIPTION-ID"
resource_group_name = "rg-terraform-idempotency-demo"
location            = "Central India"
environment         = "Demo"
```

Replace `YOUR-SUBSCRIPTION-ID` with your Azure subscription ID.

The `.gitignore` excludes `terraform.tfvars` so your local configuration is not accidentally committed.

## 8. Step 4 – Initialize Terraform

Run:

```bash
terraform init
```

Terraform downloads the AzureRM provider and creates the dependency lock file:

```text
.terraform.lock.hcl
```

## 9. Step 5 – Validate and preview

Format the configuration:

```bash
terraform fmt
```

Validate it:

```bash
terraform validate
```

Preview the deployment:

```bash
terraform plan
```

You should see Terraform planning to create one Resource Group.

The plan summary should include:

```text
Plan: 1 to add, 0 to change, 0 to destroy.
```

## 10. Step 6 – First apply

Run:

```bash
terraform apply
```

Review the plan and type:

```text
yes
```

Terraform creates the Resource Group in Azure.

Check the Resource Group:

```bash
az group show \
  --name rg-terraform-idempotency-demo \
  --output table
```

PowerShell can run the same command on one line:

```powershell
az group show --name rg-terraform-idempotency-demo --output table
```

You can also open Azure Portal → Resource Groups and find the Resource Group.

## 11. Step 7 – Run apply again (idempotency test)

Do not change any Terraform files.

Run:

```bash
terraform plan
```

Expected plan summary:

```text
No changes. Your infrastructure matches the configuration.
```

Now run:

```bash
terraform apply
```

Terraform should report that no changes are required.

### Compare the two runs

| First apply | Second apply |
|---|---|
| Resource Group is created | No new Resource Group is created |
| Plan: 1 to add | No changes |
| Azure infrastructure changes | Existing infrastructure remains as desired |

This is the central idempotency demonstration.

## 12. Step 8 – Change the desired configuration

Now change the environment tag in `terraform.tfvars`:

```hcl
environment = "Production"
```

Run:

```bash
terraform plan
```

Terraform should detect that the tag needs to change.

Apply the change:

```bash
terraform apply
```

Verify the tag in Azure:

```bash
az group show \
  --name rg-terraform-idempotency-demo \
  --query tags \
  --output json
```

Run `terraform apply` one more time without changing anything. Terraform should again report no changes.

**Teaching point:** Idempotency means repeated application of the same desired state converges on that state. When the desired state changes, Terraform makes the required change; repeated application after that becomes a no-op again.

## 13. Step 9 – Understand what happens if someone changes Azure manually

This is an optional drift demonstration.

In Azure Portal, open the Resource Group and manually change its `Environment` tag to `ManualChange`.

Then run:

```bash
terraform plan
```

Terraform compares the actual Azure configuration with the desired configuration in your `.tf` files and state. It should propose restoring the tag to the configured value.

Apply:

```bash
terraform apply
```

Check the tag again:

```bash
az group show \
  --name rg-terraform-idempotency-demo \
  --query tags \
  --output json
```

The tag should match the Terraform configuration again.

This demonstrates how Terraform can detect and correct configuration drift for attributes it manages.

## 14. Step 10 – Clean up

When the demo is complete, remove the Resource Group using Terraform:

```bash
terraform destroy
```

Review the plan and type `yes`.

Verify that the Resource Group is gone:

```bash
az group exists --name rg-terraform-idempotency-demo
```

Expected:

```text
false
```

Do not delete the Resource Group manually before running `terraform destroy` unless you are intentionally demonstrating drift or recovery.

## 15. Important concepts

| Term | Meaning |
|---|---|
| Desired state | What is declared in Terraform configuration |
| Actual state | What currently exists in Azure |
| Terraform state | Terraform's record of managed resources and their attributes |
| Plan | Preview of changes Terraform intends to make |
| Apply | Executes the planned changes |
| Idempotency | Repeating the same desired configuration converges on the same result |
| Drift | Difference between the configured/recorded state and actual infrastructure |

## 16. Common issues

### Azure subscription ID error

For AzureRM 4.x, provide the subscription ID. This demo passes it through `var.subscription_id`.

Check the current Azure CLI subscription:

```bash
az account show --query id --output tsv
```

Ensure the value in `terraform.tfvars` is correct.

### Not logged in

Run:

```bash
az login
```

Then select the correct subscription using `az account set`.

### Permission denied

The signed-in identity needs permission to create and manage Resource Groups in the selected subscription, such as an appropriate role assignment.

### Second apply still shows changes

Check:
- Did you change a `.tf` file or `terraform.tfvars`?
- Did someone change the Resource Group manually?
- Are you running Terraform from the same project directory?
- Are you using the same state file and workspace?

## 17. Quick questions for students

1. What does idempotency mean?
2. What happens during the first `terraform apply`?
3. What should happen during the second apply if nothing changed?
4. Does idempotency mean Terraform never changes infrastructure?
5. What happens if you change the Resource Group tag in `terraform.tfvars`?
6. What is configuration drift?
7. Why should you use `terraform plan` before applying changes?

## Final takeaway

The most important classroom demonstration is:

```bash
terraform init
terraform plan
terraform apply

# Run again without changing anything
terraform plan
terraform apply
```

First apply: Terraform creates the Resource Group.

Second apply: Terraform reports no changes because Azure already matches the desired configuration.

That is Terraform idempotency in practice.

**Safety:** `terraform destroy` deletes the demo Resource Group. Use a dedicated demo name and verify the selected subscription before applying or destroying.
