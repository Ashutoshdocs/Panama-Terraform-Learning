# Terraform on Azure – Dynamic Values, Variables, Data Sources & Interpolation

This Azure-focused practical is based on the supplied lesson. It teaches how to replace hard-coded values with variables, data sources, local values, and string interpolation.

## Learning outcomes

Learners will be able to:
- Pass environment-specific values using Terraform variables.
- Set values using defaults, `.tfvars`, `TF_VAR_` environment variables, and `-var` CLI arguments.
- Read existing Azure context with data sources.
- Use interpolation (`${...}`) to embed variables, locals, and data-source attributes in strings.
- Build dynamic Azure resource names and tags.
- Reuse one configuration for DEV, QA, and PROD without rewriting resource blocks.

## Project structure

```text
terraform_azure_dynamic_interpolation_demo/
├── README.md
├── 01_variables_interpolation/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── dev.tfvars
│   └── prod.tfvars
├── 02_azure_data_sources/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── terraform.tfvars
└── 03_dynamic_azure_infrastructure/
    ├── main.tf
    ├── variables.tf
    ├── outputs.tf
    ├── dev.tfvars
    └── prod.tfvars
```

## Requirements

- Terraform CLI 1.4+
- Azure CLI
- An Azure subscription
- Permission to create Resource Groups, VNets, subnets, and Storage Accounts
- AzureRM provider 4.x

## Authenticate to Azure

```bash
az login
az account list --output table
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

The labs use Azure CLI authentication. No client secret is stored in the Terraform files.

> Use a training subscription or dedicated resource group. Never commit credentials, Terraform state files, or sensitive `.tfvars` files to source control.

---

## Lab 1 – Variables and string interpolation

**Goal:** See how Terraform inserts variable and local values into strings.

```bash
cd 01_variables_interpolation
terraform init
terraform fmt -recursive
terraform validate
terraform plan -var-file="dev.tfvars"
terraform apply -var-file="dev.tfvars"
terraform output
```

Example expression:

```hcl
name = "vm-${var.application}-${local.environment}-${var.location_code}"
```

If `application = "payments"`, `environment = "dev"`, and `location_code = "centralindia"`, the expression evaluates to:

```text
vm-payments-dev-centralindia
```

The lab uses `terraform_data` to display calculated values without creating Azure resources.

### Change environment

```bash
terraform plan -var-file="prod.tfvars"
```

Compare the outputs. The same Terraform code can produce different names and tags from different input files.

### Other ways to set variables

```bash
# Command line
terraform plan -var="environment=qa"

# Environment variable (Linux/macOS)
export TF_VAR_environment="qa"
terraform plan

# Environment variable (PowerShell)
$env:TF_VAR_environment = "qa"
terraform plan
```

Precedence note: command-line `-var` and `-var-file` values override environment variables and defaults. If multiple variable files are supplied, later files take precedence for duplicate assignments.

---

## Lab 2 – Azure data sources

**Goal:** Read details about the Azure identity, subscription, and an existing Resource Group rather than hard-coding them.

First create a small existing Resource Group for the data-source lookup:

```bash
az group create \
  --name rg-tf-data-source-existing \
  --location centralindia
```

Run the lab:

```bash
cd ../02_azure_data_sources
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
terraform output
```

The configuration reads:
- `data.azurerm_client_config.current` – current tenant, subscription, and signed-in principal context.
- `data.azurerm_subscription.current` – details of the selected subscription.
- `data.azurerm_resource_group.existing` – location and ID of the pre-existing Resource Group.

**Important:** Data sources read existing information. They do not create or modify the objects they look up.

The data-source Resource Group name is an input variable. If you change it, the named Resource Group must already exist.

---

## Lab 3 – Dynamic Azure infrastructure

**Goal:** Combine variables, data sources, locals, and interpolation to create Azure resources with consistent names and tags.

The lab creates:
- A Resource Group.
- A Virtual Network.
- Two subnets.
- A Storage Account with a globally unique name derived from the selected subscription and a random suffix.

Run DEV:

```bash
cd ../03_dynamic_azure_infrastructure
terraform init
terraform fmt -recursive
terraform validate
terraform plan -var-file="dev.tfvars"
terraform apply -var-file="dev.tfvars"
```

Inspect:

```bash
terraform output
az group show --name "$(terraform output -raw resource_group_name)" --output table
az storage account list --resource-group "$(terraform output -raw resource_group_name)" --output table
```

On PowerShell, use:

```powershell
$rg = terraform output -raw resource_group_name
az group show --name $rg --output table
az storage account list --resource-group $rg --output table
```

### Deploy QA or PROD

Use the same code with another variable file:

```bash
terraform plan -var-file="prod.tfvars"
```

Do not apply both environments from the same directory and state file if you intend to keep them deployed simultaneously. For a production-grade multi-environment design, use separate working directories or workspaces and separate remote state keys/containers.

### How the dynamic values work

- `var.*` references user-provided inputs.
- `data.*` references information read from Azure.
- `local.*` references expressions defined in a `locals` block.
- `"${...}"` embeds an expression result into a string.
- `merge()` combines common tags with environment-specific tags.
- `replace()` removes hyphens from the subscription ID for a Storage Account naming component.
- `substr()` limits the subscription-derived part of the name.
- `random_string` adds a suffix to reduce the chance of a global Storage Account name collision.

Azure Storage Account names must be 3–24 characters and contain only lowercase letters and numbers. The example constructs a compliant name.

---

## Cleanup

Destroy resources from the same lab directory and with the same variable file used for deployment:

```bash
terraform destroy -var-file="dev.tfvars"
```

For PROD:

```bash
terraform destroy -var-file="prod.tfvars"
```

The data-source lab does not own the existing Resource Group it reads. Delete that manually only if it was created solely for this exercise:

```bash
az group delete --name rg-tf-data-source-existing --yes --no-wait
```

---

## Instructor walkthrough (60–75 minutes)

1. **10 min:** Explain why hard-coded names, locations, and tags make environments difficult to maintain.
2. **10 min:** Review variables, types, defaults, `.tfvars`, environment variables, and CLI overrides.
3. **10 min:** Demonstrate interpolation with `${var.application}`, `${local.environment}`, and `${data...}`.
4. **10 min:** Query Azure identity, subscription, and an existing Resource Group using data sources.
5. **20 min:** Deploy the dynamic Resource Group, VNet, subnets, and Storage Account.
6. **5–15 min:** Switch from DEV to PROD variable files, inspect the plan, and destroy the lab.

## Common mistakes

- A data source only reads an object; the object must already exist.
- The Azure CLI must be logged into the intended subscription.
- Confirm the selected subscription with `az account show`.
- AzureRM provider v4 requires an explicit subscription ID in provider configuration or supported environment configuration; these examples use `data.azurerm_client_config.current.subscription_id`.
- Azure Storage Account names are globally unique and have stricter naming rules than Resource Group names.
- Terraform interpolation uses `${...}` inside quoted strings. A bare reference such as `var.environment` is not string interpolation by itself.
- `terraform plan` previews changes; `terraform apply` performs them.
- Separate environments should use separate state to avoid accidental cross-environment changes.
- Do not put passwords, client secrets, or other credentials in outputs or tags.

## Cost notes

Lab 1 and Lab 2 do not create billable infrastructure. Lab 3 creates a Resource Group, VNet, subnets, and a Storage Account. Resource Groups, VNets, and subnet definitions do not have hourly compute charges; the Storage Account can incur charges for stored data, transactions, and redundancy. Destroy the lab when finished.

## Official documentation

- Terraform input variables: https://developer.hashicorp.com/terraform/language/values/variables
- Terraform data sources: https://developer.hashicorp.com/terraform/language/data-sources
- Terraform string interpolation: https://developer.hashicorp.com/terraform/language/expressions/strings
- AzureRM provider: https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs
- AzureRM client config data source: https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/client_config
- AzureRM subscription data source: https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/subscription
- Azure Storage Account naming rules: https://learn.microsoft.com/azure/azure-resource-manager/management/resource-name-rules
