# Terraform Variables Practical – Complete Hands-on Lab

A step-by-step Windows PowerShell practical to understand the different ways Terraform input variables receive values and how Terraform decides which value to use when multiple sources provide values.

---

## 1. Learning objectives

By completing this practical, you will learn how to:

- Initialize, validate, plan, apply, and destroy a Terraform configuration.
- Supply variables interactively.
- Load values from `terraform.tfvars`.
- Set values through PowerShell environment variables (`TF_VAR_...`).
- Pass values using `-var`.
- Load environment-specific files such as `dev.tfvars`, `qa.tfvars`, and `prod.tfvars`.
- Use automatically loaded `*.auto.tfvars` files.
- Demonstrate Terraform variable precedence.

## 2. Working folder

Open PowerShell and move to your practical folder:

```powershell
cd D:\1PANAMA_ACADEMY\TERRAFORM\Terraform-Variables-Practical
```

All commands in this guide assume that you are running them from this folder.

## 3. Expected project structure

Your folder should contain the Terraform configuration and the variable definition files used in the practical:

```text
Terraform-Variables-Practical/
│
├── main.tf
├── variables.tf
├── terraform.tfvars
├── variable.auto.tfvars
├── dev.tfvars
├── qa.tfvars
└── prod.tfvars
```

The exact Terraform resource depends on your lab configuration. This practical expects:

- A variable named `filename`.
- A variable named `content`.
- A resource that creates a local file using `var.filename` and `var.content`.

For example, the resource should be equivalent to:

```hcl
resource "local_file" "example" {
  filename = var.filename
  content  = var.content
}
```

And the variable declarations should be equivalent to:

```hcl
variable "filename" {
  description = "Name or path of the file to create"
  type        = string
}

variable "content" {
  description = "Content to write into the file"
  type        = string
}
```

Your provider configuration must include the HashiCorp Local provider. Run `terraform init` to install it.

> **Important:** The `.tfvars` files contain assignments to variables. They do not contain `variable` blocks or resource blocks.

## 4. Before you start – understand the variable files

You will use these files during the practical:

| File | Purpose |
|---|---|
| `terraform.tfvars` | Automatically loaded standard variable file |
| `variable.auto.tfvars` | Automatically loaded because its name ends in `.auto.tfvars` |
| `dev.tfvars` | Custom development values; must be passed using `-var-file` |
| `qa.tfvars` | Custom QA values; must be passed using `-var-file` |
| `prod.tfvars` | Custom production values; must be passed using `-var-file` |

Example contents (your lab may use different values):

`terraform.tfvars`

```hcl
filename = "terraform-file.txt"
content  = "Created using terraform.tfvars"
```

`variable.auto.tfvars`

```hcl
filename = "auto-file.txt"
content  = "Created using auto.tfvars"
```

`dev.tfvars`

```hcl
filename = "dev-file.txt"
content  = "Created using DEV variables"
```

`qa.tfvars`

```hcl
filename = "qa-file.txt"
content  = "Created using QA variables"
```

`prod.tfvars`

```hcl
filename = "prod-file.txt"
content  = "Created using PROD variables"
```

Keep these example values consistent with your own files if you want the observations below to match exactly.

---

# Practical execution

## STEP 1 – Initialize and validate Terraform

Run:

```powershell
terraform init
```

**What happens?**

- Terraform initializes the working directory.
- Required providers are downloaded.
- The local Terraform working environment is prepared.

Validate the configuration:

```powershell
terraform validate
```

Create a plan:

```powershell
terraform plan
```

If the required variables are not supplied by a default, variable file, or environment variable, Terraform may prompt you for them.

---

## STEP 2 – Interactive variables

In this step, we will temporarily move the automatically loaded variable files out of the way so Terraform has to ask us for the values.

Rename `terraform.tfvars`:

```powershell
Rename-Item terraform.tfvars terraform.tfvars.bak
```

Rename `variable.auto.tfvars`:

```powershell
Rename-Item variable.auto.tfvars variable.auto.tfvars.bak
```

Now run:

```powershell
terraform apply
```

Terraform should prompt for the required variables.

For `filename`, enter:

```text
interactive.txt
```

For `content`, enter:

```text
Created Interactively
```

Review the plan and type `yes` when Terraform asks for confirmation.

Verify the file:

```powershell
Get-Content .\interactive.txt
```

Expected content:

```text
Created Interactively
```

### Clean up this run

```powershell
terraform destroy
```

Review the proposed deletion and type `yes`.

**Observe:** Terraform received the values from the interactive prompts because no other value source was available for these variables.

---

## STEP 3 – Use `terraform.tfvars`

Restore the standard variable file:

```powershell
Rename-Item terraform.tfvars.bak terraform.tfvars
```

Keep `variable.auto.tfvars.bak` renamed for now.

Run:

```powershell
terraform plan
terraform apply
```

Review the plan and type `yes`.

Observe the file:

```powershell
Get-ChildItem .\terraform-file.txt
Get-Content .\terraform-file.txt
```

The expected filename is `terraform-file.txt` if that is the value assigned in your `terraform.tfvars`.

Destroy the resource:

```powershell
terraform destroy
```

**Observe:** Terraform automatically loaded `terraform.tfvars`; you did not need to specify `-var-file`.

---

## STEP 4 – Use environment variables

To isolate this method, temporarily rename the standard variable file again:

```powershell
Rename-Item terraform.tfvars terraform.tfvars.bak
```

The auto variable file should still be renamed as `variable.auto.tfvars.bak`.

Set the variables in the current PowerShell session:

```powershell
$env:TF_VAR_filename = "environment.txt"
$env:TF_VAR_content  = "Created using Environment Variable"
```

Run:

```powershell
terraform plan
terraform apply
```

Review the plan and type `yes`.

Verify:

```powershell
Get-Content .\environment.txt
```

Destroy:

```powershell
terraform destroy
```

Remove the environment variables:

```powershell
Remove-Item Env:TF_VAR_filename
Remove-Item Env:TF_VAR_content
```

**Observe:** Terraform used the environment variables because the other variable files were temporarily unavailable.

> Environment variables set using `$env:` are available to the current PowerShell process and its child processes. Open a new PowerShell window and they will not normally be set there.

---

## STEP 5 – Use the `-var` command-line option

Pass the values directly in the Terraform command:

```powershell
terraform plan `
  -var="filename=commandline.txt" `
  -var="content=Created using Command Line"
```

Apply:

```powershell
terraform apply `
  -var="filename=commandline.txt" `
  -var="content=Created using Command Line"
```

Review the plan and type `yes`.

Verify:

```powershell
Get-Content .\commandline.txt
```

Destroy using the same variable values:

```powershell
terraform destroy `
  -var="filename=commandline.txt" `
  -var="content=Created using Command Line"
```

**Why pass the variables again during destroy?**

Terraform may need the input variables to evaluate the configuration during destroy. Supplying the same values avoids an interactive prompt or missing-variable error.

---

## STEP 6 – Use `dev.tfvars`

A custom variable file is not automatically loaded just because it ends in `.tfvars`. Pass it explicitly using `-var-file`.

Plan:

```powershell
terraform plan -var-file="dev.tfvars"
```

Apply:

```powershell
terraform apply -var-file="dev.tfvars"
```

Verify the filename and content specified in `dev.tfvars`.

Destroy:

```powershell
terraform destroy -var-file="dev.tfvars"
```

**Observe:** Terraform uses the values assigned in `dev.tfvars`.

---

## STEP 7 – Use `qa.tfvars`

Plan:

```powershell
terraform plan -var-file="qa.tfvars"
```

Apply:

```powershell
terraform apply -var-file="qa.tfvars"
```

Verify the file specified in `qa.tfvars`.

Destroy:

```powershell
terraform destroy -var-file="qa.tfvars"
```

**Observe:** The QA variable file supplies the input values for this run.

---

## STEP 8 – Use `prod.tfvars`

Plan:

```powershell
terraform plan -var-file="prod.tfvars"
```

Apply:

```powershell
terraform apply -var-file="prod.tfvars"
```

Verify the file specified in `prod.tfvars`.

Destroy:

```powershell
terraform destroy -var-file="prod.tfvars"
```

**Observe:** The production variable file supplies the input values for this run.

> This is a learning exercise using local files. In a real production deployment, protect production credentials and state, use approval controls, and do not commit secrets to source control.

---

## STEP 9 – Use `*.auto.tfvars`

Restore the automatically loaded variable file:

```powershell
Rename-Item variable.auto.tfvars.bak variable.auto.tfvars
```

Keep `terraform.tfvars` out of the way so that it does not also provide values:

```powershell
if (Test-Path .\terraform.tfvars) {
    Rename-Item terraform.tfvars terraform.tfvars.bak
}
```

Run:

```powershell
terraform plan
terraform apply
```

Review the plan and type `yes`.

Verify:

```powershell
Get-Content .\auto-file.txt
```

The expected filename is `auto-file.txt` if that is the value in `variable.auto.tfvars`.

Destroy:

```powershell
terraform destroy
```

**Observe:** Terraform automatically loads `variable.auto.tfvars` because the filename ends with `.auto.tfvars`.

---

## STEP 10 – Demonstrate variable precedence

Now we will assign different values to the same variable using several methods and see which value wins.

### 10.1 Set an environment variable

```powershell
$env:TF_VAR_filename = "environment.txt"
```

### 10.2 Create or update `terraform.tfvars`

```hcl
filename = "terraform.txt"
```

### 10.3 Update `variable.auto.tfvars`

```hcl
filename = "auto.txt"
```

### 10.4 Run Terraform with `-var`

```powershell
terraform plan -var="filename=commandline.txt"
```

Apply:

```powershell
terraform apply -var="filename=commandline.txt"
```

Review the plan and type `yes`.

### Question – which file is created?

<details>
<summary>Expected result</summary>

```text
commandline.txt
```

**Reason:** The command-line `-var` value has higher precedence than the environment variable, `terraform.tfvars`, and automatically loaded `.auto.tfvars` values.

</details>

Verify the result:

```powershell
Get-ChildItem .\commandline.txt
```

Destroy the resource:

```powershell
terraform destroy -var="filename=commandline.txt"
```

Remove the environment variable:

```powershell
Remove-Item Env:TF_VAR_filename
```

### Important note about this precedence test

This test intentionally focuses on `filename`. If your `content` variable is also required and has no default, make sure it is supplied by one of the variable files or pass it explicitly with `-var`.

Also, before repeating the test, check which `.tfvars` files are currently present. Terraform loads all matching automatic files, so leftover files from earlier steps can affect the result.

---

# 5. Terraform variable precedence

From **lowest priority to highest priority**, the relevant order is:

| Priority | Source | Example |
|---:|---|---|
| 1 – Lowest | Default value in variable declaration | `default = "default.txt"` |
| 2 | Environment variable | `$env:TF_VAR_filename = "environment.txt"` |
| 3 | Standard variable file | `terraform.tfvars` |
| 4 | Automatically loaded variable files | `*.auto.tfvars`, processed alphabetically |
| 5 – Highest | Command-line variable options | `-var` and `-var-file` |

Visual summary:

```text
             HIGHEST PRIORITY
                    |
                    v
           -var / -var-file
                    |
                    v
             *.auto.tfvars
          (alphabetical order)
                    |
                    v
             terraform.tfvars
                    |
                    v
           TF_VAR_ environment
                    |
                    v
              default value
                    |
                    v
              LOWEST PRIORITY
```

**Remember:** `-var` and `-var-file` are both command-line sources at the highest precedence level. If multiple command-line assignments provide the same variable, the later assignment takes precedence.

---

# 6. Useful Terraform commands

| Command | Purpose |
|---|---|
| `terraform init` | Initialize the working directory and install providers |
| `terraform fmt` | Format Terraform configuration files |
| `terraform validate` | Validate configuration syntax and internal consistency |
| `terraform plan` | Preview proposed infrastructure changes |
| `terraform show` | Display a saved plan or current state |
| `terraform output` | Display configured output values |
| `terraform state list` | List resources tracked in Terraform state |
| `terraform apply` | Apply the proposed changes |
| `terraform destroy` | Destroy resources managed by the configuration |

Run formatting and validation:

```powershell
terraform fmt
terraform validate
```

Inspect state-managed resources:

```powershell
terraform state list
```

---

# 7. Troubleshooting

### Terraform says a required variable is not set

- Check that the variable is declared in a `.tf` file.
- Check that the variable name is spelled exactly the same in the `.tfvars` file or command.
- Check that the expected variable file is in the current root module folder.
- Remember that a custom file such as `dev.tfvars` needs `-var-file="dev.tfvars"`.

### Terraform creates a file with an unexpected name

- Check whether `terraform.tfvars` exists.
- Check every `*.auto.tfvars` and `*.auto.tfvars.json` file in the root module.
- Check the `TF_VAR_...` environment variables in the current PowerShell session.
- Check the command for `-var` and `-var-file` options.
- Apply the precedence order shown above.

### A rename command fails

Check the current filenames:

```powershell
Get-ChildItem -Force
```

Do not rename a file to a destination name that already exists. Restore files using the matching `.bak` names created in the earlier steps.

### Check environment variables

```powershell
Get-ChildItem Env:TF_VAR*
```

Remove a variable when finished:

```powershell
Remove-Item Env:TF_VAR_filename
Remove-Item Env:TF_VAR_content
```

---

# 8. Final cleanup checklist

Before finishing the practical:

- [ ] Run `terraform destroy` and confirm the managed resource is removed.
- [ ] Remove the temporary environment variables.
- [ ] Restore the original variable files if you renamed them.
- [ ] Check for leftover files created by earlier runs.
- [ ] Run `terraform fmt` and `terraform validate`.

To inspect the folder:

```powershell
Get-ChildItem -Force
```

To restore the standard variable file if it is currently named `.bak`:

```powershell
if (Test-Path .\terraform.tfvars.bak) {
    if (Test-Path .\terraform.tfvars) {
        Remove-Item .\terraform.tfvars
    }
    Rename-Item .\terraform.tfvars.bak .\terraform.tfvars
}
```

To restore the auto variable file if it is currently named `.bak`:

```powershell
if (Test-Path .\variable.auto.tfvars.bak) {
    if (Test-Path .\variable.auto.tfvars) {
        Remove-Item .\variable.auto.tfvars
    }
    Rename-Item .\variable.auto.tfvars.bak .\variable.auto.tfvars
}
```

Only run the restore commands if those `.bak` files exist and you want the original files back.

---

## 9. Practice questions

1. What happens when a required variable has no default and no other value is supplied?
2. What is the naming convention for an environment variable that supplies `filename`?
3. Why does `dev.tfvars` need the `-var-file` option?
4. What is the difference between `terraform.tfvars` and `variable.auto.tfvars`?
5. In the precedence test, why does `commandline.txt` win?
6. If two `.auto.tfvars` files assign different values to the same variable, how does Terraform decide which value wins?
7. Why should secrets not be committed in a public repository's variable files?
8. Why might you need to pass the same variable values to `terraform destroy`?

## 10. Key takeaway

Terraform input variables can be supplied interactively, through environment variables, through automatically loaded variable files, through custom variable files, or directly on the command line.

For this practical, remember:

**Default → Environment → `terraform.tfvars` → `*.auto.tfvars` → `-var` / `-var-file`**

The source with the highest precedence supplies the final value for a variable.
