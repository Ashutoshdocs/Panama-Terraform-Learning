# Terraform `lifecycle` Meta-Argument Demo (Azure)

This demo teaches how the `lifecycle` block changes the way Terraform **creates, replaces, destroys and detects changes** in a resource. It uses one Resource Group and one Storage Account.

| Demo | Setting | Question it answers |
|---|---|---|
| 0 | *(none)* | What does Terraform do by default when a resource must be replaced? |
| 1 | `create_before_destroy` | How do I avoid downtime during a replacement? |
| 2 | `prevent_destroy` | How do I stop a critical resource being deleted by accident? |
| 3 | `ignore_changes` | How do I stop Terraform undoing changes made outside Terraform? |

## Project structure

```
lifecycle-demo/
├── main.tf            # Resource group + storage account, with all demo blocks (commented)
├── providers.tf       # azurerm provider ~> 4.0
├── variables.tf       # Input variables with defaults
├── terraform.tfvars   # Values: the storage account name is what you change
├── outputs.tf         # Storage account name and blob endpoint
└── README.md
```

> **One rule to remember:** a resource can only have **one** `lifecycle` block. Uncomment **one demo at a time**, and comment it out again before the next demo. Two blocks at once gives a `Duplicate lifecycle block` error.

---

## Setup (do once)

### 1. Log in and set your subscription

```bash
az login
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
```

PowerShell:

```powershell
az login
$env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)
```

The azurerm provider v4.x won't run without a subscription ID. You can instead set `subscription_id` in `providers.tf`.

### 2. Pick unique storage account names

Storage account names are **globally unique** across Azure (3–24 lowercase letters and digits). If `lifecycledemo12345` or `lifecycledemo54321` is taken, add your initials, e.g. `lifecycledemoab12345`. You'll switch between **two** names during the demos.

### 3. Deploy the baseline

```bash
terraform init
terraform apply
```

Outputs:

```
storage_account_name  = "lifecycledemo12345"
primary_blob_endpoint = "https://lifecycledemo12345.blob.core.windows.net/"
```

---

## Demo 0: Default replacement (destroy, then create)

**Why it matters:** Some changes, like a storage account's `name`, can't be made in place. Terraform must **replace** the resource. By default it deletes the old one first.

1. Keep all `lifecycle` blocks commented out.
2. In `terraform.tfvars`, change `storage_account_name` to `lifecycledemo54321`.
3. Run `terraform plan`, then `terraform apply`.

**What to point out:**

```
  # azurerm_storage_account.demo must be replaced
-/+ resource "azurerm_storage_account" "demo" {
      ~ name = "lifecycledemo12345" -> "lifecycledemo54321" # forces replacement
```

The symbol `-/+` means **destroy, then create**. In the apply log the old account is `Destroying...` before the new one is `Creating...`. For a moment, **no storage account exists**: that's downtime.

---

## Demo 1: `create_before_destroy`

**Why it matters:** Reverses the order so the new resource is ready before the old one is removed. Used for zero-downtime replacements.

1. In `main.tf`, uncomment the Demo 1 block:
   ```hcl
   lifecycle {
     create_before_destroy = true
   }
   ```
2. In `terraform.tfvars`, change `storage_account_name` back to `lifecycledemo12345`.
3. Run `terraform plan`, then `terraform apply`.

**What to point out:**

```
+/- resource "azurerm_storage_account" "demo" {
```

The symbol is now `+/-`, meaning **create, then destroy**. The apply log shows `Creating...` for the new account first, then `Destroying...` for the old one.

**Teaching note:** This only works because the new resource has a **different name**. If the name had to stay the same, Azure would reject the second account because the name is already in use. That's why `create_before_destroy` is often paired with generated or prefixed names.

4. Comment the block out again.

---

## Demo 2: `prevent_destroy`

**Why it matters:** A safety lock for critical resources such as production databases, Key Vaults or storage holding important data.

1. In `main.tf`, uncomment the Demo 2 block:
   ```hcl
   lifecycle {
     prevent_destroy = true
   }
   ```
2. Run `terraform destroy`.

**What to point out:**

```
Error: Instance cannot be destroyed

  on main.tf line ..., in resource "azurerm_storage_account" "demo":

Resource azurerm_storage_account.demo has lifecycle.prevent_destroy set,
but the plan calls for this resource to be destroyed.
```

Nothing is deleted.

3. **Bonus:** change `storage_account_name` and run `terraform plan`. That's also refused, because a rename needs a destroy.

**Teaching notes:**
- `prevent_destroy` only protects against **Terraform**. Someone can still delete the resource in the Portal or CLI. For that, use an Azure **resource lock**.
- If you **delete the whole resource block** from the code, the protection goes with it and Terraform will destroy the resource.

4. Comment the block out again (and undo any name change).

---

## Demo 3: `ignore_changes`

**Why it matters:** Other tools, policies or people sometimes change a resource outside Terraform (for example Azure Policy adding tags). Without `ignore_changes`, Terraform keeps reverting those changes on every apply.

### Step A: See the drift (block still commented out)

1. In the **Azure Portal**, open the storage account, then **Tags**.
2. Add `CostCenter = IT` and click **Save**.
3. Run `terraform plan`.

**What to point out:**

```
  ~ resource "azurerm_storage_account" "demo" {
      ~ tags = {
          - "CostCenter"  = "IT" -> null
            "Environment" = "Dev"
            "Owner"       = "Terraform"
        }
```

Terraform wants to **remove** the tag, because it isn't in the code.

### Step B: Ignore it

1. In `main.tf`, uncomment the Demo 3 block:
   ```hcl
   lifecycle {
     ignore_changes = [
       tags
     ]
   }
   ```
2. Run `terraform plan`.

**What to point out:**

```
No changes. Your infrastructure matches the configuration.
```

**Teaching notes:**
- The ignore works **both ways**: if you now edit `tags` in `main.tf`, Terraform also ignores *your* change. Students often get caught by this.
- You can ignore a single key instead of all tags: `ignore_changes = [tags["CostCenter"]]`.
- `ignore_changes = all` ignores every attribute. Use with care.

---

## Clean up

Make sure the `prevent_destroy` block is commented out, then:

```bash
terraform destroy
```

---

## Quick reference

| Setting | Plan symbol / message | Use it for |
|---|---|---|
| *(default)* | `-/+` destroy then create | Normal behaviour |
| `create_before_destroy = true` | `+/-` create then destroy | Avoiding downtime |
| `prevent_destroy = true` | `Instance cannot be destroyed` | Protecting critical resources |
| `ignore_changes = [...]` | `No changes` despite drift | Changes made by Policy, Portal or other tools |

## Troubleshooting

| Error | Fix |
|---|---|
| `subscription ID could not be determined` | Set `ARM_SUBSCRIPTION_ID` (Setup step 1) |
| `Duplicate lifecycle block` | Only one demo block can be uncommented at a time |
| `StorageAccountAlreadyTaken` | Choose a different `storage_account_name` |
| `AccountNameInvalid` | Lowercase letters and digits only, 3–24 characters |
| `Instance cannot be destroyed` during clean up | Comment out the `prevent_destroy` block |
