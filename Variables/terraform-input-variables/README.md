# Terraform Input Variables: All Ways to Assign Values (Demo in Order)

## 1. Learning objectives

By the end of this lab you will be able to:

- Declare an input variable in `variables.tf` and use it in `main.tf`.
- Assign a value through the **prompt, environment variable (export), `terraform.tfvars`, `*.auto.tfvars`, `-var` and `-var-file`**.
- Tell which files Terraform loads **automatically** and which you must **pick**.
- Prove the **order of precedence** with a real file whose name shows the winner.

## 2. Folder

```text
terraform-input-variables/
├── main.tf                    ← resource uses var.filename
├── variables.tf               ← declares filename (NO default)
├── custom.tfvars              ← NOT auto-loaded → needs -var-file
├── step-files/                ← NOT loaded (Terraform ignores subfolders)
│   ├── terraform.tfvars       ← copied in at Step 3
│   └── variable.auto.tfvars   ← copied in at Step 4
├── .gitignore
└── README.md
```

`terraform.tfvars` and `variable.auto.tfvars` start in `step-files/`. If
they were in the main folder from the start, Terraform would load them
automatically, and you could never see the prompt or the environment variable win.

## 3. Theory

### Declare → use → assign

`variables.tf` **declares** the variable:

```hcl
variable "filename" {
  description = "Path of the file Terraform should create"
  type        = string
}
```

`main.tf` **uses** it:

```hcl
resource "local_file" "precedence_demo" {
  filename = var.filename
  content  = "Terraform selected this path: ${var.filename}"
}
```

`var.filename` means "use the value assigned to the input variable `filename`".
The value is **assigned** from outside the code, in one of the ways below.

### Ways to assign a value

| # | Method | Example | Loaded automatically? |
|---|---|---|---|
| 1 | Interactive prompt | `terraform apply` → `Enter a value:` | Only when nothing else gives a value and there is no `default` |
| 2 | Environment variable (export) | `export TF_VAR_filename=...` / `$env:TF_VAR_filename=...` | Yes, in the same terminal |
| 3 | `terraform.tfvars` / `terraform.tfvars.json` | `filename = "..."` | **Yes** |
| 4 | `*.auto.tfvars` / `*.auto.tfvars.json` | `variable.auto.tfvars` | **Yes** |
| 5 | CLI `-var` | `-var="filename=..."` | No, you type it |
| 6 | CLI `-var-file` | `-var-file="custom.tfvars"` | No, you pick the file |

(`default = "..."` inside the `variable` block is the fallback used when no
source above sets a value. This lab leaves it out so the prompt appears.)

### Order of precedence (lowest → highest)

```text
Lowest
  │  default (in variables.tf)                    — not used in this lab
  │  1. Prompt                                    — only if NOTHING else is set
  │  2. Environment variable  TF_VAR_filename
  │  3. terraform.tfvars / terraform.tfvars.json
  │  4. *.auto.tfvars  (alphabetical: z beats a)
  ▼  5/6. -var and -var-file  (equal level: the LAST one typed wins)
Highest
```

Terraform reads the sources top to bottom. **A later source overwrites an earlier one.**

### File names: auto-loaded or not?

| File name | Auto-loaded? | How to use |
|---|:---:|---|
| `terraform.tfvars` | Yes | `terraform apply` |
| `terraform.tfvars.json` | Yes | `terraform apply` |
| `variable.auto.tfvars`, `dev.auto.tfvars` | Yes | `terraform apply` |
| `custom.tfvars`, `dev.tfvars`, `qa.tfvars.json` | **No** | `terraform apply -var-file="custom.tfvars"` |

A `.tfvars` file contains **only assignments** (`filename = "..."`), never `variable` blocks.

---

## 4. Demo: build up the precedence, one source at a time

Each step adds **one** new source on top of the previous ones, then applies.
The old file disappears and the new one appears, so `ls *.txt` /
`Get-ChildItem *.txt` always shows **just the current winner**.

`-auto-approve` skips the `yes` prompt to keep the demo quick. Leave it off
if you want to review each plan first.

### Step 0: Initialize

```bash
terraform init
```

### Step 1: Interactive input (prompt)

Nothing sets `filename` yet, and there is no default, so Terraform asks.

```bash
terraform apply -auto-approve
```

```text
var.filename
  Path of the file Terraform should create

  Enter a value: ./00-from-prompt.txt
```

✅ Winner: **`00-from-prompt.txt`**

```bash
ls *.txt                          # PowerShell: Get-ChildItem *.txt
```

### Step 2: Environment variable (export) beats the prompt

| bash / Git Bash | PowerShell |
|---|---|
| `export TF_VAR_filename="./01-from-environment.txt"` | `$env:TF_VAR_filename = "./01-from-environment.txt"` |

```bash
terraform apply -auto-approve
ls *.txt
```

✅ Winner: **`01-from-environment.txt`**. **No prompt this time**, because a value now exists.

### Step 3: `terraform.tfvars` beats the environment variable

| bash / Git Bash | PowerShell |
|---|---|
| `cp step-files/terraform.tfvars .` | `Copy-Item step-files\terraform.tfvars .` |

```bash
terraform apply -auto-approve
ls *.txt
```

✅ Winner: **`02-from-terraform-tfvars.txt`**. The environment variable is still set, but it **loses**.

### Step 4: `variable.auto.tfvars` beats `terraform.tfvars`

| bash / Git Bash | PowerShell |
|---|---|
| `cp step-files/variable.auto.tfvars .` | `Copy-Item step-files\variable.auto.tfvars .` |

```bash
terraform apply -auto-approve
ls *.txt
```

✅ Winner: **`03-from-auto-tfvars.txt`**

### Step 5: CLI `-var` beats everything automatic

```bash
terraform apply -auto-approve -var="filename=./04-from-command-line.txt"
ls *.txt
```

✅ Winner: **`04-from-command-line.txt`**

### Step 6: CLI `-var-file` (pick a specific file)

```bash
terraform apply -auto-approve -var-file="custom.tfvars"
ls *.txt
```

✅ Winner: **`05-from-var-file.txt`**

### Step 7: `-var` vs `-var-file`: the last one typed wins

```bash
terraform plan -var-file="custom.tfvars" -var="filename=./04-from-command-line.txt"
# → 04-from-command-line.txt  (-var is last)

terraform plan -var="filename=./04-from-command-line.txt" -var-file="custom.tfvars"
# → 05-from-var-file.txt      (-var-file is last)
```

### Step 8: Verify the content

```bash
cat 05-from-var-file.txt          # PowerShell: Get-Content .\05-from-var-file.txt
```

```text
Terraform selected this path: ./05-from-var-file.txt
```

### Step 9: Clean up

```bash
terraform destroy -auto-approve -var-file="custom.tfvars"
```

| bash / Git Bash | PowerShell |
|---|---|
| `unset TF_VAR_filename` | `Remove-Item Env:TF_VAR_filename` |
| `rm terraform.tfvars variable.auto.tfvars` | `Remove-Item terraform.tfvars, variable.auto.tfvars` |

### Results summary

| Step | Sources present | Winner |
|---|---|---|
| 1 | nothing → prompt | `00-from-prompt.txt` |
| 2 | + `TF_VAR_filename` | `01-from-environment.txt` |
| 3 | + `terraform.tfvars` | `02-from-terraform-tfvars.txt` |
| 4 | + `variable.auto.tfvars` | `03-from-auto-tfvars.txt` |
| 5 | + `-var` | `04-from-command-line.txt` |
| 6 | + `-var-file` | `05-from-var-file.txt` |
| 7 | both flags | whichever is typed **last** |

---

## 5. Common mistakes

| Mistake | Wrong | Right |
|---|---|---|
| Name mismatch in `-var` | `-var="file_name=./a.txt"` | `-var="filename=./a.txt"` |
| Name mismatch in env var | `TF_VAR_file_name` | `TF_VAR_filename` (must match exactly, case too) |
| Custom file not loaded | `terraform apply` with `custom.tfvars` | `terraform apply -var-file="custom.tfvars"` |
| `variable` block inside a `.tfvars` file | `variable "filename" { ... }` | `filename = "./a.txt"` |
| Env var "ignored" | set `TF_VAR_` but `terraform.tfvars` exists | tfvars files beat env vars, so check them |
| Env var set in another terminal | export in terminal A, run in terminal B | set and run in the **same** terminal |

**Secrets:** don't put passwords or tokens in committed `.tfvars` files or on
the command line (shell history). Use `TF_VAR_` from a secret store in CI, and
protect the state file, which can contain those values too.

## 6. Quick revision

```text
Prompt (only if nothing set) → TF_VAR_ → terraform.tfvars → *.auto.tfvars → -var / -var-file (last wins)
Lowest ─────────────────────────────────────────────────────────────────────────────────────► Highest
```

## 7. Practice questions

1. What happens when a variable has no default and no value is supplied?
2. What is the environment variable name for a Terraform variable named `location`?
3. Why does Terraform stop prompting after Step 2?
4. `TF_VAR_filename` and `terraform.tfvars` both set a value. Which wins?
5. Why is `custom.tfvars` ignored by a plain `terraform apply`?
6. `-var` and `-var-file` both set `filename`. How does Terraform decide?
7. Why are `terraform.tfvars` and `variable.auto.tfvars` kept in `step-files/` at the start?
8. Why should secrets not be stored in a committed `.tfvars` file?
