# Terraform on Azure: How to Pass Values to Variables

This lab creates one **Azure Resource Group**. Its **name tells you which
source Terraform used**: `rg-from-env`, `rg-from-tfvars`, `rg-dev` and so on.
Resource groups are free, and most steps use only `terraform plan`, so
nothing is created until Step 8.

## Folder

```text
terraform-azure-pass-values/
├── providers.tf          ← azurerm provider, login values come from variables
├── variables.tf          ← resource_group_name (no default), location (default), 4 credentials
├── main.tf               ← azurerm_resource_group uses var.resource_group_name + var.location
├── outputs.tf
├── dev.tfvars            ← NOT auto-loaded → -var-file="dev.tfvars"
├── prod.tfvars           ← NOT auto-loaded → -var-file="prod.tfvars"
├── step-files/           ← NOT loaded (Terraform ignores subfolders)
│   ├── terraform.tfvars  ← copy in at Step 4
│   └── rg.auto.tfvars    ← copy in at Step 5
├── .gitignore
└── README.md
```

---

# Part 1: Theory

## 1. Declare → use → assign

`variables.tf` **declares** the variable:

```hcl
variable "resource_group_name" {
  description = "Enter Azure Resource Group Name"
  type        = string
}
```

`main.tf` **uses** it:

```hcl
resource "azurerm_resource_group" "rg" {
  name     = var.resource_group_name
  location = var.location
}
```

The value is **assigned** from outside the code, in one of the ways below.

## 2. Ways to pass a value

| # | Method | Example | Loaded automatically? |
|---|---|---|---|
| 1 | `default` | `default = "Central India"` | Yes (fallback if nothing else sets it) |
| 2 | Prompt | `terraform plan` → `Enter a value:` | Only if no value and no default |
| 3 | Environment variable | `$env:TF_VAR_resource_group_name = "rg-from-env"` | Yes, in the same terminal |
| 4 | `terraform.tfvars` | `resource_group_name = "rg-from-tfvars"` | **Yes** |
| 5 | `*.auto.tfvars` | `rg.auto.tfvars` | **Yes** (alphabetical order) |
| 6 | `-var-file` | `-var-file="dev.tfvars"` | **No**, you pick it |
| 7 | `-var` | `-var="resource_group_name=rg-from-cli"` | **No**, you type it |

## 3. Order of precedence (who wins?)

```text
LOWEST   default (variables.tf)
   │     prompt                   ← only appears if NOTHING else sets the value
   │     TF_VAR_ environment variable
   │     terraform.tfvars / terraform.tfvars.json
   │     *.auto.tfvars            (A → Z, later file wins)
   ▼     -var-file / -var         (same level: LAST one typed wins)
HIGHEST
```

A later source **overwrites** an earlier one, **per variable**. For example,
`rg.auto.tfvars` sets only the name, so `location` still comes from `terraform.tfvars`.

## 4. Credentials: where should secrets go?

`client_secret` is a password. **Never** put it in `.tf` or committed `.tfvars`
files. Pass it as an environment variable:

| Option | How | When |
|---|---|---|
| **A. `TF_VAR_` variables** (this lab) | `$env:TF_VAR_client_secret = "..."` → `var.client_secret` → provider | Teaches variables; same pattern for any secret |
| B. `ARM_` variables | `$env:ARM_CLIENT_SECRET`, `ARM_CLIENT_ID`, `ARM_TENANT_ID`, `ARM_SUBSCRIPTION_ID`, read by the azurerm provider itself | Common in CI/CD. Remove those 4 lines and variables from the code |
| C. `az login` | Azure CLI login, no secret at all | Easiest on a laptop. Keep only `subscription_id` in the provider |

`sensitive = true` hides the value in the CLI output only. It is **not**
encryption, so protect the state file too.

---

# Part 2: Hands-on (in order)

Commands are **PowerShell** first, then **bash**. Run everything inside the folder.

In each plan, look for:

```text
  + resource "azurerm_resource_group" "rg" {
      + location = "centralindia"
      + name     = "rg-from-env"      ← the winner
```

(Azure writes regions in short form: `Central India` shows as `centralindia`.)

### Step 0: Credentials (once per terminal)

Need a service principal? Create one (this prints `appId`, `password` and `tenant`):

```powershell
az login
az ad sp create-for-rbac --name "tf-demo-sp" --role Contributor --scopes "/subscriptions/<SUBSCRIPTION_ID>"
```

Set the 4 credential variables. `appId` → client_id, `password` → client_secret, `tenant` → tenant_id.

```powershell
$env:TF_VAR_subscription_id = "<SUBSCRIPTION_ID>"
$env:TF_VAR_tenant_id       = "<TENANT_ID>"
$env:TF_VAR_client_id       = "<APP_ID>"
$env:TF_VAR_client_secret   = "<PASSWORD>"
```

```bash
export TF_VAR_subscription_id="<SUBSCRIPTION_ID>"
export TF_VAR_tenant_id="<TENANT_ID>"
export TF_VAR_client_id="<APP_ID>"
export TF_VAR_client_secret="<PASSWORD>"
```

```powershell
terraform init
```

### Step 1: Prompt + default

`resource_group_name` has no value and no default, so Terraform asks.
`location` uses its default.

```powershell
terraform plan
```

```text
var.resource_group_name
  Enter Azure Resource Group Name

  Enter a value: rg-from-prompt
```

✅ name = `rg-from-prompt`, location = `centralindia` (default)

### Step 2: `-var` on the command line

```powershell
terraform plan -var="resource_group_name=rg-from-cli"
```

✅ `rg-from-cli`, with no prompt. This value applies to this one command only.

### Step 3: Environment variable

```powershell
$env:TF_VAR_resource_group_name = "rg-from-env"      # bash: export TF_VAR_resource_group_name="rg-from-env"
terraform plan
```

✅ `rg-from-env`, with no prompt. It stays set until you close the terminal or remove it.

### Step 4: `terraform.tfvars` beats the environment variable

```powershell
Copy-Item step-files\terraform.tfvars .              # bash: cp step-files/terraform.tfvars .
terraform plan
```

✅ `rg-from-tfvars`. The env variable is still set, but it **loses**.

### Step 5: `*.auto.tfvars` beats `terraform.tfvars`

```powershell
Copy-Item step-files\rg.auto.tfvars .                # bash: cp step-files/rg.auto.tfvars .
terraform plan
```

✅ `rg-from-auto-tfvars`. Location is still `centralindia` from `terraform.tfvars`, because the override happens per variable.

### Step 6: Pick a specific file with `-var-file`

```powershell
terraform plan -var-file="dev.tfvars"
terraform plan -var-file="prod.tfvars"
```

✅ `rg-dev` in `centralindia`, then `rg-prod` in `southindia`. A picked file beats all auto-loaded files.

### Step 7: `-var` vs `-var-file`: the last one typed wins

```powershell
terraform plan -var-file="dev.tfvars" -var="resource_group_name=rg-from-cli"   # → rg-from-cli
terraform plan -var="resource_group_name=rg-from-cli" -var-file="dev.tfvars"   # → rg-dev
```

### Step 8: Create it for real, check, destroy

```powershell
terraform apply -var-file="dev.tfvars"        # type yes
terraform output
az group show --name rg-dev --output table    # or check the Azure Portal
terraform destroy -var-file="dev.tfvars"      # type yes
```

Pass the same `-var-file` to `destroy` that you used for `apply`.

### Step 9: Clean up

```powershell
Remove-Item terraform.tfvars, rg.auto.tfvars
Remove-Item Env:TF_VAR_resource_group_name
Remove-Item Env:TF_VAR_client_secret, Env:TF_VAR_client_id, Env:TF_VAR_tenant_id, Env:TF_VAR_subscription_id
```

```bash
rm terraform.tfvars rg.auto.tfvars
unset TF_VAR_resource_group_name TF_VAR_client_secret TF_VAR_client_id TF_VAR_tenant_id TF_VAR_subscription_id
```

---

# Part 3: Cheat sheet

## Results

| Step | Source | Name | Location |
|---|---|---|---|
| 1 | prompt + default | `rg-from-prompt` | `centralindia` (default) |
| 2 | `-var` | `rg-from-cli` | default |
| 3 | `TF_VAR_` | `rg-from-env` | default |
| 4 | + `terraform.tfvars` | `rg-from-tfvars` | from tfvars |
| 5 | + `rg.auto.tfvars` | `rg-from-auto-tfvars` | from tfvars |
| 6 | `-var-file` dev / prod | `rg-dev` / `rg-prod` | `centralindia` / `southindia` |
| 7 | both flags | last one typed | |

## Commands

| Task | PowerShell | Bash |
|---|---|---|
| Set env var | `$env:TF_VAR_location = "South India"` | `export TF_VAR_location="South India"` |
| List env vars | `Get-ChildItem Env:TF_VAR*` | `env \| grep TF_VAR` |
| Remove env var | `Remove-Item Env:TF_VAR_location` | `unset TF_VAR_location` |
| Pick a file | `terraform plan -var-file="prod.tfvars"` | same |
| One value | `terraform plan -var="location=South India"` | `terraform plan -var='location=South India'` |
| No prompts (CI) | `terraform plan -input=false` | same |

## Common errors

| Error | Fix |
|---|---|
| Prompted for `subscription_id`, `client_secret` and others | Step 0 env vars not set **in this terminal** |
| `No value for required variable` | You used `-input=false` and a value is missing |
| `dev.tfvars` ignored | Custom names need `-var-file="dev.tfvars"` |
| `TF_VAR_` value ignored | `terraform.tfvars` or `*.auto.tfvars` beats env vars |
| Auth error (AADSTS…) | Wrong client_id, secret or tenant, or the secret has expired |

## Practice questions

1. Why does Terraform prompt for `resource_group_name` but not for `location` in Step 1?
2. Why does `rg-from-env` lose to `rg-from-tfvars` in Step 4?
3. In Step 5, where does `location` come from, and why?
4. Why is `dev.tfvars` not loaded by a plain `terraform plan`?
5. Where should `client_secret` come from, and why not `terraform.tfvars`?
6. Does `sensitive = true` encrypt the secret?
