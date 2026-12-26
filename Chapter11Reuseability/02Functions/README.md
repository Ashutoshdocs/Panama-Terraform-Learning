# Terraform Built-in Functions on Microsoft Azure

A hands-on Azure-focused teaching project demonstrating Terraform built-in functions with Azure resource naming, resource sizing logic, VNet subnet calculations, and collection conversions.

## What learners will build

- An Azure Resource Group.
- An Azure Virtual Network.
- Four Azure subnets calculated with `cidrsubnet()`.
- Subnets created with `for_each` after converting a list to a set/map.
- Standardized Azure resource names and tags using string functions.

**Cost note:** Resource Groups, VNets, and subnet configuration do not have an hourly compute charge. This project does not create VMs, NAT Gateways, public IPs, firewalls, or other billable compute/network appliances. Azure may still have charges for other resources you add yourself.

## Requirements

- Azure subscription.
- Azure CLI installed.
- Terraform CLI 1.4+.
- Permission to create Resource Groups and networking resources in the chosen subscription.
- VS Code or another editor.

## Project structure

```text
terraform_azure_builtin_functions_demo/
├── README.md
├── 01_numeric/
│   ├── main.tf
│   └── terraform.tfvars
├── 02_strings_and_azure_naming/
│   ├── main.tf
│   └── terraform.tfvars
├── 03_azure_network_cidr/
│   ├── main.tf
│   └── terraform.tfvars
├── 04_azure_for_each_type_conversion/
│   ├── main.tf
│   └── terraform.tfvars
└── 05_terraform_console/
    └── commands.txt
```

## Before starting – Azure authentication

Sign in with Azure CLI:

```bash
az login
az account list --output table
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

Get your subscription ID:

```bash
az account show --query id --output tsv
```

Each lab uses the AzureRM provider and authenticates through the Azure CLI session. Set the subscription ID in the lab's `terraform.tfvars` file.

> Use a dedicated non-production resource group for training. Do not commit subscription IDs, credentials, or state files to a public repository.

## How to run each lab

Run each lab from its own folder. Example:

```bash
cd 01_numeric
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
terraform output
```

When finished with a lab:

```bash
terraform destroy
```

The numeric and string labs only calculate and display values; they do not create Azure resources. Network labs create a Resource Group, VNet, and subnets.

---

## Lab 1 – Numeric functions for Azure sizing decisions

Functions:
- `max()` – choose the largest numeric constraint.
- `min()` – choose the smallest numeric constraint.
- `floor()` – round down.
- `ceil()` – round up.

Run:

```bash
cd 01_numeric
terraform init
terraform plan
terraform apply
terraform output
```

The example models a simple sizing decision. It calculates the selected worker count from minimum and maximum policy values. It does not deploy a VM.

Try:

```bash
terraform apply -var="requested_workers=7"
terraform output
```

Teaching discussion: Terraform can calculate a value, but the chosen VM SKU, capacity, and quota must still be valid for the Azure region and subscription.

## Lab 2 – String functions for Azure resource naming and tags

Functions:
- `join(separator, list)` – build a name from components.
- `lower()` and `upper()` – standardize case.
- `replace(string, search, replacement)` – replace text.
- `base64encode()` – encode a string.

Run:

```bash
cd ../02_strings_and_azure_naming
terraform init
terraform plan
terraform apply
terraform output
```

The lab creates a Resource Group with a generated name and standardized tags. The name uses lowercase components joined with hyphens.

Azure naming reminder:
- Resource Group names can contain letters, numbers, periods, underscores, hyphens, and parentheses; keep names simple.
- Many Azure resource types have stricter naming rules. For example, Storage Account names must be lowercase letters and numbers only, globally unique, and 3–24 characters long.
- Do not assume one naming expression is valid for every Azure resource type.

`base64encode()` is encoding, not encryption. Never use it to protect passwords or secrets.

## Lab 3 – Azure VNet and subnet calculations

Functions:
- `cidrsubnet(prefix, newbits, netnum)` – calculate subnet CIDR blocks.
- `cidrhost(prefix, hostnum)` – calculate an address within a CIDR block.

Run:

```bash
cd ../03_azure_network_cidr
terraform init
terraform plan
terraform apply
terraform output
```

The VNet address space is `10.20.0.0/16`. The code borrows 4 bits to produce `/20` subnets:

```hcl
cidrsubnet("10.20.0.0/16", 4, 0)
cidrsubnet("10.20.0.0/16", 4, 1)
cidrsubnet("10.20.0.0/16", 4, 2)
cidrsubnet("10.20.0.0/16", 4, 3)
```

Azure subnet resources use the calculated prefixes. The first subnet is assigned to web, the second to app, the third to data, and the fourth to management.

The AzureRM provider creates the actual VNet and subnet resources. `cidrsubnet()` only calculates address ranges.

Azure networking notes:
- Ensure subnet ranges are inside the VNet address space and do not overlap.
- Azure reserves five IP addresses in every subnet.
- A subnet prefix must be suitable for the Azure service you plan to place in it. Some services impose minimum subnet sizes and delegation requirements.

## Lab 4 – `toset()` and `for_each` for Azure subnets

Functions:
- `toset()` – remove duplicate values and convert a list to a set.
- `tomap()` – create a map for key/value lookups.
- `tolist()` – convert a set to a list (ordering is not guaranteed).
- `tostring()` – convert a scalar to a string.

Run:

```bash
cd ../04_azure_for_each_type_conversion
terraform init
terraform plan
terraform apply
terraform output
```

The input list deliberately includes a duplicate subnet name. The local value converts it to a set, so `for_each` creates one subnet per unique key.

Try editing `terraform.tfvars`:
- Add a new unique subnet name.
- Add a duplicate name.
- Run `terraform plan` and compare the proposed changes.

This lab uses a map of subnet names to CIDR blocks for the actual Azure subnet definitions. A map is often useful when each instance needs a distinct value, while a set of strings is useful when each instance is identified by its own string.

## Lab 5 – Terraform console

```bash
cd ../05_terraform_console
terraform console
```

Try the commands in `commands.txt`. The console is a fast way to test Terraform functions before placing them in configuration.

## Cleanup

For each lab that created Azure resources:

```bash
terraform destroy
```

Then verify:

```bash
az group list --output table
```

The labs use separate state files in their own folders. Destroy resources from the same folder where you applied them.

## Instructor lesson plan (60–75 minutes)

1. 5 min – Explain function syntax and why functions improve DRY code.
2. 10 min – Numeric functions and a worker-count sizing example.
3. 10 min – String functions and Azure naming conventions.
4. 20 min – `cidrsubnet()` calculations and deploy a VNet with four subnets.
5. 15 min – `toset()`, maps, and `for_each` for subnet creation.
6. 5–15 min – Terraform console practice and cleanup.

## Common mistakes

- Function names are case-sensitive.
- `join()` expects the separator first and a list second.
- `replace()` expects the original string, search text, and replacement text.
- `cidrsubnet()` arguments are prefix, additional network bits, and subnet number.
- `toset()` removes duplicates; sets are unordered.
- `for_each` accepts a map or a set of strings, not a plain list.
- Azure subnet CIDRs must be contained within the VNet address space and must not overlap.
- `base64encode()` does not encrypt secrets.
- AzureRM provider v4 requires an explicit subscription ID in provider configuration or through supported environment configuration; this project uses a `subscription_id` variable.

## Further reading

- Terraform functions: https://developer.hashicorp.com/terraform/language/functions
- AzureRM provider: https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs
- Azure virtual networks: https://learn.microsoft.com/azure/virtual-network/virtual-networks-overview
- Azure CLI sign-in: https://learn.microsoft.com/cli/azure/authenticate-azure-cli
