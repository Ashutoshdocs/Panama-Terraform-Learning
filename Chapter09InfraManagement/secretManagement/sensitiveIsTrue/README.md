# Terraform Practical - Secret Handling

## 1. Objective

This practical teaches how Terraform handles sensitive input values and why marking a value as `sensitive` does not encrypt it or remove it from Terraform state.

You will learn:

1. How to declare sensitive variables.
2. How to supply secrets interactively, through environment variables, or through a local tfvars file.
3. How `sensitive = true` masks values in normal CLI output.
4. How to inspect Terraform state and understand the exposure risk.
5. Why local state, saved plans, logs, and source control must be protected.
6. How to avoid committing secrets and how to use a remote state backend securely.

## 2. Files in this project

```text
terraform-secret-handling-practical/
├── providers.tf
├── variables.tf
├── main.tf
├── outputs.tf
├── terraform.tfvars.example
├── .gitignore
└── README.md
```

## 3. Understand the Terraform code first

### providers.tf

The practical uses the Random provider to generate a sample server name. It does not create a real database or cloud resource.

### variables.tf

```hcl
variable "db_username" {
  type      = string
  sensitive = true
}

variable "db_password" {
  type        = string
  sensitive   = true
  min_length  = 12
}
```

`sensitive = true` tells Terraform to redact the value in many normal CLI displays. It does not encrypt the value in state or make it safe to commit.

### main.tf

The example stores the username and password inside `terraform_data` so that students can observe the difference between display redaction and state storage.

**This is intentionally a teaching example, not a production design. Do not store production passwords in `terraform_data` or other Terraform-managed resource attributes.** The values can be recorded in Terraform state and saved plan files.

### outputs.tf

Sensitive outputs are normally hidden in CLI output. This is a display safeguard, not a state-protection mechanism.

---

## 4. What must be done before running Terraform?

1. Install Terraform 1.5 or later.
2. Open a terminal in this project directory.
3. Do not use a real production password. Use a temporary demonstration value.
4. Ensure `.gitignore` is present before creating any local tfvars file.
5. Decide which input method you will demonstrate: interactive, environment variable, or tfvars file.
6. Do not upload state files or saved plan files to Git or public locations.

Check the installation:

```bash
terraform version
```

Initialize the project:

```bash
terraform init
terraform fmt
terraform validate
```

---

## 5. Method 1 - Interactive secret entry

First, make sure there is no `terraform.tfvars` file and no `TF_VAR_db_password` environment variable set.

Run:

```bash
terraform plan
```

Terraform prompts for `db_username` and `db_password` because no values were provided.

Enter temporary demo values when prompted. Terraform normally hides the input for sensitive variables.

Apply:

```bash
terraform apply
```

Enter the values again if prompted and approve the plan.

**Teaching point:** Interactive entry avoids putting the secret directly in the command line or in a committed file. It does not prevent Terraform from storing values in state when the configuration uses them in managed resource arguments.

---

## 6. Method 2 - Environment variables

Terraform automatically reads environment variables with the `TF_VAR_` prefix.

### Linux / macOS / Git Bash

```bash
export TF_VAR_db_username="dbadmin"
read -s -p "Enter demo database password: " TF_VAR_db_password
export TF_VAR_db_password
echo
```

Run:

```bash
terraform plan
terraform apply
```

When finished, clear the shell variables:

```bash
unset TF_VAR_db_username
unset TF_VAR_db_password
```

### Windows PowerShell

```powershell
$env:TF_VAR_db_username = "dbadmin"
$securePassword = Read-Host "Enter demo database password" -AsSecureString
$env:TF_VAR_db_password = [System.Net.NetworkCredential]::new("", $securePassword).Password
```

Run Terraform:

```powershell
terraform plan
terraform apply
```

Clear the variables when finished:

```powershell
Remove-Item Env:TF_VAR_db_username
Remove-Item Env:TF_VAR_db_password
```

Environment variables reduce the chance of committing secrets in `.tf` files. They are not a complete secret-management system: processes, shell sessions, CI logs, crash dumps, or debugging tools may expose them.

Avoid passing secrets directly as command-line arguments such as `-var="db_password=..."`, because command lines can be recorded in shell history or process listings.

---

## 7. Method 3 - Local terraform.tfvars file

Copy the example file:

```bash
cp terraform.tfvars.example terraform.tfvars
```

PowerShell:

```powershell
Copy-Item terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with temporary demo values:

```hcl
db_username = "dbadmin"
db_password = "REPLACE_WITH_A_STRONG_DEMO_PASSWORD"
```

Run:

```bash
terraform plan
terraform apply
```

The `.gitignore` file excludes `terraform.tfvars` and `*.auto.tfvars`. Confirm it is ignored:

```bash
git check-ignore -v terraform.tfvars
```

**Important:** A `.gitignore` rule prevents new untracked files from being added accidentally. It does not remove a file that was already committed. If a secret was committed, rotate/revoke it and remove it from repository history using your organization's approved process.

---

## 8. Step - Observe sensitive output masking

Run:

```bash
terraform output
```

The sensitive outputs should be marked as sensitive rather than displayed in plain text.

Terraform allows deliberate reveal:

```bash
terraform output -raw username
terraform output -raw password
```

Use the password command only in this disposable lab, and avoid screenshots, recordings, shared terminals, or logs.

**Teaching point:** `sensitive = true` primarily controls display. It is not encryption, hashing, access control, or a guarantee that the value is absent from state.

---

## 9. Critical demonstration - inspect Terraform state

The `terraform_data.database` resource deliberately stores the values in its `input`.

Run:

```bash
terraform state list
terraform state show terraform_data.database
```

The `terraform state show` command may redact sensitive values in its presentation depending on the attribute and Terraform version. To demonstrate why state must still be treated as sensitive, inspect the raw state locally:

```bash
terraform state pull > state-demo-backup.json
```

Open `state-demo-backup.json` in a secure local editor and search for the demo username/password. Do not paste the file into chat, upload it, or commit it.

The raw state can contain the secret value even though the normal output is masked.

Delete the state backup securely after the exercise, following your organization's data-handling policy.

**Why does this happen?** Terraform needs to record resource attributes to compare the desired configuration with real infrastructure. Marking a value sensitive does not automatically prevent it from being stored.

---

## 10. What is the safer production approach?

Use Terraform to provision infrastructure, but avoid passing long-lived credentials through Terraform-managed resource arguments whenever possible.

Preferred approaches depend on the target service:

- Use managed identities or workload identity federation instead of long-lived client secrets where supported.
- Use Azure Key Vault, HashiCorp Vault, or an approved secrets manager to store and rotate application credentials.
- Have the application retrieve its runtime secret using its managed identity, rather than retrieving the secret in Terraform and writing it into a resource argument.
- If Terraform must read a secret, remember that data source values can still be recorded in state. Protect the backend and restrict state access.
- Use a remote backend with encryption, access controls, audit logging, and state locking.
- Do not commit `terraform.tfvars`, state files, saved plans, crash logs, or secret-bearing pipeline artifacts.
- Do not print secrets in outputs, pipeline logs, debug logs, or shell command lines.

### Azure Key Vault and Terraform

A common misconception is that reading a secret from Azure Key Vault means Terraform state will not contain it. If Terraform reads a Key Vault secret and then passes the value into a managed resource argument, that value may be recorded in Terraform state.

For application runtime secrets, a stronger design is often:

1. Store the secret in Key Vault.
2. Enable a managed identity on the VM, App Service, or other workload.
3. Grant that identity permission to read the required secret.
4. Let the application retrieve the secret at runtime.
5. Keep the secret value out of Terraform configuration and resource arguments.

---

## 11. Remote state protection

For team environments, use a remote backend such as Azure Storage with:

- Storage encryption at rest.
- Azure RBAC with least privilege.
- Restricted network access where practical.
- State locking and consistency controls.
- Versioning and recovery controls.
- Audit logging.

Remote state is not automatically safe merely because it is remote. Anyone with sufficient state read permissions may be able to retrieve secrets stored in it.

Never store backend access keys or credentials directly in the backend configuration file. Prefer Azure CLI authentication, managed identity, or workload identity federation where supported by the backend.

---

## 12. Cleanup

This lab creates only a random pet and a `terraform_data` object in local Terraform state. It does not create billable Azure resources.

Destroy the demo:

```bash
terraform destroy
```

Remove local demo variable files and state backups after the exercise:

```bash
rm -f terraform.tfvars state-demo-backup.json
```

PowerShell:

```powershell
Remove-Item terraform.tfvars, state-demo-backup.json -ErrorAction SilentlyContinue
```

Also clear any environment variables set during the exercise.

---

## 13. Classroom teaching sequence

1. Explain what a secret is: password, API token, database credential, client secret.
2. Show `sensitive = true` in variable declarations.
3. Run `terraform plan` and enter values interactively.
4. Repeat using `TF_VAR_` environment variables.
5. Repeat using a local `terraform.tfvars` file and explain `.gitignore`.
6. Show how Terraform masks sensitive outputs.
7. Explain that masking does not encrypt state.
8. Use the lab's `terraform_data` object to demonstrate the state exposure risk.
9. Explain why production applications should retrieve runtime secrets from Key Vault using managed identity.
10. Finish with remote state protection, least privilege, rotation, and cleanup.

## Key takeaway

- **Sensitive variable:** reduces accidental display.
- **Environment variable:** avoids writing the secret directly in Terraform source or command-line arguments.
- **`.gitignore`:** helps prevent accidental source-control commits.
- **Remote backend security:** protects state access and storage.
- **Managed identity + runtime Key Vault access:** often avoids passing long-lived application secrets through Terraform.

No single one of these controls replaces the others.
