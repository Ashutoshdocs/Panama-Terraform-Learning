# Terraform on Azure: Variables vs Locals – Detailed Teaching Demo

A complete, Azure-focused, step-by-step teaching project explaining Terraform input variables (`var.*`) versus local values (`local.*`), including why locals are useful in real infrastructure code.

The project includes detailed comments in every `.tf` file, instructor explanations, environment-specific variable files, exercises, expected outputs, and cleanup instructions.

---

## 1. Learning objectives

By the end of this practical, learners should be able to:

1. Explain the difference between an input variable and a local value.
2. Define variables with types, descriptions, defaults, and validation.
3. Pass values through `.tfvars` files and command-line arguments.
4. Use locals to normalize input, build names, calculate CIDRs, and create common tags.
5. Reuse one local value in multiple Azure resources.
6. Understand why locals reduce duplication and naming inconsistencies.
7. Use variables as module inputs and locals as internal implementation details.
8. Inspect how changing one variable changes several derived values.

## 2. Variable vs local – teaching explanation

Think of an Azure deployment as ordering a customized meal:

- **Variable = the order you provide:** environment, application, Azure region, address range.
- **Local = the kitchen's preparation:** standardize the environment to lowercase, build a naming convention, calculate subnet ranges, assemble tags.

Variables are inputs to a module. Local values are named expressions calculated inside that module.

| Feature | Input variable | Local value |
|---|---|---|
| Declared with | `variable` | `locals` |
| Referenced as | `var.name` | `local.name` |
| Main purpose | Receive input | Calculate/reuse expressions |
| Can have a default | Yes | No separate default argument |
| Can be set in `.tfvars` | Yes | No |
| Can be overridden with `-var` | Yes | No |
| Can reference another variable | N/A | Yes |
| Can reference data-source attributes | Not as an ordinary input default | Yes |
| Useful for | Environment, location, SKU, CIDR inputs | Names, tags, normalized values, derived CIDRs |

Important: locals are not a special kind of variable that users can override. A local expression is evaluated from its dependencies. To change the local result, change the input or expression it depends on.

## 3. Project layout

```text
terraform_azure_variable_vs_locals_demo/
├── README.md
├── 01_variables_only/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── dev.tfvars
│   └── prod.tfvars
├── 02_variables_and_locals/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── dev.tfvars
│   └── prod.tfvars
├── 03_locals_real_azure/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── dev.tfvars
│   └── prod.tfvars
└── 04_exercises/
    ├── EXERCISES.md
    └── SOLUTIONS.md
```

## 4. Requirements and Azure authentication

Requirements:
- Terraform CLI 1.4+
- Azure CLI
- Azure subscription
- Permissions to create Resource Groups, VNets, and subnets
- AzureRM provider 4.x

Authenticate:

```bash
az login
az account list --output table
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

These labs use Azure CLI authentication. The provider reads the selected subscription from `data.azurerm_client_config.current`.

Do not commit Terraform state, credentials, or sensitive variable files to Git.

---

# Lab 1 – Variables only

## Objective

Show that variables receive inputs and can be set differently for DEV and PROD.

Open `01_variables_only/variables.tf`.

```hcl
variable "environment" {
  type    = string
  default = "dev"
}
```

The `environment` variable is an input. Terraform uses the default unless a higher-precedence input is supplied.

Run:

```bash
cd 01_variables_only
terraform init
terraform plan -var-file="dev.tfvars"
terraform apply -var-file="dev.tfvars"
terraform output
```

Now compare:

```bash
terraform plan -var-file="prod.tfvars"
```

No Azure resources are created in this lab. `terraform_data` stores the calculated example values in state so learners can inspect them.

### Teaching point

The same configuration can receive different input values. Variables are useful for values that should differ between deployments.

---

# Lab 2 – Variables plus locals

## Objective

Demonstrate how locals derive values from input variables.

Open `02_variables_and_locals/main.tf`.

### Step 1 – Input values

The `.tfvars` file supplies:

```hcl
environment   = "DEV"
application   = "Payments"
location_code = "CentralIndia"
```

### Step 2 – Normalize input

```hcl
locals {
  environment = lower(var.environment)
}
```

The local evaluates to `dev`.

Why is this useful? It ensures that `DEV`, `Dev`, and `dev` all produce the same standardized environment value.

### Step 3 – Build a name once

```hcl
resource_group_name = "rg-${lower(var.application)}-${local.environment}-${lower(var.location_code)}"
```

Expected result:

```text
rg-payments-dev-centralindia
```

### Step 4 – Reuse the name

The same local is used for outputs and the simulated deployment object. In the next lab it is used by actual Azure resources.

Run:

```bash
cd ../02_variables_and_locals
terraform init
terraform plan -var-file="dev.tfvars"
terraform apply -var-file="dev.tfvars"
terraform output
```

Try:

```bash
terraform plan -var-file="prod.tfvars"
```

### Why locals are more useful here

Without locals, the same expression might be repeated in a Resource Group, VNet, subnet names, tags, and outputs. If the naming convention changes, every repeated expression must be updated. With locals, update the expression once and reuse the result.

---

# Lab 3 – Real Azure infrastructure using locals

## Objective

Use input variables for environment-specific choices and locals for derived values. Then deploy an actual Resource Group, VNet, and subnets.

Resources created:
- Azure Resource Group
- Azure Virtual Network
- Web subnet
- App subnet
- Data subnet

No VM is created.

### Step 1 – Review inputs

`variables.tf` accepts:
- Environment
- Application name
- Azure region
- Location code
- Owner
- VNet CIDR
- Subnet new bits

These are deployment choices and therefore good variable candidates.

### Step 2 – Review derived values

`locals`:
- Converts the environment to lowercase.
- Generates a consistent Resource Group name.
- Generates a VNet name.
- Calculates subnet CIDRs using `cidrsubnet()`.
- Creates common tags.
- Merges common and environment-specific tags.

### Step 3 – Run DEV deployment

```bash
cd ../03_locals_real_azure
terraform init
terraform fmt -recursive
terraform validate
terraform plan -var-file="dev.tfvars"
terraform apply -var-file="dev.tfvars"
```

Inspect Azure:

```bash
az group list --output table
az network vnet list --output table
az network vnet subnet list \
  --resource-group rg-payments-dev-centralindia \
  --vnet-name vnet-payments-dev-centralindia \
  --output table
```

### Step 4 – Understand subnet calculations

The input VNet CIDR is `10.60.0.0/16`. The local map calculates four `/20` subnet ranges using:

```hcl
cidrsubnet(var.vnet_cidr, 4, 0)
cidrsubnet(var.vnet_cidr, 4, 1)
cidrsubnet(var.vnet_cidr, 4, 2)
cidrsubnet(var.vnet_cidr, 4, 3)
```

The `newbits` value of 4 changes `/16` into `/20`. The final argument chooses the subnet number.

### Step 5 – Inspect common tags

The common tags are declared once and passed to both the Resource Group and VNet. The environment-specific map is merged into the common tags.

This avoids one resource having `Environment = "DEV"` while another accidentally has `Environment = "dev"` or a missing owner tag.

### Step 6 – Compare PROD plan

```bash
terraform plan -var-file="prod.tfvars"
```

The production file uses a different CIDR and region. Review the plan carefully.

**State warning:** Do not apply DEV and PROD using the same state file if you want both environments to coexist. This teaching project demonstrates one environment at a time. For simultaneous environments, use separate root folders or separate remote state keys/workspaces with a deliberate backend design.

### Step 7 – Cleanup

```bash
terraform destroy -var-file="dev.tfvars"
```

If you applied PROD, destroy using `prod.tfvars`.

---

## 5. Why locals are especially useful

### A. Standardized resource naming

Instead of repeating:

```hcl
name = "rg-${lower(var.application)}-${lower(var.environment)}"
```

in several places, define:

```hcl
locals {
  resource_group_name = "rg-${lower(var.application)}-${lower(var.environment)}"
}
```

Then reuse:

```hcl
name = local.resource_group_name
```

### B. Consistent tags

Define tags once:

```hcl
locals {
  common_tags = {
    Environment = lower(var.environment)
    Application = var.application
    ManagedBy   = "Terraform"
  }
}
```

Use the same map across resources.

### C. Calculated network ranges

Use variables for the base VNet CIDR and locals for the derived subnet ranges. This separates the input decision from the calculation.

### D. Data-source-derived values

A local can use a data-source result, for example:

```hcl
data "azurerm_client_config" "current" {}

locals {
  subscription_short = substr(
    replace(data.azurerm_client_config.current.subscription_id, "-", ""),
    0,
    8
  )
}
```

The local transforms information read from Azure. The data source is read-only; the local performs the calculation.

### E. Conditional values

Locals can contain conditional expressions:

```hcl
locals {
  vm_size = var.environment == "prod" ? "Standard_D2s_v5" : "Standard_B2s"
}
```

This is useful for deriving a setting from an environment input. Always verify the selected SKU is available and appropriate in the chosen region and subscription.

---

## 6. How to decide: variable or local?

Ask these questions:

1. Should a person or pipeline choose this value when running Terraform? Usually a variable.
2. Is this value calculated from other values? Usually a local.
3. Is it a naming convention repeated across resources? Usually a local.
4. Is it an environment-specific setting such as location, CIDR, or SKU? Usually a variable.
5. Is it a shared tag map assembled from inputs? Usually a local.
6. Is it information queried from Azure? Use a data source, then optionally transform it with a local.

A local can still be overridden indirectly by changing a variable it references. The local itself is not an external input.

## 7. Suggested instructor walkthrough

| Time | Teaching activity |
|---|---|
| 5 min | Explain input vs calculated value using a simple analogy |
| 10 min | Lab 1: change variable files |
| 15 min | Lab 2: introduce locals and inspect outputs |
| 20 min | Lab 3: deploy Azure resources and inspect naming/tags/CIDRs |
| 10 min | Demonstrate why locals reduce repeated expressions |
| 5–10 min | Learner exercises and cleanup |

## 8. Common mistakes

- Referencing a variable as `local.environment` instead of `var.environment`.
- Referencing a local as `var.resource_group_name` instead of `local.resource_group_name`.
- Trying to set a local in a `.tfvars` file.
- Repeating a long naming expression in multiple resources.
- Assuming locals are global across separate Terraform modules. Locals are module-scoped.
- Using the same state file for independent environments without understanding the consequences.
- Assuming `cidrsubnet()` creates an Azure subnet. It only calculates the CIDR; an Azure subnet resource is still required.

## 9. Cost

Labs 1 and 2 create no Azure infrastructure. Lab 3 creates a Resource Group, VNet, and subnet definitions. These do not have hourly compute charges. No VM, NAT Gateway, Firewall, or public IP is deployed. Destroy Lab 3 after the lesson.

## 10. Official documentation

- Variables: https://developer.hashicorp.com/terraform/language/values/variables
- Local values: https://developer.hashicorp.com/terraform/language/values/locals
- Expressions: https://developer.hashicorp.com/terraform/language/expressions
- AzureRM provider: https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs
- Azure virtual networks: https://learn.microsoft.com/azure/virtual-network/virtual-networks-overview
