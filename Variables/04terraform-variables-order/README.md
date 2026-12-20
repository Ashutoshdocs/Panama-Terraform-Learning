# Terraform Variables: Ways to Pass Values and the Order of Precedence

A simple hands-on lab. It creates **one local text file**, so you need no
cloud login. The **name of the file tells you which source won.**

## Folder

```
terraform-variables-order/
├── providers.tf        ← local provider
├── variables.tf        ← declares filename + content, each with a DEFAULT
├── main.tf             ← local_file uses var.filename and var.content
├── outputs.tf
├── dev.tfvars          ← NOT loaded unless you pick it with -var-file
├── qa.tfvars           ← NOT loaded unless you pick it with -var-file
├── prod.tfvars         ← NOT loaded unless you pick it with -var-file
└── extra-files/        ← copy these into the main folder during the lab
    ├── terraform.tfvars
    ├── common.auto.tfvars
    └── terrax.auto.tfvars
```

Files inside `extra-files/` are **not** loaded. Terraform only reads files in
the folder where you run the command, never in subfolders.

---

# Part 1: Theory

## 1. Declare vs assign

| | Where | Example |
|---|---|---|
| **Declare** a variable | `variables.tf` | `variable "filename" { type = string }` |
| **Use** it | `main.tf` | `filename = var.filename` |
| **Assign** a value | outside the code: tfvars files, env vars, command line | `filename = "dev.txt"` |

A `.tfvars` file contains **only assignments** (`name = value`). It never
contains `variable` or `resource` blocks.

## 2. Ways to pass a value

| # | Method | Example | Loaded automatically? |
|---|---|---|---|
| 1 | `default` in the variable block | `default = "default.txt"` | Yes (used only if nothing else sets it) |
| 2 | Environment variable `TF_VAR_<name>` | `$env:TF_VAR_filename = "env.txt"` | Yes, if set in the current terminal |
| 3 | `terraform.tfvars` | `filename = "tfvars.txt"` | **Yes**, the exact name matters |
| 4 | `terraform.tfvars.json` | `{"filename": "json.txt"}` | **Yes** |
| 5 | `*.auto.tfvars` | `common.auto.tfvars` | **Yes**, every file ending in `.auto.tfvars` |
| 6 | `-var-file="file"` | `terraform plan -var-file="dev.tfvars"` | **No**, you pick it |
| 7 | `-var="name=value"` | `terraform plan -var="filename=cli.txt"` | **No**, you type it |
| 8 | Interactive prompt | Terraform asks `var.filename  Enter a value:` | Only when **no** source gave a value and there is no default |

## 3. What is loaded by default?

When you run `terraform plan` or `terraform apply` with no flags, Terraform loads:

- all `.tf` files in the folder (their order doesn't matter, because Terraform reads them together)
- `terraform.tfvars` and `terraform.tfvars.json`, if present
- every `*.auto.tfvars` / `*.auto.tfvars.json`, if present
- any `TF_VAR_...` environment variables

It does **not** load `dev.tfvars`, `qa.tfvars`, `prod.tfvars` or any other
name. Those are loaded only when you **pick one** with `-var-file`.

## 4. Order of precedence: who wins?

Terraform loads the sources **from top to bottom**. If two sources set the same
variable, the **later one overwrites the earlier one**.

```
LOWEST  ┌─────────────────────────────────────────────┐  loaded first
        │ 1. default (variables.tf)                    │
        │ 2. TF_VAR_ environment variable              │
        │ 3. terraform.tfvars                          │
        │ 4. terraform.tfvars.json                     │
        │ 5. *.auto.tfvars   (A → Z by file name)      │
        │ 6. -var-file and -var  (left → right as typed)│
HIGHEST └─────────────────────────────────────────────┘  loaded last = WINS
```

Remember three things:

1. **Command line beats everything.** `-var-file` and `-var` are equal; the one typed **last** wins.
2. **Auto files are read alphabetically.** `terrax.auto.tfvars` beats `common.auto.tfvars` because `t` comes after `c`.
3. **Precedence works per variable.** If `-var` sets only `filename`, then
   `content` still comes from the next-highest source that sets it.

---

# Part 2: Hands-on

Commands are for **PowerShell**. Bash equivalents are at the end.
Run everything from inside the `terraform-variables-order` folder.

In each `plan`, look at **Changes to Outputs** at the bottom:

```
Changes to Outputs:
  + content_used  = "Value came from ..."
  + filename_used = "....txt"
```

### Step 1: Initialize

```powershell
terraform init
```

### Step 2: Default only

The folder has no `terraform.tfvars` and no auto files. `dev/qa/prod.tfvars`
are ignored because nobody picked them.

```powershell
terraform plan
```

✅ Result: `default.txt` / `Value came from DEFAULT (variables.tf)`

### Step 3: Environment variable beats the default

```powershell
$env:TF_VAR_filename = "env.txt"
$env:TF_VAR_content  = "Value came from TF_VAR environment variable"
terraform plan
```

✅ Result: `env.txt`

### Step 4: `terraform.tfvars` beats the environment variable

```powershell
Copy-Item extra-files\terraform.tfvars .
terraform plan
```

✅ Result: `tfvars.txt`. The environment variable is still set, but it **loses**.

### Step 5: `*.auto.tfvars` beats `terraform.tfvars`

```powershell
Copy-Item extra-files\common.auto.tfvars .
terraform plan
```

✅ Result: `common.txt`

### Step 6: Two auto files: alphabetical order

```powershell
Copy-Item extra-files\terrax.auto.tfvars .
terraform plan
```

✅ Result: `terrax.txt`, because `terrax` comes after `common` from A to Z.

### Step 7: Pick a specific file with `-var-file`

This beats everything loaded automatically.

```powershell
terraform plan -var-file="dev.tfvars"
terraform plan -var-file="qa.tfvars"
terraform plan -var-file="prod.tfvars"
```

✅ Results: `dev.txt`, `qa.txt`, `prod.txt`

### Step 8: `-var` overrides ONE variable

```powershell
terraform plan -var-file="dev.tfvars" -var="filename=cli.txt"
```

✅ Result: filename = `cli.txt`, but content = `Value came from dev.tfvars`.
Precedence works **per variable**.

### Step 9: On the command line, the last one wins

```powershell
terraform plan -var="filename=cli.txt" -var-file="dev.tfvars"
```

✅ Result: `dev.txt`. These are the same two flags as Step 8, in the opposite order.

```powershell
terraform plan -var-file="dev.tfvars" -var-file="prod.tfvars"
```

✅ Result: `prod.txt`. The last file wins.

### Step 10: Apply for real, then destroy

```powershell
terraform apply -var-file="prod.tfvars"        # type yes
Get-Content .\prod.txt
terraform destroy -var-file="prod.tfvars"      # good habit: same values as apply
```

### Step 11: Clean up

```powershell
Remove-Item Env:TF_VAR_filename
Remove-Item Env:TF_VAR_content
Remove-Item terraform.tfvars, common.auto.tfvars, terrax.auto.tfvars
```

### Optional: see the interactive prompt

In `variables.tf`, delete the line `default = "default.txt"`. After cleanup,
nothing else sets `filename`, so:

```powershell
terraform plan
```

Terraform asks: `var.filename  Enter a value:`. Put the default line back afterwards.

---

# Part 3: Cheat sheet

## Results summary

| Step | Sources in play | Winner |
|---|---|---|
| 2 | default | `default.txt` |
| 3 | + `TF_VAR_` | `env.txt` |
| 4 | + `terraform.tfvars` | `tfvars.txt` |
| 5 | + `common.auto.tfvars` | `common.txt` |
| 6 | + `terrax.auto.tfvars` | `terrax.txt` |
| 7 | + `-var-file="dev.tfvars"` | `dev.txt` |
| 8 | `-var-file=dev` then `-var` | `cli.txt` (content still from dev) |
| 9 | `-var` then `-var-file=dev` | `dev.txt` |

## Commands

| Task | PowerShell | Bash |
|---|---|---|
| Set env variable | `$env:TF_VAR_filename = "env.txt"` | `export TF_VAR_filename="env.txt"` |
| List env variables | `Get-ChildItem Env:TF_VAR*` | `env \| grep TF_VAR` |
| Remove env variable | `Remove-Item Env:TF_VAR_filename` | `unset TF_VAR_filename` |
| Copy a file | `Copy-Item extra-files\terraform.tfvars .` | `cp extra-files/terraform.tfvars .` |
| Pick a tfvars file | `terraform plan -var-file="dev.tfvars"` | same |
| One value | `terraform plan -var="filename=cli.txt"` | `terraform plan -var='filename=cli.txt'` |
| No prompts (CI) | `terraform plan -input=false` | same |

## Practice questions

1. Why is `dev.tfvars` ignored when you run plain `terraform plan`?
2. You set `$env:TF_VAR_filename`, but Terraform uses another value. Which file would you check first?
3. Two auto files set the same variable. Which one wins?
4. `-var` or `-var-file`: which wins?
5. In Step 8, why does `content` still come from `dev.tfvars`?
6. When does Terraform prompt you for a value?
7. Why is it good practice to pass the same `-var-file` to `terraform destroy`?
