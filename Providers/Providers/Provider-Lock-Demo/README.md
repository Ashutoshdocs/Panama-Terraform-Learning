# Practical: Upgrade and Fix the Terraform Provider Lock File

This practical follows the provider theory in the main project `README.md`.

## Objective

Learn how to:
- Initialize the AzureRM provider.
- Generate and inspect `.terraform.lock.hcl`.
- Change a provider version.
- Understand why normal `terraform init` can report a lock-file mismatch.
- Fix the mismatch using `terraform init -upgrade`.
- Select the earlier version again.

## Requirements

- Terraform installed.
- Internet access to download the provider.
- No Azure login or subscription is required.
- This practical does not create Azure resources.

Check Terraform:

```bash
terraform version
```

## Step 1 – Start with the initial version

The `versions.tf` file requires AzureRM `4.0.0`:

```hcl
version = "= 4.0.0"
```

Run:

```bash
terraform init
```

Terraform downloads the provider and creates `.terraform.lock.hcl`.

Check the selected version:

```bash
terraform version
```

Inspect the lock file:

Linux/macOS:
```bash
cat .terraform.lock.hcl
```

PowerShell:
```powershell
Get-Content .terraform.lock.hcl
```

Find the AzureRM provider entry. It should record version `4.0.0`.

## Step 2 – Change the required version

Open `versions.tf` and change:

```hcl
version = "= 4.0.0"
```

to:

```hcl
version = "= 4.1.0"
```

Save the file.

## Step 3 – Try normal initialization

Run:

```bash
terraform init
```

Terraform should report that the locked provider version does not match the new version constraint.

Why?

- The configuration now requires exactly `4.1.0`.
- The lock file still records `4.0.0`.
- Version `4.0.0` does not satisfy the new exact requirement.

This is the problem we want to demonstrate.

## Step 4 – Fix the mismatch

Run:

```bash
terraform init -upgrade
```

Terraform re-selects the provider version according to the updated requirement and updates the lock file.

Check:

```bash
terraform version
```

Inspect `.terraform.lock.hcl` again. It should now record `4.1.0`.

## Step 5 – Validate

```bash
terraform validate
```

The configuration should validate successfully.

## Step 6 – Practise selecting the earlier version

Change the version in `versions.tf` back to:

```hcl
version = "= 4.0.0"
```

Run:

```bash
terraform init
```

The lock file currently records `4.1.0`, so the exact version requirement no longer matches.

Fix it with:

```bash
terraform init -upgrade
```

Check:

```bash
terraform version
```

The selected version should now be `4.0.0`.

This shows that `-upgrade` re-selects versions according to the constraints. It can select an earlier version when the configuration requires one.

## Commands recap

| Command | Purpose |
|---|---|
| `terraform init` | Initializes and normally reuses the locked version |
| `terraform init -upgrade` | Re-selects provider versions and updates the lock file |
| `terraform version` | Checks the selected provider version |
| `terraform providers` | Shows provider requirements |
| `terraform validate` | Validates the configuration |

## Important notes

- Do not edit `.terraform.lock.hcl` manually.
- Commit `.terraform.lock.hcl` to Git.
- Do not commit `.terraform/`.
- Review lock-file changes after using `-upgrade`.
- This practical only changes local provider selection. It does not create, update or delete Azure resources.

## Clean up

Linux/macOS:

```bash
rm -rf .terraform .terraform.lock.hcl
```

PowerShell:

```powershell
Remove-Item -Recurse -Force .terraform
Remove-Item -Force .terraform.lock.hcl
```

## Quick questions

1. Which file records the selected provider version?
2. Which command creates the lock file?
3. Why can normal `terraform init` report a mismatch after changing the version constraint?
4. Which command fixes the mismatch?
5. Should you manually edit the lock file?
