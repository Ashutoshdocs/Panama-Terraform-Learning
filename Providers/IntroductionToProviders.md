# Terraform Provider Versioning: Beginner to Advanced

A step-by-step guide to choosing, locking, upgrading and automating Terraform provider versions. Examples use the Azure provider (`azurerm`), but the same ideas apply to AWS, Google Cloud, Kubernetes and every other provider.

**How to use this guide:** work through it in order. Each level builds on the previous one and ends with a short checkpoint.

## Contents

| Level | Step | Topic |
|---|---|---|
| **Beginner** | [1](#step-1-understand-what-a-provider-is) | What a provider is |
| | [2](#step-2-install-and-check-terraform) | Install and check Terraform |
| | [3](#step-3-declare-a-provider) | Declare a provider |
| | [4](#step-4-initialize-the-project) | Initialize the project |
| **Intermediate** | [5](#step-5-read-version-numbers) | Read version numbers |
| | [6](#step-6-write-version-constraints) | Write version constraints |
| | [7](#step-7-understand-the-lock-file) | Understand the lock file |
| | [8](#step-8-upgrade-a-provider) | Upgrade a provider |
| | [9](#step-9-hands-on-lab) | Hands-on lab |
| **Advanced** | [10](#step-10-control-the-terraform-cli-version) | Control the Terraform CLI version |
| | [11](#step-11-version-providers-in-modules) | Version providers in modules |
| | [12](#step-12-lock-for-several-platforms) | Lock for several platforms |
| | [13](#step-13-enforce-versions-in-cicd) | Enforce versions in CI/CD |
| | [14](#step-14-perform-a-major-upgrade-safely) | Perform a major upgrade safely |
| | [15](#step-15-roll-back) | Roll back |
| **Reference** | | [Troubleshooting](#troubleshooting) · [Best practices](#best-practices) · [Cheat sheet](#command-cheat-sheet) · [Interview questions](#interview-questions) |

## Prerequisites

- Basic command-line knowledge
- A text editor
- Internet access, so Terraform can download providers
- Git (recommended)
- An Azure subscription **only** if you want to run `plan` or `apply`. Everything else works without one.

---

# Level 1: Beginner

## Step 1: Understand what a provider is

Terraform does not know how to talk to Azure, AWS or Google Cloud by itself. It uses **providers**: plugins that translate your configuration into API calls.

```text
main.tf                  you describe what you want
   |
Terraform CLI            works out what must change
   |
azurerm provider         translates changes into API calls
   |
Azure REST APIs
   |
Azure resources          VM, VNet, Storage Account...
```

Common providers:

| Provider | Platform |
|---|---|
| `hashicorp/azurerm` | Azure |
| `hashicorp/aws` | AWS |
| `hashicorp/google` | Google Cloud |
| `hashicorp/kubernetes` | Kubernetes |

**Why versions matter:** providers are released separately from Terraform, and often. A new version can add resources, fix bugs, or remove something you rely on. Provider versioning lets you decide *when* those changes reach your infrastructure.

## Step 2: Install and check Terraform

1. Install Terraform from the [official install page](https://developer.hashicorp.com/terraform/install).
2. Confirm that it works:

```bash
terraform version
```

You should see `Terraform v1.x.y`. No providers are listed yet because you have not initialized a project.

## Step 3: Declare a provider

1. Create an empty folder and move into it:

```bash
mkdir provider-demo
cd provider-demo
```

2. Create a file named `main.tf`:

```hcl
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
}
```

What each part means:

| Part | Meaning |
|---|---|
| `required_providers` | Which providers this project needs, and which versions are acceptable |
| `azurerm` | The local name used inside this project |
| `source` | The provider's registry address, as `namespace/type` |
| `version` | The version constraint: the range you allow |
| `provider "azurerm"` | Settings for the provider itself |
| `features {}` | A block that `azurerm` requires, even when empty |

> **Remember:** `required_providers` decides **which version** is used. The `provider` block decides **how it behaves**. Do not put `version` inside the `provider` block; that older style is deprecated.

`hashicorp/azurerm` is short for `registry.terraform.io/hashicorp/azurerm`. You will see the full form in the lock file.

## Step 4: Initialize the project

```bash
terraform init
```

Terraform then:

1. Reads `required_providers`.
2. Checks whether `.terraform.lock.hcl` already records a version.
3. Picks a version: the locked one if it exists, otherwise the newest one your constraint allows.
4. Downloads the provider into the `.terraform` directory.
5. Creates or updates `.terraform.lock.hcl` if needed.

Your folder now looks like this:

```text
provider-demo/
├── .terraform/            downloaded plugins: do NOT commit
├── .terraform.lock.hcl    selected versions: DO commit
└── main.tf
```

Check the result:

```bash
terraform version      # CLI version and selected provider versions
terraform providers    # which providers the configuration requires
terraform validate     # is the configuration valid?
```

### Beginner checkpoint

- [ ] I can explain what a provider does.
- [ ] I know the difference between `required_providers` and `provider`.
- [ ] I know what `terraform init` creates.

---

# Level 2: Intermediate

## Step 5: Read version numbers

Most providers follow semantic versioning:

```text
4 . 5 . 1
|   |   └── PATCH  bug fixes
|   └────── MINOR  new features, normally backward compatible
└────────── MAJOR  may contain breaking changes
```

| Change | Example | Risk |
|---|---|---|
| Patch | `4.5.0` → `4.5.1` | Low |
| Minor | `4.5.0` → `4.6.0` | Low to medium: still review the plan |
| Major | `4.x` → `5.0.0` | High: read the upgrade guide |

## Step 6: Write version constraints

| Constraint | Allows |
|---|---|
| `= 4.5.0` or `4.5.0` | Exactly 4.5.0 |
| `!= 4.5.0` | Any version except 4.5.0 |
| `> 4.0.0` | Newer than 4.0.0 |
| `>= 4.0.0` | 4.0.0 or newer, **including 5.x and later** |
| `< 5.0.0` | Older than 5.0.0 |
| `<= 4.5.0` | 4.5.0 or older |
| `~> 4.0` | `>= 4.0.0` and `< 5.0.0` |
| `~> 4.5.0` | `>= 4.5.0` and `< 4.6.0` |

### The `~>` operator

`~>` is called the **pessimistic constraint**. It lets only the **rightmost number you wrote** increase.

```text
~> 4.0      the 0 may grow        4.0, 4.5, 4.99   but not 5.0
~> 4.5.0    the last 0 may grow   4.5.0, 4.5.9     but not 4.6.0
```

| Version | `~> 4.0` | `~> 4.5` | `~> 4.5.0` |
|---|---|---|---|
| 4.0.0 | Yes | No | No |
| 4.5.0 | Yes | Yes | Yes |
| 4.5.9 | Yes | Yes | Yes |
| 4.6.0 | Yes | Yes | No |
| 5.0.0 | No | No | No |

### Combine constraints

A comma means **AND**. This allows 4.x from 4.10.0 onward, but skips one bad release:

```hcl
version = ">= 4.10.0, < 5.0.0, != 4.12.0"
```

### Which one should I use?

| Situation | Suggested constraint |
|---|---|
| Normal project | `~> 4.0` plus a committed lock file |
| You need a feature added in 4.20 | `~> 4.20` |
| Very cautious: patches only | `~> 4.20.0` |
| Reusable module | `>= 4.20.0`, or `>= 4.20.0, < 6.0.0` (see [Step 11](#step-11-version-providers-in-modules)) |

> **Pre-releases:** a version such as `5.0.0-beta1` is never chosen by a range. You must request it exactly.

## Step 7: Understand the lock file

A constraint is a **range**. The lock file records the **exact version** chosen from that range.

```text
main.tf                  "~> 4.0"     what is allowed
.terraform.lock.hcl      "4.80.0"     what is actually used
```

Example (the version and hashes are illustrative):

```hcl
provider "registry.terraform.io/hashicorp/azurerm" {
  version     = "4.80.0"
  constraints = "~> 4.0"
  hashes = [
    "h1:examplehash",
    "zh:examplehash",
  ]
}
```

| Field | Purpose |
|---|---|
| `version` | The exact version selected |
| `constraints` | The constraints in force when it was selected |
| `hashes` | Checksums proving the download is the expected one. `h1:` covers the package contents; `zh:` covers the release zip file. |

### Why teams need it

```text
Without a shared lock file          With a committed lock file
Engineer A  → 4.80.0                Engineer A  → 4.80.0
Engineer B  → 4.50.0                Engineer B  → 4.80.0
CI pipeline → 4.82.0                CI pipeline → 4.80.0
```

### Commit it to Git

1. Create a `.gitignore`:

```gitignore
.terraform/
*.tfstate
*.tfstate.*
*.tfplan
crash.log
```

2. Commit the lock file:

```bash
git add .gitignore main.tf .terraform.lock.hcl
git commit -m "Add Terraform config and provider lock file"
```

> Never edit the lock file by hand; let Terraform manage it. Also note that it tracks **providers only**. Remote module versions are not locked, so pin those with the module's own `version` argument.

## Step 8: Upgrade a provider

| Command | What it does |
|---|---|
| `terraform init` | Keeps the locked version |
| `terraform init -upgrade` | Ignores the locked selection and picks the newest version your constraints allow |

Example: the lock file has `4.50.0`, the constraint is `~> 4.0`, and `4.80.0` is the newest 4.x release.

```text
terraform init            stays at 4.50.0
terraform init -upgrade   moves to 4.80.0 (never to 5.x)
```

What happens when you edit the constraint and then run plain `terraform init`:

| Does the locked version still match the new constraint? | Result |
|---|---|
| Yes | The locked version is kept. Nothing is upgraded. |
| No | `init` fails and tells you to use `terraform init -upgrade` |

> `-upgrade` applies to **all** providers, and modules too, not just the one you had in mind. Always review the lock file diff afterwards. Despite its name, it can also move you to an *older* version if you tighten the constraint.

## Step 9: Hands-on lab

This lab starts on an older version, upgrades within 4.x, then triggers a version conflict on purpose. It creates **no Azure resources** and needs no Azure login.

**1. Create a new folder containing this `main.tf`:**

```hcl
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.23.0"
    }
  }
}

provider "azurerm" {
  features {}
}

resource "azurerm_resource_group" "demo" {
  name     = "rg-provider-version-demo"
  location = "Central India"
}
```

**2. Initialize and check the version.**

```bash
terraform init
terraform version
```

Expected: an `azurerm` version in the 4.23.x range.

**3. Look at the lock file.**

```bash
cat .terraform.lock.hcl            # Linux, macOS, Git Bash
```

```powershell
Get-Content .terraform.lock.hcl    # PowerShell
```

**4. Widen the constraint** in `main.tf` from `"~> 4.23.0"` to `"~> 4.0"`, then run:

```bash
terraform init
terraform version
```

Expected: **still 4.23.x.** The locked version satisfies the new constraint, so Terraform keeps it.

**5. Upgrade on purpose.**

```bash
terraform init -upgrade
terraform version
```

Expected: the newest 4.x release, and not 5.x.

**6. Validate.**

```bash
terraform validate
```

Expected: `Success! The configuration is valid.`

**7. Cause a conflict.** Change the constraint back to `"~> 4.23.0"` and run:

```bash
terraform init
```

Expected: an error saying that the locked version does not match the configured constraint.

**8. Resolve it.**

```bash
terraform init -upgrade
terraform version
```

Expected: 4.23.x again. You have just used `-upgrade` to downgrade.

**9. Clean up** by deleting the folder.

### Optional: create the resource group

This step creates a real resource in your subscription.

```bash
az login
export ARM_SUBSCRIPTION_ID="<your-subscription-id>"
# PowerShell: $env:ARM_SUBSCRIPTION_ID = "<your-subscription-id>"

terraform plan
terraform apply
terraform destroy    # remove it when finished
```

From `azurerm` 4.0 onward you must supply the subscription ID, through this variable or through `subscription_id` in the provider block.

### Intermediate checkpoint

- [ ] I can explain `~> 4.0` versus `~> 4.5.0`.
- [ ] I know why the lock file belongs in Git.
- [ ] I can predict when `init` keeps a version, changes it or fails.

---

# Level 3: Advanced

## Step 10: Control the Terraform CLI version

The CLI and the providers are versioned independently. Upgrading one does not upgrade the other.

| | Terraform CLI | Provider |
|---|---|---|
| What it is | The `terraform` executable | A plugin |
| Installed by | You, or a version manager | `terraform init` |
| Constrained with | `required_version` | `required_providers` |
| Recorded in the lock file | No | Yes |

```hcl
terraform {
  required_version = ">= 1.5.0, < 2.0.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}
```

`required_version` does not install anything. It stops Terraform with an error if the CLI is outside the range. To switch between CLI versions, use a version manager such as `tfenv`.

## Step 11: Version providers in modules

The **root module** is the folder where you run Terraform. A **child module** is one that it calls.

Only **one version of each provider** is used per configuration, so Terraform must find a version that satisfies the root and every child module together.

```text
root module      ~> 4.0
network module   >= 4.10.0
storage module   >= 4.20.0
                 ───────────────────────
result           >= 4.20.0 and < 5.0.0
```

| Module type | Guidance | Example |
|---|---|---|
| Root module | Set an upper limit and commit the lock file | `~> 4.20` |
| Reusable module | Set the minimum you need and avoid tight pins | `>= 4.20.0` |

If a shared module pinned `= 4.20.0`, every project using it would be stuck on that version.

**In a reusable module** (`modules/network/versions.tf`):

```hcl
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.20.0"
    }
  }
}
```

Keep `provider` blocks in the root module and pass them down. The example below manages two subscriptions with the same provider version:

```hcl
provider "azurerm" {
  features {}
  subscription_id = var.dev_subscription_id
}

provider "azurerm" {
  alias = "prod"
  features {}
  subscription_id = var.prod_subscription_id
}

module "network_prod" {
  source = "./modules/network"

  providers = {
    azurerm = azurerm.prod
  }
}
```

To see which module requires what:

```bash
terraform providers
```

## Step 12: Lock for several platforms

**The problem:** a developer runs `init` on Windows or macOS, but CI runs on Linux. The lock file may lack the checksums that CI needs, so `init` fails there. This is most common when providers come from a mirror or a shared plugin cache.

**The fix:** record checksums for every platform your team uses.

```bash
terraform providers lock \
  -platform=windows_amd64 \
  -platform=darwin_arm64 \
  -platform=linux_amd64
```

In PowerShell, put the command on one line or replace `\` with a backtick.

| Platform | Typical use |
|---|---|
| `linux_amd64` | CI runners, WSL |
| `windows_amd64` | Windows laptops |
| `darwin_arm64` | Apple Silicon Macs |
| `darwin_amd64` | Intel Macs |

Commit the updated lock file.

## Step 13: Enforce versions in CI/CD

A pipeline should **use** the lock file, never change it:

```bash
terraform init -input=false -lockfile=readonly
```

With `-lockfile=readonly`, `init` fails if the lock file would need changes. That catches anyone who edits a constraint and forgets to commit the new lock file. It cannot be combined with `-upgrade`.

Example GitHub Actions workflow (`.github/workflows/terraform.yml`). Check for the current major version of each action before using it:

```yaml
name: terraform-check

on:
  pull_request:

permissions:
  contents: read

jobs:
  validate:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - uses: hashicorp/setup-terraform@v3
        with:
          terraform_version: "1.15.8"   # pin the version your team uses

      - name: Check formatting
        run: terraform fmt -check -recursive

      - name: Init with locked providers
        run: terraform init -backend=false -input=false -lockfile=readonly

      - name: Validate
        run: terraform validate
```

Add a `terraform plan` job once Azure authentication and your remote backend are configured. That job must run `init` **without** `-backend=false`.

**Automating upgrades:** Dependabot and Renovate can both open pull requests for new provider versions. Treat those like any other change: review the plan before merging.

## Step 14: Perform a major upgrade safely

`azurerm` 5.0 was released in July 2026, so moving from 4.x to 5.x is a realistic example. Changes to know about include:

- **Resource Provider registration:** none are registered automatically by default. Earlier versions tried to register a long list.
- **Validation:** checks on Azure locations and Resource Provider names are off by default.
- **Removals:** resources, data sources and properties that were already deprecated are gone, including the older App Service and Function App resources.

This is not the full list. Read the [official 5.0 upgrade guide](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/guides/5.0-upgrade-guide) first.

**1. Create a branch.**

```bash
git switch -c upgrade-azurerm-5
```

**2. Move to the newest 4.x release first.** With the constraint still at `~> 4.0`:

```bash
terraform init -upgrade
terraform plan
```

Fix every deprecation warning now, while the old syntax still works. Continue only when the plan shows no unexpected changes.

**3. Back up the state.**

```bash
terraform state pull > backup-before-v5.tfstate
```

State can contain secrets. Store this file securely and never commit it.

**4. Change the constraint.**

```hcl
version = "~> 5.0"
```

If `init` then reports conflicting constraints, a child module still limits you to 4.x. Upgrade that module first.

**5. Upgrade and validate.**

```bash
terraform init -upgrade
terraform validate
```

Fix any removed or renamed arguments that it reports.

**6. Review the plan in a lower environment.**

```bash
terraform plan -out=upgrade.tfplan
```

| Plan shows | Action |
|---|---|
| No changes | Good. Continue. |
| `~` update in place | Find out why before applying |
| `-/+` replace, or `-` destroy | **Stop.** This may delete a live resource and its data. |

**7. Apply, test, then promote** one environment at a time:

```bash
terraform apply upgrade.tfplan
```

```text
dev → test → staging → production
```

**8. Commit the configuration and lock file together.**

```bash
terraform providers lock -platform=linux_amd64 -platform=windows_amd64 -platform=darwin_arm64
git add -u
git commit -m "Upgrade azurerm provider to 5.x"
```

## Step 15: Roll back

**If you have not applied with the new version:** restore the old files and re-initialize.

```bash
git restore --source=main -- '*.tf' .terraform.lock.hcl
terraform init
```

**If you have already applied:** be careful. The new provider may have rewritten the state in a newer format, and the older provider may be unable to read it. Your options are:

1. **Fix forward** on the new version. This is usually safest.
2. **Restore the state backup** along with the old configuration and lock file. Any infrastructure changes made since the backup will be missing from that state, so do this only with your team's agreement and review a plan before applying anything.

This is why Step 14 tests in lower environments and takes a backup.

### Advanced checkpoint

- [ ] I can choose constraints for root and reusable modules.
- [ ] I can make one lock file work on several operating systems.
- [ ] I can stop CI from changing provider versions.
- [ ] I can plan a major upgrade and explain the rollback risk.

---

# Reference

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Locked provider does not match the configured version constraint | The constraint changed but the lock file did not | `terraform init -upgrade`, then commit the lock file |
| No available releases match the given constraints | A typo, or modules with conflicting constraints | Run `terraform providers` and compare the constraints |
| Checksums do not match, or a package has no recorded checksum | Platform missing from the lock file | `terraform providers lock -platform=...` |
| `init` fails in CI with `-lockfile=readonly` | The updated lock file was not committed | Run `init` locally and commit the result |
| Constraint changed but the version did not | The locked version still satisfies it | `terraform init -upgrade` |
| Unsupported Terraform Core version | The CLI is outside `required_version` | Install a matching CLI version |
| `subscription_id` is a required provider property | `azurerm` 4.0+ needs it for `plan` and `apply` | Set `ARM_SUBSCRIPTION_ID` |

> If a checksum mismatch appears for a platform that **is** already locked, do not simply delete the lock file. Find out why the package changed first.

## Best practices

1. Always declare `source` and `version` for every provider.
2. Set an upper limit in root modules; a bare `>=` allows breaking major versions.
3. Commit `.terraform.lock.hcl`; ignore `.terraform/`.
4. Run `init -upgrade` deliberately, in its own pull request.
5. Use `-lockfile=readonly` in CI.
6. Read the changelog and review the plan for every upgrade.
7. Promote upgrades through lower environments before production.
8. Use minimum versions in reusable modules.
9. Upgrade small and often; large jumps are harder to debug.

## Command cheat sheet

| Command | Purpose |
|---|---|
| `terraform version` | Show the CLI and selected provider versions |
| `terraform init` | Initialize using the locked versions |
| `terraform init -upgrade` | Select the newest allowed versions |
| `terraform init -lockfile=readonly` | Initialize without changing the lock file |
| `terraform providers` | Show provider requirements by module |
| `terraform providers lock -platform=...` | Add checksums for a platform |
| `terraform fmt` | Format configuration files |
| `terraform validate` | Check syntax and internal consistency |
| `terraform plan` | Preview infrastructure changes |
| `terraform state pull` | Print the current state, for example for a backup |

## Interview questions

Try to answer each one before opening it.

<details>
<summary><b>1. What is provider versioning in Terraform?</b></summary>

Controlling which provider versions Terraform may install and use, through constraints in `required_providers` and exact selections in the lock file.
</details>

<details>
<summary><b>2. What is the difference between <code>~> 4.0</code> and <code>~> 4.5.0</code>?</b></summary>

`~> 4.0` allows any 4.x version. `~> 4.5.0` allows only 4.5.x patch releases.
</details>

<details>
<summary><b>3. Does <code>~> 4.0</code> allow 5.0.0?</b></summary>

No. It means at least 4.0.0 and less than 5.0.0.
</details>

<details>
<summary><b>4. What is the purpose of <code>.terraform.lock.hcl</code>?</b></summary>

It records the exact provider versions and their checksums, so every machine uses the same verified packages.
</details>

<details>
<summary><b>5. Should the lock file be committed to Git?</b></summary>

Yes, for root modules. The `.terraform` directory should not be committed.
</details>

<details>
<summary><b>6. What is the difference between <code>init</code> and <code>init -upgrade</code>?</b></summary>

`init` respects the locked versions. `init -upgrade` selects the newest versions that the constraints allow and updates the lock file.
</details>

<details>
<summary><b>7. You changed the constraint, but the version did not change. Why?</b></summary>

The locked version still satisfies the new constraint, so `init` kept it. Use `init -upgrade`.
</details>

<details>
<summary><b>8. Does upgrading a provider upgrade the Terraform CLI?</b></summary>

No. They are versioned and installed independently.
</details>

<details>
<summary><b>9. Can two modules use different versions of the same provider?</b></summary>

Not within one configuration. Terraform selects a single version that satisfies all the constraints, or fails if there is none.
</details>

<details>
<summary><b>10. Why might <code>init</code> work on a laptop but fail in CI?</b></summary>

The lock file may lack checksums for the CI platform, or CI may use `-lockfile=readonly` with an outdated lock file.
</details>

<details>
<summary><b>11. Is rolling back a provider always safe?</b></summary>

No. After an apply, the state may be in a newer format that the older provider cannot read.
</details>

<details>
<summary><b>12. Does the lock file pin module versions?</b></summary>

No, it covers providers only. Pin registry modules with their `version` argument, and Git modules with a `ref`.
</details>

## Further reading

- [Version constraints](https://developer.hashicorp.com/terraform/language/expressions/version-constraints)
- [Dependency lock file](https://developer.hashicorp.com/terraform/language/files/dependency-lock)
- [`terraform init`](https://developer.hashicorp.com/terraform/cli/commands/init)
- [`azurerm` provider documentation](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [`azurerm` 5.0 announcement](https://www.hashicorp.com/blog/terraform-azurerm-provider-50-now-generally-available)
