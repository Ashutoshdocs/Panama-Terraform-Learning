# Azure Terraform Ephemeral Values and Write-Only Arguments – Laptop Demo

This is a local laptop / Azure CLI practical. **No GitHub Actions, no pipeline, no CI/CD.**

It demonstrates the lecture concepts:
- Terraform ephemeral values (`ephemeral = true` on variables is possible; this lab uses an ephemeral provider resource).
- AzureRM ephemeral Key Vault secret resource.
- Write-only arguments (`password_wo`) and version argument (`password_wo_version`).
- How to verify that the retrieved secret does not appear in Terraform state.

## Important Azure provider limitation

The AzureRM `azurerm_linux_virtual_machine` resource currently documents `admin_password` as a normal argument, not a write-only `admin_password_wo` argument. Therefore, you cannot honestly demonstrate state-free VM password provisioning with that resource today. This practical instead uses `azurerm_mssql_job_credential.password_wo`, which supports write-only password input and a version counter.

If you specifically want a VM practical, create the VM with SSH-key authentication and use the Key Vault ephemeral secret in a supported ephemeral context; do not pass it to the VM's ordinary `admin_password` argument and claim it is omitted from state.

## Prerequisites

- Terraform CLI **1.11+** (for write-only arguments; ephemeral values require 1.10+).
- Azure CLI.
- Azure subscription.
- Bash terminal (Linux laptop, WSL, or Azure Cloud Shell).
- Permissions to create resource groups, storage accounts, Key Vault, SQL resources and role assignments.

Provider references:
- AzureRM ephemeral Key Vault secret: https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/ephemeral-resources/key_vault_secret
- AzureRM SQL job credential write-only password: https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/mssql_job_credential
- Terraform write-only arguments: https://developer.hashicorp.com/terraform/language/manage-sensitive-data/write-only

## 1. Login and bootstrap Azure resources manually

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
terraform version
chmod +x scripts/*.sh
```

Run the bootstrap script. Use unique names:
- Storage account: 3–24 lowercase letters/numbers.
- Key Vault: globally unique name.

```bash
./scripts/bootstrap-infra.sh \
  "<SUBSCRIPTION_ID>" \
  "<UNIQUE_STORAGE_ACCOUNT_NAME>" \
  "<UNIQUE_KEY_VAULT_NAME>"
```

This manually creates:
- `rg-tf-ephemeral-state` and Storage Account / `tfstate` container.
- `rg-tf-ephemeral-demo` and RBAC-enabled Key Vault.
- RBAC assignments for the signed-in user.
- Key Vault secret `terraform-ephemeral-demo`.

The script prompts for a dummy secret without echoing it. Use a non-production demo value. Wait for Azure RBAC propagation if the first Key Vault or storage access attempt is denied.

## 2. Configure the backend

For each exercise, copy the backend example and update the storage account name:

```bash
cd 01-ephemeral-keyvault
cp backend.hcl.example backend.hcl
```

Initialize:

```bash
terraform init -backend-config=backend.hcl
```

The backend uses Microsoft Entra ID authentication. The signed-in user needs `Storage Blob Data Contributor`.

## 3. Exercise 1 – Ephemeral Key Vault secret

In `01-ephemeral-keyvault/terraform.tfvars.example`, copy to `terraform.tfvars` and enter your subscription ID and Key Vault details:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Run:

```bash
terraform validate
terraform plan
terraform apply
```

Terraform opens the ephemeral Key Vault secret, reads it into memory, calculates only its length, and closes the ephemeral resource. The output is only the length, not the secret.

Inspect state:

```bash
terraform state pull > state.json
grep -n "YOUR_DUMMY_SECRET_VALUE" state.json
```

Expected: the secret value is not present in state. Do not put the secret value in shell history or command arguments when testing. You can inspect the JSON manually for the ephemeral resource; the value itself is not persisted.

Destroy (there are no managed workload resources in this exercise):

```bash
terraform destroy
```

## 4. Exercise 2 – Ephemeral secret + write-only argument

This creates:
- Azure SQL logical server.
- Basic Azure SQL database.
- Elastic Job Agent.
- Elastic Job Credential whose password uses `password_wo`.

The SQL administrator password is a normal AzureRM SQL server argument in this demo and is marked sensitive, but it is still stored in state. It is included only to make the SQL infrastructure deployable. The **job credential password** is the secret retrieved ephemerally from Key Vault and passed through a write-only argument.

```bash
cd ../02-writeonly-sql-credential
cp terraform.tfvars.example terraform.tfvars
```

Edit:
- `subscription_id`
- `key_vault_name`
- `key_vault_resource_group`
- Globally unique lowercase `sql_server_name`
- A dummy SQL administrator password

Set the backend config:

```bash
cp backend.hcl.example backend.hcl
```

Update the storage account name and initialize:

```bash
terraform init -backend-config=backend.hcl
terraform validate
terraform plan
```

In the plan, look for:

```text
password_wo = (write-only attribute)
password_wo_version = 1
```

Apply:

```bash
terraform apply
```

Now inspect the state:

```bash
terraform state pull > state.json
grep -n "YOUR_DUMMY_SECRET_VALUE" state.json
```

Expected: the Key Vault secret value used by `password_wo` should not be present in state. The version counter is stored; the password is not.

### Why is `password_wo_version` needed?

Terraform cannot read the old write-only password back to compare it with the new value. When you rotate the Key Vault secret:
1. Update the Key Vault secret value.
2. Increment `password_wo_version` from `1` to `2`.
3. Run `terraform plan` and `terraform apply`.

The version counter tells Terraform that it must send the new write-only value to Azure.

## 5. Important comparison for students

| Pattern | Secret in state? | Purpose |
|---|---:|---|
| `sensitive = true` variable | Yes, if used by a normal resource argument | Redacts normal CLI display |
| Normal Key Vault `data` source | Yes | Reads secret as normal data |
| `ephemeral "azurerm_key_vault_secret"` | No | Retrieves secret temporarily in memory |
| Normal resource `password` argument | Usually yes | Standard provider argument |
| Resource `password_wo` argument | No | Sends secret without persisting it |
| `password_wo_version` | Yes, version only | Signals a secret update |

## 6. Azure VM note – important teaching correction

Do not copy the ephemeral secret into `azurerm_linux_virtual_machine.admin_password` and claim that it will stay out of state. The current AzureRM Linux VM resource documents the ordinary `admin_password` argument and warns that administrator credentials are stored in raw state. It does not expose `admin_password_wo`.

For VM labs, prefer SSH key authentication. Use the SQL job credential in this project to demonstrate the complete AzureRM ephemeral + write-only pattern.

## 7. Cleanup

Destroy the SQL workload first:

```bash
cd 02-writeonly-sql-credential
terraform destroy
```

Then, only after you no longer need the Key Vault secret:

```bash
az group delete --name rg-tf-ephemeral-demo --yes --no-wait
```

Keep the state resource group until all Terraform-managed resources are destroyed and the state is no longer needed:

```bash
az group delete --name rg-tf-ephemeral-state --yes --no-wait
```

**Cost note:** Azure SQL Basic database and related resources can incur charges while deployed. Destroy them immediately after the practical.

## Instructor recap

1. What is an ephemeral value? A value available only during a Terraform operation and not persisted in plan/state.
2. What is an ephemeral resource? A provider-supported runtime data retrieval block.
3. Does every data source have an ephemeral equivalent? No; the provider must implement it.
4. What is a write-only argument? A provider argument that accepts a value but does not read it back into state.
5. Why use `password_wo_version`? To signal updates to a value Terraform cannot compare.
6. Can ephemeral values be used in any normal resource argument? No. They must flow into supported ephemeral contexts or write-only arguments.

**Takeaway:** Ephemeral values protect the secret while Terraform handles it; write-only arguments allow supported resources to accept it without storing the value in Terraform state.
