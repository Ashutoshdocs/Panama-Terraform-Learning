# Terraform Demo: Saved Plans with Different Variables Files

Teach how to **save a plan** made with a particular variables file and
**apply it later**, exactly as it was reviewed. The demo runs on your laptop
with the `hashicorp/local` provider, so you need no cloud account.

## Files

```
terraform-saved-plan-demo/
├── main.tf             ← one local_file resource: student.txt with content = var.message
├── variables.tf        ← declares var.message (no default)
├── terraform.tfvars    ← message = "Created by plan"       (loaded automatically)
├── dev.tfvars          ← message = "Created by DEV plan"   (only with -var-file)
├── prod.tfvars         ← message = "Created by PROD plan"  (only with -var-file)
├── .gitignore
└── scripts/
    ├── demo.sh         ← guided 13-step demo (press Enter between steps)
    └── cleanup.sh      ← reset to the original files
```

## Quick start

```bash
unzip terraform-saved-plan-demo.zip
cd terraform-saved-plan-demo
chmod +x scripts/*.sh
./scripts/demo.sh             # guided
AUTO=1 ./scripts/demo.sh      # non-stop
./scripts/cleanup.sh          # reset
```

You need Terraform 1.5 or newer and internet access for the first `init`.
On Windows without bash, type the commands from the **Workflow** section by hand.
They are the same in PowerShell.

---

# Part 1: Theory

## 1. Plan vs saved plan

| | `terraform plan` | `terraform plan -out=x.tfplan` |
|---|---|---|
| Shows the diff | Yes | Yes |
| Changes infrastructure | No | No |
| Writes a file | No | Yes: a binary **plan file** |
| Later `apply` | Re-plans from scratch and asks `yes` | `terraform apply x.tfplan` runs **exactly** that plan with no prompt |

A normal `terraform apply` re-plans first. Between your review and your
"yes", the code, the variables or the real world could change, and you would
apply something you never reviewed. A saved plan removes that gap:
**what you reviewed is what gets applied.**

## 2. Where variable values come from (precedence)

Terraform loads variable values in this order. **Later wins.**

1. Environment variables `TF_VAR_message=...`
2. `terraform.tfvars` (automatic)
3. `terraform.tfvars.json` (automatic)
4. `*.auto.tfvars` / `*.auto.tfvars.json` (automatic, in alphabetical order)
5. `-var-file=...` and `-var 'name=value'` on the command line, in the order you type them

So `terraform plan -var-file=dev.tfvars` uses **"Created by DEV plan"**,
even though `terraform.tfvars` says "Created by plan".

## 3. What is inside a plan file

A `.tfplan` file is a snapshot of everything needed to repeat the decision:

- the **planned changes** (create / update / replace / destroy)
- the **variable values** used at plan time, so dev values stay dev values
- a **copy of the configuration** (`.tf` files) at plan time
- a reference to the **state snapshot** it was planned against (lineage + serial)
- the provider versions and the backend settings

Read it with:

```bash
terraform show dev.tfplan            # human-readable
terraform show -json dev.tfplan      # machine-readable (e.g. for policy checks)
```

## 4. Rules of saved plans (the demo proves each one)

| Rule | What happens if you break it | Demo step |
|---|---|---|
| Variables are frozen in the plan | `apply -var-file=... plan` is rejected | 8 |
| Edits made after planning are ignored | Editing `dev.tfvars` after planning has no effect | 7, 9 |
| The plan only fits the state it was made against | `Error: Saved plan is stale` | 10 |
| A plan can be applied only once | Second apply → stale | 12 |
| Same Terraform version, providers and working directory (`init` done) | Apply refuses to run | — |

**Why "stale"?** Every apply increments the state's serial number. The plan
recorded the serial it was based on. If the state changed since then, maybe
because another plan was applied, the plan's assumptions may be wrong, so
Terraform refuses rather than guessing. The fix is always the same:
**plan again.**

## 5. Security notes

- Plan files can contain **sensitive values in plain text** (variables, attributes).
  Treat them like secrets: don't commit them (see `.gitignore`), and delete them after use.
- In CI/CD, store plan files as short-lived, access-controlled pipeline artifacts.

## 6. One state, or one per environment?

To keep things simple, this demo uses **one state** for both variables files,
so applying DEV and then PROD *replaces* the same `student.txt`, and the
second saved plan goes stale. That is the point of steps 10–12.

In real projects each environment has **its own state**, so dev and prod
plans never interfere. You do this with separate backends or folders, or with
workspaces:

```bash
terraform workspace new dev
terraform plan -var-file=dev.tfvars -out=dev.tfplan
```

---

# Part 2: Workflow

## The picture

```
              dev.tfvars                       prod.tfvars
                  │                                 │
                  ▼                                 ▼
 terraform plan -var-file=dev.tfvars   terraform plan -var-file=prod.tfvars
          -out=dev.tfplan                      -out=prod.tfplan
                  │                                 │
                  ▼                                 ▼
             dev.tfplan  ── review: terraform show ──  prod.tfplan
                  │                                 │
           (minutes or days later)                  │
                  ▼                                 ▼
       terraform apply dev.tfplan        terraform apply prod.tfplan
        (no vars, no prompt)              ✖ stale if state changed → re-plan
```

## Step by step (manual commands)

```bash
# 0. Prepare
terraform init

# 1. Plain plan: uses terraform.tfvars automatically, saves nothing
terraform plan

# 2. Save one plan per variables file
terraform plan -var-file=dev.tfvars  -out=dev.tfplan
terraform plan -var-file=prod.tfvars -out=prod.tfplan
ls *.tfplan                       # two plan files; student.txt does NOT exist yet

# 3. Review the saved plans
terraform show dev.tfplan
terraform show prod.tfplan

# 4. "Later": edit dev.tfvars, then apply the saved dev plan
#    student.txt still says "Created by DEV plan" (the value at plan time)
terraform apply -var-file=prod.tfvars dev.tfplan   # ✖ rejected: vars are frozen
terraform apply dev.tfplan                          # ✔ no prompt
cat student.txt                                     # Created by DEV plan

# 5. Apply the prod plan made earlier
terraform apply prod.tfplan       # ✖ Error: Saved plan is stale

# 6. Re-plan prod against the current state, then apply
terraform plan -var-file=prod.tfvars -out=prod.tfplan    # shows -/+ replace
terraform apply prod.tfplan
cat student.txt                                     # Created by PROD plan

# 7. Same plan twice?
terraform apply prod.tfplan       # ✖ stale: a plan is single-use

# 8. Saved destroy plan
terraform plan -destroy -var-file=prod.tfvars -out=destroy.tfplan
terraform apply destroy.tfplan
```

## Expected results

| Step | Expected |
|---|---|
| `plan -var-file=dev.tfvars -out=dev.tfplan` | `Plan: 1 to add` and `Saved the plan to: dev.tfplan` |
| `plan -var-file=prod.tfvars -out=prod.tfplan` | `Plan: 1 to add` (state is still empty) |
| `apply dev.tfplan` | `Apply complete! Resources: 1 added`; file says `Created by DEV plan` |
| `apply prod.tfplan` (old plan) | `Error: Saved plan is stale` |
| Re-plan prod | `Plan: 1 to add, 0 to change, 1 to destroy` (content change forces replacement) |
| `apply destroy.tfplan` | `Resources: 1 destroyed` |

## How teams use this in CI/CD

1. A pull request triggers `terraform plan -var-file=<env>.tfvars -out=<env>.tfplan`.
2. The `terraform show` output is posted to the PR for review.
3. After approval, the **same plan file** is applied: `terraform apply <env>.tfplan`.
4. If anything changed in between, the apply fails as stale, and the pipeline re-plans
   and asks for review again. Nothing un-reviewed ever reaches production.

## Classroom questions

1. Why doesn't `terraform apply dev.tfplan` ask "yes"?
2. Why didn't editing `dev.tfvars` after planning change the result?
3. Why did the old prod plan fail after dev was applied?
4. Why should `*.tfplan` be in `.gitignore`?
5. How would separate state per environment change step 5?
