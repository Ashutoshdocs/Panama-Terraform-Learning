# Azure Terraform Secrets Exposure Demo

A practical, Azure-based lab showing why Terraform secrets need protection.
The lab creates an Azure Resource Group and an **Azure SQL logical server**
(no SQL database or compute tier). It deliberately uses a dummy password so
students can inspect where Terraform records it.

> **Safety:** Use only the dummy password in this lab. Never use production
> credentials. The SQL logical server has no database attached, but Azure
> resource creation and storage can still incur charges. Delete the workload
> resource group when finished. Keep the separate state resource group until
> you have safely destroyed the Terraform-managed resources and no longer need
> the state.

## Learning objectives

Students will see four secret exposure points:

1. **Terraform state** – the SQL administrator password is present in state.
2. **Logs and console output** – sensitive values are normally redacted, but
   commands/scripts can explicitly reveal them and CI logs may retain output.
3. **Version control** – a committed `.tfvars` file can remain in Git history.
4. **Saved plan files** – plan files and JSON plan output must be treated as
   confidential artifacts.

They will also learn the difference between `sensitive = true` and encryption,
and why an Azure Storage remote backend needs identity-based access control.

## Architecture

- Azure Resource Group: `rg-tf-secrets-demo`
- Azure SQL logical server: no database is created
- Azure Storage Account: separate resource group, stores remote Terraform state
- Blob container: `tfstate`
- Authentication: Azure CLI / Microsoft Entra ID
- Backend data access: `Storage Blob Data Contributor`

## Prerequisites

- Azure subscription
- Azure CLI
- Terraform 1.5+
- Bash shell (Azure Cloud Shell or Linux VM)
- Permissions to create resource groups, SQL servers, storage accounts, and role assignments

Login and select your subscription:

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
terraform version
```

## Part 1 – Create the remote state storage account

The backend storage account is bootstrapped separately because Terraform cannot
use a backend that it has not yet created.

Choose a globally unique storage account name: 3–24 lowercase letters/numbers.

```bash
chmod +x scripts/*.sh
./scripts/bootstrap-state.sh "<SUBSCRIPTION_ID>" "<UNIQUE_STORAGE_ACCOUNT_NAME>"
```

The script creates:
- `rg-tfstate-secrets-demo`
- A Standard_LRS StorageV2 account with HTTPS-only and TLS 1.2
- A private `tfstate` blob container
- A `Storage Blob Data Contributor` role assignment for the signed-in user

Role assignment propagation may take a few minutes. If container creation fails
with an authorization error, wait and rerun the container-create command shown
in the script.

Copy and edit the backend configuration:

```bash
cp backend.hcl.example backend.hcl
```

Edit `backend.hcl` and replace `REPLACEWITHUNIQUESTORAGE` with the exact storage
account name you created.

Initialize Terraform with the Azure Storage backend:

```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars: set subscription_id and a globally unique SQL server name.
terraform init -backend-config=backend.hcl
```

The backend uses Microsoft Entra ID authentication (`use_azuread_auth = true`).
The signed-in identity needs the `Storage Blob Data Contributor` data-plane role
on the storage account or container. Avoid storage account keys where possible.

## Part 2 – Create the Azure SQL logical server

Review `variables.tf` and `main.tf`.

Explain the important line:

```hcl
variable "sql_admin_password" {
  type      = string
  sensitive = true
}
```

The sensitive flag tells Terraform to redact the value in normal CLI output.
It does **not** encrypt the value in state or remove it from plan data.

Run:

```bash
terraform validate
terraform plan -out=azure-demo.tfplan
```

Ask students:
- Is the password shown in the normal plan output?
- Does redaction mean Terraform has not stored it?
- What happens if the saved plan is copied to a public artifact location?

Apply:

```bash
terraform apply azure-demo.tfplan
```

This creates an Azure SQL logical server only. No SQL database is provisioned.

## Part 3 – Prove the password is in remote state

Pull a copy of the remote state for inspection:

```bash
terraform state pull > state-copy.json
grep -n "Demo-Only-Password-123!" state-copy.json
```

Expected observation: the dummy SQL administrator password can be found in
the raw state JSON.

This is the core lesson: `sensitive = true` is not state encryption.

The remote backend improves team workflows and can provide secure storage,
locking, and access control when configured correctly. However, any identity
that has permission to read the state can potentially read the secret values
stored in it. Protect state access with least privilege and audit access.

## Part 4 – Demonstrate sensitive output behavior

```bash
terraform output
```

The sensitive output should be redacted.

Now explicitly request its raw value:

```bash
terraform output -raw sql_admin_password
```

This prints the dummy password. Explain that a script or pipeline can also
print a secret if it deliberately requests or echoes it.

Optional unsafe-output exercise:
1. Uncomment `sql_admin_password_unsafe` in `main.tf`.
2. Run `terraform apply`.
3. Run `terraform output`.
4. Observe that an output not marked sensitive can display the value.
5. Comment it out again and apply.

## Part 5 – Inspect the saved plan

The saved plan is a confidential artifact:

```bash
terraform show azure-demo.tfplan
terraform show -json azure-demo.tfplan > plan.json
grep -n "Demo-Only-Password-123!" plan.json
```

The JSON plan representation can contain the sensitive value. Do not publish
plan files or plan JSON, attach them to public tickets, or retain them as
ordinary build artifacts. Restrict access and retention in CI/CD.

## Part 6 – Demonstrate the Git history mistake

This exercise uses only the dummy password.

```bash
git init
git add main.tf variables.tf terraform.tfvars.example .gitignore
git commit -m "Add Terraform Azure demo"
```

Now deliberately force-add the ignored local tfvars file:

```bash
git add -f terraform.tfvars
git commit -m "Accidentally commit demo credentials"
git rm --cached terraform.tfvars
git commit -m "Remove credentials file from current tree"
git show HEAD~1:terraform.tfvars
```

The old commit still contains the password. Removing the file from the latest
version does not erase Git history.

For a real leaked credential: revoke or rotate it immediately, then follow
your repository host's incident-response and history-cleanup process. Rewriting
history alone does not make a compromised credential safe again.

## Part 7 – Logs and CI/CD discussion

Terraform normally redacts values marked sensitive in human-readable output.
However, do not assume every diagnostic, wrapper script, shell trace, or pipeline
step is safe.

Avoid:
- `set -x` around secret-handling commands
- `echo "$TF_VAR_sql_admin_password"`
- Printing `terraform output -raw` in pipeline logs
- Publishing state, plan, or plan JSON as broadly accessible artifacts
- Enabling verbose Terraform logs in shared CI without reviewing access and retention

Environment variable example (use a dummy value only):

```bash
export TF_VAR_sql_admin_password='Demo-Only-Password-123!'
terraform plan
unset TF_VAR_sql_admin_password
```

This avoids placing the password directly in the `.tfvars` file, but it does
**not** prevent Terraform from storing the value in state or plan data. Environment
variables are also visible to sufficiently privileged processes and may leak if
scripts print them.

## Part 8 – What protections should be used in real projects?

| Exposure point | Recommended protection |
|---|---|
| State | Remote Azure Storage backend, Microsoft Entra ID auth, least-privilege RBAC, encryption at rest, secure transport, state locking |
| Logs/output | Do not echo secrets; avoid raw output; restrict log access and retention; review diagnostic output |
| Git | `.gitignore`, secret scanning, avoid committing `.tfvars`, inject secrets from a secure pipeline store |
| Plan files | Treat as confidential; restrict artifact permissions and retention; do not publish plan JSON |

For production, consider retrieving secrets from a dedicated secret manager such
as Azure Key Vault or HashiCorp Vault. Be aware that if Terraform reads a secret
and passes it to a resource argument, that value may still be recorded in Terraform
state. A secret manager does not automatically prevent state exposure.

## Part 9 – Cleanup

First destroy the SQL server and resource group using the same initialized
Terraform working directory:

```bash
terraform destroy
```

Then remove local lab artifacts:

```bash
rm -f azure-demo.tfplan plan.json state-copy.json
rm -f terraform.tfstate terraform.tfstate.backup
```

The remote state storage resource group is deliberately kept separate. After
you have confirmed the workload is destroyed and you no longer need the state,
you may delete the state resource group from Azure:

```bash
az group delete --name rg-tfstate-secrets-demo --yes --no-wait
```

Do not delete the state backend before `terraform destroy`, or Terraform may
lose the state it needs to manage and destroy the workload.

## Instructor summary

Ask students these questions:

1. Does `sensitive = true` encrypt the password? **No.**
2. Can a password be present in Terraform state? **Yes.**
3. Does remote state automatically mean nobody can read secrets? **No. Access must be controlled.**
4. Does using `TF_VAR_...` stop Terraform from storing the value in state? **No.**
5. Can a saved plan contain sensitive values? **Yes. Treat it as confidential.**
6. If a secret is committed and later deleted, is it gone from Git history? **No. Rotate/revoke it.**

**Final takeaway:** Terraform needs values to manage infrastructure. The objective
is not merely to hide a password on screen; it is to protect every copy of that
secret throughout the Terraform workflow.
