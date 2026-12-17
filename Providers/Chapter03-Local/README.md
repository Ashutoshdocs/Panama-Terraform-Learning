# Terraform Local Provider – Beginner Demo

This practical teaches the Local provider using local files. No cloud account or Azure login is needed.

## What is the Local provider?

The Local provider lets Terraform manage files on the machine where Terraform runs.

- `local_file`: creates and manages a normal file.
- `local_sensitive_file`: creates and manages a file whose content is marked sensitive by Terraform.
- `data.local_file`: reads an existing file; it does not manage or delete that file.

> Important: `local_sensitive_file` does not encrypt the file on disk. Protect the file and Terraform state. Do not put real secrets in this classroom demo.

## Project structure

```text
terraform-local-provider-demo/
├── README.md
├── versions.tf
├── main.tf
├── variables.tf
├── outputs.tf
├── sample-input.txt
└── .gitignore
```

## 1. Provider configuration

In `versions.tf`:

```hcl
terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}
```

`local` is the provider's local name. `hashicorp/local` is its Registry source address. `~> 2.5` allows compatible 2.5.x releases, but not 2.6.0 or later.

## 2. Operations in this demo

### Create a file

`local_file.welcome` creates `output/welcome.txt` using the `welcome_message` variable.

### Read an existing file

`data.local_file.input` reads `sample-input.txt`. A data source reads information; it does not create or manage the source file.

### Create a sensitive file

`local_sensitive_file.private_note` creates `output/private-note.txt`. Terraform treats its content as sensitive, but the file itself is not encrypted.

## 3. Run the demo

Run all commands from this project folder.

### Check Terraform and initialize

```bash
terraform version
terraform init
```

`terraform init` downloads the Local provider and creates `.terraform.lock.hcl`.

### Format and validate

```bash
terraform fmt
terraform validate
```

Expected validation message:

```text
Success! The configuration is valid.
```

### Preview

```bash
terraform plan
```

Look for the two resources to be created:
- `local_file.welcome`
- `local_sensitive_file.private_note`

The data source reads `sample-input.txt`; it is not a resource being created.

### Create the files

```bash
terraform apply
```

Enter `yes` when prompted.

The project now contains:

```text
output/
├── welcome.txt
└── private-note.txt
```

Read the welcome file:

Linux/macOS:
```bash
cat output/welcome.txt
```

PowerShell:
```powershell
Get-Content output/welcome.txt
```

### Read the existing input file

```bash
terraform output input_file_content
```

The output displays content read from `sample-input.txt`.

## 4. Update a file

Create a file named `terraform.tfvars` in the project folder:

```hcl
welcome_message = "Hello! I updated this file using Terraform."
```

Now run:

```bash
terraform plan
terraform apply
```

Terraform detects the changed content and updates `output/welcome.txt`.

Check the result:

```bash
cat output/welcome.txt
```

PowerShell:
```powershell
Get-Content output/welcome.txt
```

You can also supply the value directly:

```bash
terraform apply -var='welcome_message=Updated from the command line'
```

PowerShell:
```powershell
terraform apply -var 'welcome_message=Updated from the command line'
```

## 5. Change the input file

Edit `sample-input.txt`, save it, then run:

```bash
terraform plan
terraform apply
terraform output input_file_content
```

The data source reads the current file content during planning/applying.

## 6. Understand file permissions

The sensitive file resource uses:

```hcl
file_permission = "0600"
```

On Linux/macOS, this gives the file owner read/write permission and removes permissions for group and other users. Permission behavior differs across operating systems; do not assume POSIX permissions behave identically on Windows.

## 7. Delete the files

Run:

```bash
terraform destroy
```

Enter `yes`.

Terraform removes the files managed by its resources:
- `output/welcome.txt`
- `output/private-note.txt`

It does **not** delete `sample-input.txt`, because that file is only read by a data source.

## 8. Try these exercises

1. Change `welcome_message` and observe the plan.
2. Change `sample-input.txt` and inspect the output again.
3. Change the filename in `local_file.welcome`.
4. Add another `local_file` resource to create `output/student.txt`.
5. Run `terraform destroy` and observe which files are removed.

## 9. Key concepts

| Concept | Example |
|---|---|
| Provider | `local` |
| Provider source | `hashicorp/local` |
| Resource | `local_file.welcome` |
| Sensitive resource | `local_sensitive_file.private_note` |
| Data source | `data.local_file.input` |
| Input variable | `welcome_message` |
| Output | `input_file_content` |

## 10. Common issues

**File does not exist:** Ensure `sample-input.txt` is present in the project directory. The data source reads an existing file; it does not create it.

**Provider not installed:** Run `terraform init`.

**A managed file was manually edited:** Terraform may detect the difference and restore the content declared in configuration during a later plan/apply.

**A file disappeared after destroy:** This is expected for files managed by Terraform resources. Back up files you need before destroying resources.

## Quick revision

1. What does the Local provider do?
2. What is the difference between a resource and a data source?
3. Which resource creates a normal file?
4. Which resource marks content as sensitive?
5. Does `local_sensitive_file` encrypt the file on disk?
6. Why does destroy remove the generated files but not `sample-input.txt`?

## Summary

- `local_file` creates and manages a file.
- `local_sensitive_file` manages a file whose content is marked sensitive.
- `data.local_file` reads an existing file.
- `terraform apply` creates or updates managed files.
- `terraform destroy` deletes files managed by resources.

Official documentation: https://registry.terraform.io/providers/hashicorp/local/latest/docs
