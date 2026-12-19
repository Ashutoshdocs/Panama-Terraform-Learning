# Teaching Notes

## 1. What does `terraform init` actually do?

`init` prepares the working directory. It reads your `.tf` files, looking
**only** at the `terraform {}` block, the `required_providers`, any `module`
blocks and any `backend` block. Then it:

1. **Initializes the backend**, which decides where state will be stored.
   With no backend block, the default `local` backend is used (`./terraform.tfstate`).
2. **Installs modules.** It copies or downloads every `module` source into
   `.terraform/modules/` and records them in `modules.json`. Local modules
   (`./modules/...`) are referenced, not copied.
3. **Installs providers.** It resolves version constraints against the
   registry, downloads the plugin binaries for your OS/CPU, and verifies
   their checksums.
4. **Writes the dependency lock file** `.terraform.lock.hcl` (or checks it
   if it already exists).

It does **not**:

- create any infrastructure
- call any cloud API for your resources
- create `terraform.tfstate`, which first appears on `apply`

It is **safe to re-run** at any time. Re-run it when you add or change a
provider, a module, or the backend.

---

## 2. Files and folders created by `init`

After `terraform init` in `02-workflow/` you will see something like this
(the version numbers and OS/arch folder depend on your machine and the date):

```
02-workflow/
├── .terraform.lock.hcl                                  ← NEW (commit it)
├── .terraform/                                          ← NEW (never commit)
│   ├── modules/
│   │   └── modules.json                                 ← module install record
│   └── providers/
│       └── registry.terraform.io/
│           └── hashicorp/
│               ├── local/
│               │   └── 2.5.x/
│               │       └── linux_amd64/                 (darwin_arm64 on Apple Silicon, windows_amd64 ...)
│               │           ├── LICENSE.txt
│               │           └── terraform-provider-local_v2.5.x_x5   ← plugin binary (~15–30 MB)
│               └── random/
│                   └── 3.x.y/
│                       └── linux_amd64/
│                           ├── LICENSE.txt
│                           └── terraform-provider-random_v3.x.y_x5
├── main.tf  outputs.tf  variables.tf  versions.tf  terraform.tfvars
└── modules/welcome/main.tf
```

### File-by-file

| File / folder | Created by | What it is | Commit to Git? |
|---|---|---|---|
| `.terraform/` | `init` | Local working cache: plugins and modules. Delete it any time; `init` rebuilds it. | **No** |
| `.terraform/providers/<host>/<ns>/<name>/<ver>/<os_arch>/terraform-provider-*` | `init` | The provider **plugin**: a separate executable Terraform runs over gRPC. It knows how to talk to one API (here: the local disk, or a random number generator). | No |
| `.terraform/modules/modules.json` | `init` (only if you use modules) | Maps each module key to its source and local directory. | No |
| `.terraform/terraform.tfstate` | `init` (only with an explicit `backend` block, see Part 3) | **Backend config cache**, not your infrastructure state. Records which backend type and settings this folder uses. | No |
| `.terraform.lock.hcl` | `init` | **Dependency lock file.** Pins the exact provider versions and their checksums so everyone on the team, and CI, uses identical plugins. | **Yes** |

### What `.terraform.lock.hcl` looks like

```hcl
# This file is maintained automatically by "terraform init".
# Manual edits may be lost in future updates.

provider "registry.terraform.io/hashicorp/local" {
  version     = "2.5.x"          # exact version chosen
  constraints = "~> 2.5"         # what versions.tf allowed
  hashes = [
    "h1:....",                   # checksums used to verify the download
    "zh:....",
  ]
}
```

To move to a newer provider version inside your constraint, run
`terraform init -upgrade`.

### What `modules.json` looks like

```json
{"Modules":[
  {"Key":"","Source":"","Dir":"."},
  {"Key":"welcome","Source":"./modules/welcome","Dir":"modules/welcome"}
]}
```

---

## 3. Files created by the later commands

| Command | Creates / changes | Notes |
|---|---|---|
| `terraform plan` | nothing | It only reads and compares. |
| `terraform plan -out=tfplan` | `tfplan` | A binary saved plan. `apply tfplan` runs exactly this plan with no prompt. |
| `terraform apply` (first time) | `terraform.tfstate` + your resources | State = JSON map of "resource address → real object ID + attributes". |
| `terraform apply` (later) | `terraform.tfstate.backup` | The previous state, kept as a safety copy. |
| `terraform destroy` | updates state (resources list becomes empty) | The state file remains. |

Optional: show students the state file with `terraform state list`,
`terraform state show 'local_file.server[0]'`, or `cat terraform.tfstate`.
Point out that state can hold secrets in plain text, which is why
real teams keep it in a remote, encrypted backend.

---

## 4. Expected plan summaries (to check the class is on track)

| Step | Change | Expected line |
|---|---|---|
| First plan | empty state | `Plan: 5 to add, 0 to change, 0 to destroy.` |
| Plan again, no change | — | `No changes. Your infrastructure matches the configuration.` |
| `server_count` 3 → 5 | | `Plan: 2 to add, 0 to change, 0 to destroy.` |
| `server_count` 5 → 2 | | `Plan: 0 to add, 0 to change, 3 to destroy.` |
| Hand-edit `server-1.txt` | drift | `server-1.txt` is planned to be created again (1 to add) |
| `environment` dev → prod (2 servers) | content changes | `Plan: 3 to add, 0 to change, 3 to destroy.` (2 servers + welcome replaced; `random_pet` untouched) |
| `destroy` | | `Plan: 0 to add, 0 to change, 4 to destroy.` |

Why a *replace* rather than an *update* in the dev → prod step? The
`local_file` resource cannot edit a file in place, so any change to
`content` is marked "forces replacement". Use this to explain the
`~` (update in place) and `-/+` (destroy then create) symbols.

---

## 5. The key ideas in four sentences

1. **Declarative:** you describe the end state; Terraform computes the steps.
2. **Idempotent:** applying the same code twice gives the same result. The second run does nothing.
3. **Convergent:** whatever the current state (empty, partial, drifted), `apply` moves reality to match the code.
4. **State is the memory:** Terraform maps code to real objects through `terraform.tfstate`, which is how it knows what to delete.

---

## 6. Likely student questions

**"Do I need to run init every time?"**
No. Run it once per working directory, and again whenever providers,
modules or the backend change. Terraform will tell you
("Error: Inconsistent dependency lock file" / "Backend initialization required")
when a re-init is needed.

**"I deleted `.terraform/`. Did I lose my infrastructure?"**
No. It is only a cache. Run `terraform init` again. Losing
`terraform.tfstate` is the dangerous case.

**"Why commit the lock file but not `.terraform/`?"**
The lock file is small and lists *which* versions to use. `.terraform/`
holds large, OS-specific binaries that each machine downloads for itself.

**"Plan said 5 to add but nothing happened."**
That is correct. `plan` never changes anything. Only `apply` does.

**"What if I run apply without a saved plan?"**
Terraform makes a fresh plan, shows it, and asks `yes` to confirm.
Saved plans (`-out`) are what CI/CD pipelines use, so the change that was
reviewed is exactly the change that gets applied.

**"Can init work offline?"**
Yes, if providers are already in a plugin cache (`TF_PLUGIN_CACHE_DIR`)
or a local mirror (`-plugin-dir`). Otherwise the first init needs the registry.
