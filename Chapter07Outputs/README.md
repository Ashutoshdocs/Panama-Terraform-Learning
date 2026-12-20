# Terraform Outputs: Theory and Practical

This lab creates a **Resource Group, a Storage Account and a Blob Container**
in Azure. It then uses **outputs** to show, read and reuse information about them.
It costs a few cents, as long as you run `terraform destroy` at the end.

## Folder

```text
terraform-outputs-demo/
├── versions.tf        ← Terraform + azurerm + random provider versions
├── providers.tf       ← azurerm (uses az login)
├── variables.tf       ← inputs
├── terraform.tfvars   ← input values
├── main.tf            ← RG, random suffix, storage account, container
├── outputs.tf         ← ★ 9 outputs, 5 kinds (the topic of this lab)
├── file.txt           ← file uploaded in Step 6
├── upload.ps1         ← PowerShell script that reads outputs and uploads file.txt
└── README.md
```

---

# Part 1: Theory

## 1. What is an output?

**Input variables** send values **into** Terraform. **Outputs** send values
**out of** Terraform.

```text
  variables (input)  ──►  Terraform config  ──►  outputs (return values)
   var.location            resources               storage_account_name
                                                   container_url
```

Think of a configuration as a function: variables are its **parameters** and
outputs are its **return values**.

## 2. Why use outputs?

| Use | Example |
|---|---|
| **Show** useful info after apply | Name, IP address, URL, resource ID |
| **Values you can't know in advance** | Random names, IDs, IPs assigned by Azure |
| **Feed scripts and CI/CD** | `terraform output -raw storage_account_name` in a PowerShell or bash script |
| **Pass data between modules** | A child module returns `vnet_id`; the root reads `module.network.vnet_id` |
| **Share with other projects** | Another configuration reads them with `terraform_remote_state` |

**Without outputs** you would have to search the portal, run `az` commands,
or dig through `terraform state show` output (Step 4 shows how painful that is).

## 3. Syntax

```hcl
output "storage_account_name" {           # output name (your choice)
  description = "Final storage account name"  # optional, documents it
  value       = azurerm_storage_account.storage.name   # required: any expression
  sensitive   = false                      # optional: hide on screen
}
```

| Argument | Required | Purpose |
|---|:---:|---|
| `value` | ✅ | What to return: an attribute, a variable, a string, a list or a map |
| `description` | | Explains the output to readers |
| `sensitive` | | `true` → shows `<sensitive>` in plan, apply and `terraform output` |
| `depends_on` | | Rarely needed: waits for extra resources before the output is ready |

Outputs usually live in **`outputs.tf`**. The name is a convention: Terraform
reads all `.tf` files, so they would work in any file.

## 4. The 5 kinds of output in this lab

| Kind | Example in `outputs.tf` | Plan shows |
|---|---|---|
| Simple attribute | `azurerm_resource_group.rg.name` | the value (you set it) |
| Known after apply | `azurerm_storage_account.storage.id` | `(known after apply)` |
| Built string | `"${...primary_blob_endpoint}${...container.name}"` | `(known after apply)` |
| Map / object | `{ name = ..., tier = ..., location = ... }` | partly known |
| Sensitive | `primary_access_key` with `sensitive = true` | `(sensitive value)` |

## 5. Where outputs are stored, and when they are available

- Terraform calculates outputs during **apply** and saves them in the **state file**.
- `terraform output` reads the **state**. Before the first apply it prints
  `Warning: No outputs found`.
- Adding or changing an output needs an `apply`, but **touches no resources**:
  the plan says "Changes to Outputs" only.

## 6. Sensitive outputs: the rules

1. If a value comes from something sensitive (a sensitive variable, or an
   attribute the provider marks sensitive, like `primary_access_key`), Terraform
   **refuses** to output it without `sensitive = true` (proved in Step 7).
2. `sensitive = true` only **hides it on screen**. It is still readable with
   `terraform output -raw NAME` or `terraform output -json`, and it is stored as
   **plain text in the state file**.
3. So protect the state: use a remote backend with access control, and never commit `*.tfstate`.

## 7. Commands

| Command | Shows |
|---|---|
| `terraform output` | All outputs. Sensitive ones show `<sensitive>` |
| `terraform output NAME` | One output, in HCL format (strings in quotes) |
| `terraform output -raw NAME` | One **string/number** with no quotes, best for scripts |
| `terraform output -json` | All outputs as JSON, **including sensitive values in plain text** |
| `terraform output -json NAME` | One output as JSON, good for maps and lists |

`-raw` works only for strings, numbers and booleans. For a map such as
`storage_summary`, use `-json`.

---

# Part 2: Practical

Commands are PowerShell. Bash differences are noted where needed.

### Step 0: Log in and initialize

```powershell
az login
$env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)
# bash: export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)

terraform init
```

azurerm 4.x needs a subscription ID. The environment variable provides it,
so no ID is written in the code.

### Step 1: Outputs before apply

```powershell
terraform output
```

✅ `Warning: No outputs found`. Outputs live in **state**, and nothing has been applied yet.

### Step 2: Outputs in the plan

```powershell
terraform plan
```

At the bottom:

```text
Changes to Outputs:
  + container_name        = "outputdemocontainer"
  + container_url         = (known after apply)
  + location              = "centralindia"
  + primary_access_key    = (sensitive value)
  + primary_blob_endpoint = (known after apply)
  + resource_group_name   = "output-demo-rg"
  + storage_account_id    = (known after apply)
  + storage_account_name  = (known after apply)    ← random suffix: nobody knows yet
  + storage_summary       = {
      + location    = "centralindia"
      + name        = (known after apply)
      + replication = "LRS"
      + tier        = "Standard"
    }
```

✅ Values **you** set are known now (Azure writes `Central India` as `centralindia`). Values Azure or Terraform decide appear as `(known after apply)`.

### Step 3: Apply. Outputs print at the end

```powershell
terraform apply        # type yes
```

```text
Apply complete! Resources: 4 added, 0 changed, 0 destroyed.

Outputs:

container_name = "outputdemocontainer"
container_url = "https://outputdemoa1b2c3.blob.core.windows.net/outputdemocontainer"
location = "centralindia"
primary_access_key = <sensitive>
storage_account_name = "outputdemoa1b2c3"
...
```

Your random suffix will differ from `a1b2c3`.

### Step 4: Life WITHOUT outputs

How would you find the storage account name without an output?

```powershell
terraform state list
terraform state show azurerm_storage_account.storage
```

✅ Dozens of attributes to scroll through. Compare that with Step 5, which gives just the answer.

### Step 5: Read outputs

```powershell
terraform output                                # all of them
terraform output storage_account_name           # "outputdemoa1b2c3"   (with quotes)
terraform output -raw storage_account_name      # outputdemoa1b2c3     (no quotes → for scripts)
terraform output storage_summary                # the map
terraform output -json storage_summary          # the map as JSON
terraform output primary_access_key             # <sensitive>
terraform output -raw primary_access_key        # the real key: hidden ≠ secret!
terraform output -json                          # everything, INCLUDING the key in plain text
```

### Step 6: Use outputs in a script

Store an output in a variable:

```powershell
$name = terraform output -raw storage_account_name
Write-Host "My storage account is $name"
# bash: name=$(terraform output -raw storage_account_name); echo "My storage account is $name"
```

Run the upload script. It reads 4 outputs and types no names or keys by hand:

```powershell
.\upload.ps1
```

If PowerShell blocks the script, run it once with
`powershell -ExecutionPolicy Bypass -File .\upload.ps1`.

Bash equivalent:

```bash
az storage blob upload \
  --account-name   "$(terraform output -raw storage_account_name)" \
  --account-key    "$(terraform output -raw primary_access_key)" \
  --container-name "$(terraform output -raw container_name)" \
  --name file.txt --file ./file.txt --overwrite true
```

✅ `Upload completed`. Check it in the Portal under Storage account → Containers → `outputdemocontainer`.

### Step 7: Sensitive rule: Terraform protects you

In `outputs.tf`, delete the line `sensitive = true` from `primary_access_key`, then:

```powershell
terraform plan
```

✅ Error: **Output refers to sensitive values**. Terraform won't expose a secret
unless you say so on purpose. **Put the line back.**

### Step 8: Add an output without touching resources

Add to the end of `outputs.tf`:

```hcl
output "resource_group_id" {
  description = "Resource group ID"
  value       = azurerm_resource_group.rg.id
}
```

```powershell
terraform plan
```

✅ `Changes to Outputs: + resource_group_id = "/subscriptions/.../resourceGroups/output-demo-rg"`.
No resources will be added, changed or destroyed.

```powershell
terraform apply        # type yes → saves the new output in state
terraform output resource_group_id
```

### Step 9: Destroy

```powershell
terraform destroy      # type yes
terraform output       # → Warning: No outputs found  (state is empty again)
```

---

# Part 3: Cheat sheet

## Best practices

- Give every output a **`description`**.
- Output **what people or scripts need**: names, IDs, URLs and IPs, not everything.
- Use **`-raw`** in scripts, and **`-json`** for maps, lists and CI tools.
- Mark secrets **`sensitive = true`**, and remember the state still holds them.
- Prefer **`az login` or managed identity** over printing keys, in real projects.

## Common errors

| Error | Cause / fix |
|---|---|
| `Warning: No outputs found` | Nothing applied yet, or the wrong folder |
| `Output refers to sensitive values` | Add `sensitive = true` |
| `Unsupported value for raw output` | `-raw` used on a map or list. Use `-json` |
| `subscription ID could not be determined` | Set `ARM_SUBSCRIPTION_ID` (Step 0) |
| Storage account name already taken | Change `storage_account_prefix` in `terraform.tfvars` |
| New output not shown by `terraform output` | Run `terraform apply` after adding it |

## Practice questions

1. What is the difference between an input variable and an output?
2. Why does `storage_account_name` show `(known after apply)` in the plan?
3. Where does `terraform output` read its values from?
4. When would you use `-raw` instead of the default format?
5. Does `sensitive = true` encrypt the value? Where can you still see it?
6. Adding a new output: does it change any Azure resource?
7. How would a root module read an output named `vnet_id` from a module called `network`?
