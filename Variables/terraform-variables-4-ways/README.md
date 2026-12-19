# Terraform Variables: 4 Small Folders

Each folder is a separate Terraform project that creates **one local text
file**. You need no cloud account. Run each folder on its own; the file name
tells you where the value came from.

| Folder | Shows | Expected file |
|---|---|---|
| `01-variables-in-main-tf` | Variables + default values inside `main.tf` | `main-tf.txt` |
| `02-variables-in-variables-tf` | Variables moved to `variables.tf` | `variables-tf.txt` |
| `03-tfvars-with-variables-tf` | `terraform.tfvars` overrides the defaults in `variables.tf` | `tfvars.txt` |
| `04-two-auto-tfvars` | Two `*.auto.tfvars` files, alphabetical order | `terrax.txt` |

## Theory in 5 lines

1. **Declare** a variable: `variable "filename" { type = string }` (in any `.tf` file).
2. **Use** it: `filename = var.filename`.
3. **Assign** a value: `default`, `terraform.tfvars`, `*.auto.tfvars`, `-var-file`, `-var`, `TF_VAR_` env var, or the prompt.
4. **Auto-loaded:** `terraform.tfvars` and `*.auto.tfvars`. Any other `.tfvars` file needs `-var-file`.
5. **Who wins**, lowest → highest:

```
default → TF_VAR_ env → terraform.tfvars → *.auto.tfvars (A→Z) → -var-file / -var (last typed wins)
```

## Same commands in every folder

```powershell
cd 01-variables-in-main-tf
terraform init
terraform plan
terraform apply      # type yes
terraform output
terraform destroy    # type yes
cd ..
```

Each folder's `README.md` has the expected result and a short "Try it" exercise.
