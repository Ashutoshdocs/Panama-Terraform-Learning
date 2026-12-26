# Terraform `count` vs `for_each` — Azure Demo

This project teaches the two Terraform meta-arguments using **Azure Resource Groups**.
Resource groups themselves have no direct charge, and the examples do not create VMs,
storage accounts, or other billable infrastructure.

## Prerequisites

- Terraform CLI 1.4+
- Azure CLI logged in: `az login`
- An Azure subscription where you can create resource groups
- Set the subscription ID in the relevant `terraform.tfvars` file

Check your login and subscription:

```bash
az account show --output table
az account set --subscription "<SUBSCRIPTION_ID>"
```

Each demo is independent. Run commands from its own directory.

---

## Demo 1 — `count`

**Idea:** use `count` when you want Terraform to create a number of similar instances,
usually controlled by a number or a list where position is meaningful.

```bash
cd 01-count
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars and enter your subscription ID
terraform init
terraform plan
terraform apply
terraform state list
```

Expected resource addresses:

```text
azurerm_resource_group.demo[0]
azurerm_resource_group.demo[1]
azurerm_resource_group.demo[2]
```

Try changing `environment_names` in `terraform.tfvars` and run `terraform plan` again.
Notice that `count` identifies instances by numeric index. Removing an item from the
middle of a list can shift later indexes and cause Terraform to update, destroy, or
recreate resources to match the new positions.

Clean up:

```bash
terraform destroy
```

---

## Demo 2 — `for_each`

**Idea:** use `for_each` when each instance has a meaningful, unique key. Terraform
tracks each instance by that key rather than by its position.

```bash
cd ../02-for-each
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars and enter your subscription ID
terraform init
terraform plan
terraform apply
terraform state list
```

Expected resource addresses:

```text
azurerm_resource_group.demo["dev"]
azurerm_resource_group.demo["qa"]
azurerm_resource_group.demo["prod"]
```

Try removing only the `qa` entry from the map in `terraform.tfvars` and run
`terraform plan`. Terraform targets the `["qa"]` instance; the `dev` and `prod`
addresses remain stable.

Clean up:

```bash
terraform destroy
```

---

## Difference in simple language

| Topic | `count` | `for_each` |
|---|---|---|
| Input | Number, or list via `length(...)` | Map or set of strings |
| Instance identity | Numeric index: `[0]`, `[1]` | Key: `["dev"]`, `["prod"]` |
| Best for | A fixed number of nearly identical items | Items with names or individual values |
| Removing a middle item | Can shift indexes | Other keys remain stable |
| Per-instance values | Commonly accessed with `count.index` | Accessed with `each.key` and `each.value` |
| Duplicate identity | Position distinguishes instances | Keys must be unique |

### A practical rule

- “Create 3 identical test resource groups” → `count` is reasonable.
- “Create dev, QA, and prod resource groups, each with its own location or tags” → `for_each` is usually clearer and safer.

### Important details

1. `count` and `for_each` are meta-arguments. They are written inside a resource,
   data source, or module block.
2. You cannot use `count` and `for_each` together in the same block.
3. `for_each` keys must be known before Terraform performs remote operations. Do not
   use values that are only discovered after apply as map keys.
4. Changing a `for_each` key is treated as removing one instance and adding another.
5. Changing a `count` list's ordering can change which real object is associated with
   each numeric index. If identity matters, prefer `for_each`.
6. Terraform state addresses are important. Inspect them with `terraform state list`.

## What the code does

Both demos create only Azure Resource Groups. The names include a short prefix and an
environment label. Azure resource group names must be unique within your subscription,
so choose a prefix that is not already in use.

## Troubleshooting

- `az login` if Terraform cannot authenticate through Azure CLI.
- Confirm the selected subscription with `az account show`.
- Ensure the account has permission to create resource groups.
- If a name already exists or is unavailable, change `name_prefix` in the tfvars file.
- Run `terraform fmt` and `terraform validate` after editing.

> Always review `terraform plan` before `terraform apply`. Run `terraform destroy`
> from each demo directory when finished.
