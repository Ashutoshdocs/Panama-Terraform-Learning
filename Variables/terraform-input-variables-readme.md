# Terraform Input Variables – All Ways to Assign Values

## 1. Learning objectives

By the end of this lecture and practical, you will be able to:

- Declare Terraform input variables and understand variables without defaults.
- Supply values interactively, through CLI flags, environment variables, and variable files.
- Distinguish automatically loaded files from custom `.tfvars` files.
- Explain variable precedence and prove which value Terraform selects.

## 2. What is an input variable?

An input variable is a parameter that lets us provide values to a Terraform configuration without hardcoding them in a resource.

Instead of:

```hcl
resource "local_file" "pet" {
  filename = "/root/pets.txt"
  content  = "I love pets!"
}
```

declare a variable in `variables.tf`:

```hcl
variable "filename" {
  description = "Path of the file Terraform should create"
  type        = string
}
```

Then reference it in `main.tf`:

```hcl
resource "local_file" "pet" {
  filename = var.filename
  content  = "I love pets!"
}
```

`var.filename` means “use the value assigned to the input variable named `filename`.”

The `default` argument is optional. If a required variable has no default and Terraform cannot find a value for it, Terraform prompts for one when running interactively.

## 3. Create the lab folder

Create a folder named `terraform-input-variables` and open it in VS Code.

```text
terraform-input-variables/
├── main.tf
├── variables.tf
├── terraform.tfvars
├── variable.auto.tfvars
└── README.md
```

You can create the files as you reach each section.

## 4. Configure the local provider and resource

This lab uses the `local` provider. It creates a file on the computer where Terraform runs; it does not create an Azure resource.

Create `main.tf`:

```hcl
terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "pet" {
  filename = var.filename
  content  = "This file was created by Terraform."
}
```

Create `variables.tf`:

```hcl
variable "filename" {
  description = "Path of the file Terraform should create"
  type        = string
}
```

Notice that `filename` has no default value.

Initialize the working directory:

```bash
terraform init
```

## 5. Method 1 – Interactive input

Run:

```bash
terraform plan
```

Terraform needs a value for `filename`, so it prompts you:

```text
var.filename
  Path of the file Terraform should create

  Enter a value:
```

Enter:

```text
./pets.txt
```

Terraform uses this value to prepare the plan. You can also run `terraform apply`; if no value has been supplied elsewhere, Terraform prompts you then. Review the proposed changes and type `yes` to approve.

Verify the created file:

```bash
cat pets.txt
```

Windows PowerShell:

```powershell
Get-Content .\pets.txt
```

**Important:** Terraform prompts only for variables required by the configuration that do not already have a value. A variable with a default normally does not need a prompt.

## 6. Method 2 – Command-line `-var`

Use `-var` followed by `VARIABLE_NAME=VALUE`:

```bash
terraform plan -var="filename=./cats.txt"
terraform apply -var="filename=./cats.txt"
```

You can pass multiple variables by repeating `-var`:

```bash
terraform plan \
  -var="filename=./cats.txt" \
  -var="length=2"
```

The second example requires a declared `length` variable that is used by the configuration. The current lab declares only `filename`.

Windows PowerShell:

```powershell
terraform plan -var="filename=./cats.txt"
terraform apply -var="filename=./cats.txt"
```

**When useful:** quick tests, one-off runs, or explicit overrides in scripts and pipelines. Avoid putting passwords or other secrets directly on command lines because command history and process information may expose them.

## 7. Method 3 – Environment variables (`TF_VAR_`)

Terraform reads environment variables named with this convention:

```text
TF_VAR_<variable_name>
```

For the Terraform variable `filename`, set `TF_VAR_filename`.

Linux, macOS, or Git Bash:

```bash
export TF_VAR_filename="./dogs.txt"
echo "$TF_VAR_filename"

terraform plan
terraform apply
```

Windows PowerShell:

```powershell
$env:TF_VAR_filename = ".\dogs.txt"

terraform plan
terraform apply
```

Remove it from the current PowerShell session:

```powershell
Remove-Item Env:TF_VAR_filename
```

The suffix must match the declared Terraform variable name. These examples set the variable only in the current shell session; another terminal or CI job may have a different environment.

## 8. Method 4 – `terraform.tfvars`

When a project has many variables, putting every value on the command line becomes inconvenient. A variable definition file lets you group assignments.

Create `terraform.tfvars`:

```hcl
filename = "./pets-from-tfvars.txt"
```

This file uses HCL assignment syntax. It contains variable values, not `variable` blocks.

Correct in a `.tfvars` file:

```hcl
filename = "./pets-from-tfvars.txt"
```

Variable declaration belongs in a `.tf` file such as `variables.tf`, not in the `.tfvars` file.

Run:

```bash
terraform plan
terraform apply
```

Terraform automatically loads a file named `terraform.tfvars` or `terraform.tfvars.json` in the root module directory.

### JSON variable file

Create `terraform.tfvars.json`:

```json
{
  "filename": "./pets-from-json.txt"
}
```

Terraform automatically loads this standard JSON variable file too. For a clean demonstration, avoid keeping both standard files with different values for the same variable unless you are intentionally testing precedence.

## 9. Automatically loaded `.auto.tfvars` files

Terraform automatically loads files in the root module directory that end with:

- `.auto.tfvars`
- `.auto.tfvars.json`

Create `variable.auto.tfvars`:

```hcl
filename = "./pets-from-auto-tfvars.txt"
```

Then run:

```bash
terraform plan
terraform apply
```

If multiple auto-loaded files assign the same variable, Terraform processes them in lexical (alphabetical) order. A later file can override an earlier one.

For example:

```text
01-common.auto.tfvars
02-environment.auto.tfvars
03-local.auto.tfvars
```

If all three set `filename`, the value in `03-local.auto.tfvars` wins among these three files.

## 10. Custom variable files and `-var-file`

A variable file can have another name, such as `variable.tfvars`, but Terraform does not automatically load arbitrary `.tfvars` names.

Create `variable.tfvars`:

```hcl
filename = "./pets-from-custom-file.txt"
```

Load it explicitly:

```bash
terraform plan -var-file="variable.tfvars"
terraform apply -var-file="variable.tfvars"
```

You can also pass a JSON file explicitly:

```bash
terraform plan -var-file="qa.tfvars.json"
```

### File-name comparison

| File name | Automatically loaded? | How to use |
|---|---:|---|
| `terraform.tfvars` | Yes | Run Terraform normally |
| `terraform.tfvars.json` | Yes | Run Terraform normally |
| `dev.auto.tfvars` | Yes | Run Terraform normally |
| `dev.auto.tfvars.json` | Yes | Run Terraform normally |
| `variable.tfvars` | No | `-var-file="variable.tfvars"` |
| `qa.tfvars.json` | No | `-var-file="qa.tfvars.json"` |

## 11. Variable precedence – which value wins?

The same variable can receive values from multiple sources. For the sources in this lecture, the order from **lowest to highest priority** is:

1. Environment variables (`TF_VAR_name`).
2. `terraform.tfvars` or `terraform.tfvars.json`.
3. Automatically loaded `*.auto.tfvars` and `*.auto.tfvars.json` files, in lexical order.
4. Command-line `-var` and `-var-file` options.

Therefore, a value supplied using `-var` or `-var-file` overrides values supplied by the earlier sources. If the same variable is assigned more than once on the command line, the later command-line assignment takes precedence.

### Example from the lecture

Variable declaration:

```hcl
variable "filename" {
  type = string
}
```

Different sources assign:

| Source | Value |
|---|---|
| `TF_VAR_filename` | `/root/cats.txt` |
| `terraform.tfvars` | `/root/pets.txt` |
| `variable.auto.tfvars` | `/root/mypet.txt` |
| CLI `-var` | `/root/best-pet.txt` |

Command:

```bash
terraform apply -var="filename=/root/best-pet.txt"
```

**Selected value:**

```text
/root/best-pet.txt
```

The command-line `-var` has the highest priority among these sources.

For Windows, use Windows paths such as `C:/temp/best-pet.txt` or relative paths such as `./best-pet.txt`; `/root/...` is a Linux example.

## 12. Hands-on lab – prove variable precedence

This practical deliberately assigns a different value to `filename` through several methods. The created file will reveal which value Terraform selected.

### Step 1 – Declare the variable

`variables.tf`:

```hcl
variable "filename" {
  description = "File path selected through variable precedence"
  type        = string
}
```

### Step 2 – Use it in a resource

`main.tf`:

```hcl
terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "precedence_demo" {
  filename = var.filename
  content  = "Terraform selected this path: ${var.filename}"
}
```

### Step 3 – Set the environment variable

Linux, macOS, or Git Bash:

```bash
export TF_VAR_filename="./01-from-environment.txt"
```

Windows PowerShell:

```powershell
$env:TF_VAR_filename = ".\01-from-environment.txt"
```

### Step 4 – Create `terraform.tfvars`

```hcl
filename = "./02-from-terraform-tfvars.txt"
```

### Step 5 – Create `variable.auto.tfvars`

```hcl
filename = "./03-from-auto-tfvars.txt"
```

### Step 6 – Initialize and plan

```bash
terraform init
terraform plan
```

At this point, the auto-loaded file has higher priority than the environment variable and `terraform.tfvars`.

### Step 7 – Override all earlier values using `-var`

```bash
terraform plan -var="filename=./04-from-command-line.txt"
terraform apply -var="filename=./04-from-command-line.txt"
```

Type `yes` if Terraform asks you to confirm.

### Step 8 – Verify the result

Linux, macOS, or Git Bash:

```bash
cat 04-from-command-line.txt
```

Windows PowerShell:

```powershell
Get-Content .\04-from-command-line.txt
```

Expected content:

```text
Terraform selected this path: ./04-from-command-line.txt
```

This proves that the command-line value won.

### Step 9 – Test `-var-file`

Create `custom.tfvars`:

```hcl
filename = "./05-from-var-file.txt"
```

Run:

```bash
terraform plan -var-file="custom.tfvars"
terraform apply -var-file="custom.tfvars"
```

The custom file passed with `-var-file` takes precedence over the environment and automatically loaded variable files.

### Step 10 – Clean up

Remove the environment variable.

Linux, macOS, or Git Bash:

```bash
unset TF_VAR_filename
```

Windows PowerShell:

```powershell
Remove-Item Env:TF_VAR_filename
```

Destroy the Terraform-managed file:

```bash
terraform destroy
```

Review the proposed deletion and type `yes`.

Terraform removes the file currently tracked in state for this resource. Files left behind by earlier runs at different paths may remain; inspect and remove those separately if you want a completely clean lab folder.

## 13. Common mistakes and troubleshooting

### Mistake 1 – Variable name mismatch

Incorrect:

```bash
terraform plan -var="file_name=./pets.txt"
```

If the declaration is `variable "filename"`, the correct command is:

```bash
terraform plan -var="filename=./pets.txt"
```

### Mistake 2 – Incorrect environment variable name

Incorrect:

```bash
export TF_VAR_file_name="./pets.txt"
```

Correct:

```bash
export TF_VAR_filename="./pets.txt"
```

### Mistake 3 – Custom `.tfvars` file is not loaded

If you created `variable.tfvars`, this command will not automatically load it:

```bash
terraform plan
```

Use:

```bash
terraform plan -var-file="variable.tfvars"
```

### Mistake 4 – Terraform still prompts

Check that the variable name is correct, the environment variable is set in the same terminal, the standard or auto variable file is in the root module directory, and custom files are passed using `-var-file`.

### Mistake 5 – Secrets committed to Git

Do not commit passwords, tokens, private keys, or other secrets in `.tfvars` files.

A possible `.gitignore` pattern is:

```gitignore
*.tfvars
*.tfvars.json
!example.tfvars
```

Adjust this pattern for your project. Commit only safe example files with placeholder values. In CI/CD, use protected pipeline secrets and secure state storage. Terraform state can also contain sensitive values, so protect the backend.

## 14. Quick revision

| Method | Example | How the value is supplied |
|---|---|---|
| Interactive | `terraform apply` | Prompt if a required value is missing |
| CLI variable | `-var="filename=./pets.txt"` | Included in the command |
| Environment | `TF_VAR_filename` | Set in the process environment |
| Standard variable file | `terraform.tfvars` | Automatically loaded |
| Standard JSON file | `terraform.tfvars.json` | Automatically loaded |
| Auto variable file | `dev.auto.tfvars` | Automatically loaded |
| Custom variable file | `custom.tfvars` | Pass with `-var-file` |

### Precedence to remember

```text
Lowest priority
    |
    v
Environment variables (TF_VAR_)
    |
    v
terraform.tfvars / terraform.tfvars.json
    |
    v
*.auto.tfvars / *.auto.tfvars.json (alphabetical order)
    |
    v
-var and -var-file command-line options
    |
    v
Highest priority
```

## 15. Practice questions

1. What happens when a required input variable has no default and no value is supplied?
2. What is the correct environment variable name for a Terraform variable named `location`?
3. What is the difference between `terraform.tfvars` and `custom.tfvars`?
4. Which command-line option loads a custom variable definition file?
5. If `TF_VAR_filename` and `terraform.tfvars` both assign a value, which wins?
6. If `terraform.tfvars`, `dev.auto.tfvars`, and `-var` all assign a value, which wins?
7. Why should passwords not be stored in a public repository's `.tfvars` file?
8. What does `var.filename` mean inside a Terraform resource?

## 16. Key takeaway

Terraform supports several ways to provide input values. Use interactive prompts for learning and manual runs, `-var` for quick overrides, environment variables for process or pipeline injection, and variable definition files for managing many values.

Remember the precedence order:

**Environment variables → `terraform.tfvars` → auto-loaded variable files → command-line options.**
