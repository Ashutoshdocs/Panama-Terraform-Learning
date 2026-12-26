# Azure Terraform – Three Techniques to Protect Secrets

This practical follows the lecture and demonstrates:
1. `sensitive = true` on Terraform variables and outputs.
2. Supplying values through environment variables (`TF_VAR_...`) instead of committing passwords in `.tfvars`.
3. Retrieving a secret from Azure Key Vault.

The workload is an Azure SQL **logical server only** (no database). Use dummy credentials only. Azure resources and storage may incur charges.

## Architecture / prerequisites

- Azure subscription, Azure CLI, Terraform 1.5+, Bash (Linux VM or Azure Cloud Shell).
- AzureRM provider 4.x.
- Azure Storage backend for shared Terraform state.
- Azure Key Vault for the external-secret example.

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
terraform version
chmod +x scripts/*.sh
```

## One-time remote state backend

```bash
./scripts/bootstrap-state.sh "<SUBSCRIPTION_ID>" "<UNIQUE_STORAGE_ACCOUNT_NAME>"
```

The script creates `rg-tfstate-secret-demo`, a private StorageV2 account, a `tfstate` container and grants the signed-in user `Storage Blob Data Contributor` for data access. Wait for RBAC propagation if container creation is initially denied.

For each exercise folder, copy `backend.hcl.example` to `backend.hcl`, set the exact storage account name, and use:

```bash
terraform init -backend-config=backend.hcl
```

The backend uses Microsoft Entra ID authentication. The signed-in identity needs data-plane access to the blob container. Keep backend config and state access restricted.

---

# Exercise 1 – Sensitive variables

Folder: `01-sensitive-variables`

## Goal
Show how Terraform redacts values marked `sensitive` from normal CLI output.

```bash
cd 01-sensitive-variables
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:
- Set the real subscription ID.
- Set a globally unique lowercase SQL server name.
- Keep the dummy password `Demo-Only-Password-123!`.

Inspect `variables.tf`:

```hcl
variable "sql_admin_password" {
  type      = string
  sensitive = true
}
```

Run:

```bash
terraform init -backend-config=backend.hcl
terraform validate
terraform plan
terraform apply
terraform output
```

Expected: password values are redacted in normal Terraform CLI output.

Now demonstrate deliberate disclosure:

```bash
terraform output -raw sql_admin_password
```

This prints the value. Explain that `sensitive = true` is a display control, not encryption, and does not remove the password from state or plan files.

Inspect state (this is a controlled lab using a dummy secret):

```bash
terraform state pull > state-copy.json
grep -n "Demo-Only-Password-123!" state-copy.json
```

Expected: the password can be found in raw state JSON. This is why state access must be restricted.

Destroy before leaving the folder:

```bash
terraform destroy
```

---

# Exercise 2 – Environment variables

Folder: `02-environment-variables`

## Goal
Keep the password out of the `.tfvars` file and Git.

```bash
cd ../02-environment-variables
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with subscription ID and unique SQL server name only. Do not add the password.

Set the password in the shell:

```bash
export TF_VAR_sql_admin_password='Demo-Only-Password-123!'
```

Terraform automatically maps `TF_VAR_sql_admin_password` to the input variable `sql_admin_password`.

Run:

```bash
terraform init -backend-config=backend.hcl
terraform validate
terraform plan
terraform apply
```

Afterward:

```bash
unset TF_VAR_sql_admin_password
```

Inspect the `.tfvars` file:

```bash
cat terraform.tfvars
```

Expected: the password is absent from the file. This reduces the risk of committing the password to Git.

Important: environment variables do not stop Terraform from storing a resource argument in state or saved plans. They can also be exposed to privileged processes or shell tracing. Do not use `set -x` or echo secrets.

Destroy:

```bash
export TF_VAR_sql_admin_password='Demo-Only-Password-123!'
terraform destroy
unset TF_VAR_sql_admin_password
```

---

# Exercise 3 – External secret source: Azure Key Vault

Folder: `03-key-vault`

## Step A – Create a Key Vault and a secret

From the project root:

```bash
./scripts/create-key-vault-secret.sh "<SUBSCRIPTION_ID>" "<UNIQUE_KEY_VAULT_NAME>"
```

The script creates `rg-tf-secret-vault-demo`, an RBAC-enabled Key Vault, grants the signed-in user `Key Vault Secrets Officer`, then prompts for a dummy SQL password without echoing it. Use a SQL-compatible dummy password and wait for RBAC propagation if needed.

The secret is named `sql-admin-password`.

## Step B – Configure Terraform

```bash
cd 03-key-vault
cp terraform.tfvars.example terraform.tfvars
```

Fill in:
- `subscription_id`
- Unique `sql_server_name`
- `key_vault_name`
- `key_vault_resource_group`

The Terraform identity needs permission to read secrets from the vault. Assign `Key Vault Secrets User` at the vault scope to the identity running Terraform (the current signed-in user for local CLI use).

For example, from the project root, after setting the vault name:

```bash
KV_ID=$(az keyvault show --name "<KEY_VAULT_NAME>" --resource-group rg-tf-secret-vault-demo --query id -o tsv)
USER_OBJECT_ID=$(az ad signed-in-user show --query id -o tsv)
az role assignment create --assignee "$USER_OBJECT_ID" --role "Key Vault Secrets User" --scope "$KV_ID"
```

Wait for role assignment propagation.

Initialize and deploy:

```bash
terraform init -backend-config=backend.hcl
terraform validate
terraform plan
terraform apply
```

## Step C – Explain the important limitation

Terraform reads the Key Vault secret using `data.azurerm_key_vault_secret`, then passes the value into `azurerm_mssql_server.administrator_login_password`.

This demonstrates an external source, but **the secret value can still be stored in Terraform state** because Terraform needs to pass it to the SQL resource. Marking the output sensitive only redacts normal CLI display.

Key Vault protects the secret at rest and provides access control/auditing, but does not automatically prevent Terraform state exposure after Terraform reads and uses the secret.

## Production architecture discussion

For application runtime secrets, a stronger pattern is often:
- Store the secret in Azure Key Vault.
- Enable a managed identity on the application/VM/container.
- Grant that identity only `Key Vault Secrets User` (or the minimum required data-plane permission).
- Let the application retrieve the secret at runtime.
- Do not read the secret into Terraform if Terraform does not need its value.

This way Terraform provisions the identity and access policy/role assignment, while the application fetches the secret directly from Key Vault. Avoid putting secret values into Terraform resource arguments when a runtime retrieval design is possible.

---

## Comparison – three techniques

| Technique | Main benefit | What it does not solve |
|---|---|---|
| `sensitive = true` | Redacts values in normal CLI output | Does not encrypt state or plan data |
| `TF_VAR_...` | Keeps password out of `.tfvars` and Git | Does not stop state/plan storage |
| Azure Key Vault | Central secret storage, access control, rotation and audit capabilities | Terraform data-source values can still enter state when used in resource arguments |

## Cleanup

Destroy Terraform-managed SQL servers from each exercise directory before deleting the backend:

```bash
terraform destroy
```

For exercises 1 and 2, supply the dummy password again if Terraform asks for it. For exercise 3, Terraform reads the secret from Key Vault.

From the project root, remove workload groups:

```bash
./scripts/cleanup-workloads.sh
```

The Key Vault and remote-state resource groups are intentionally retained. After confirming all workload resources are destroyed and you no longer need the secret or state, delete them deliberately:

```bash
az group delete --name rg-tf-secret-vault-demo --yes --no-wait
az group delete --name rg-tfstate-secret-demo --yes --no-wait
```

Do not delete the state backend before Terraform destroy.

## Instructor recap questions

1. What does `sensitive = true` actually do?
2. What is the environment variable name for `sql_admin_password`?
3. Does using `TF_VAR_...` prevent a password from entering state?
4. What is the role of Azure Key Vault?
5. If Terraform reads a Key Vault secret and passes it to an Azure SQL resource, can the secret still enter state?
6. Why is runtime retrieval with managed identity often preferable for application secrets?

**Final takeaway:** Sensitive variables protect display, environment variables reduce source-control exposure, and Key Vault centralizes secret management. Combine them thoughtfully, and remember that Terraform state remains a critical security boundary.
