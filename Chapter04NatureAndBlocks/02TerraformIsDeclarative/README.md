# Terraform Demo: Declarative + init → plan → apply

A classroom demo that runs **entirely on your laptop**. It uses only the
`hashicorp/local` and `hashicorp/random` providers, so you need no cloud
account and no credentials, and it costs nothing.

## Prerequisites

- Terraform **1.5 or newer** (`terraform version`)
- Internet access the first time you run `terraform init` (to download providers)
- Bash (macOS, Linux, or WSL / Git Bash on Windows). On Windows without bash,
  type the commands from this README by hand.

## What's inside

```
terraform-declarative-demo/
├── README.md                        ← you are here (lesson flow)
├── TEACHING_NOTES.md                ← what init creates, file by file + Q&A
├── 01-imperative-vs-declarative/
│   ├── imperative.sh                ← a bash script that breaks when re-run
│   └── README.md
├── 02-workflow/                     ← the main Terraform demo
│   ├── versions.tf                  ← required_providers (what init downloads)
│   ├── main.tf                      ← desired state: N server files + 1 module
│   ├── variables.tf
│   ├── outputs.tf
│   ├── terraform.tfvars             ← the knobs you change live
│   ├── .gitignore                   ← what to commit / not commit
│   └── modules/welcome/main.tf      ← a local module (shows modules.json)
├── 03-backend-init/                 ← optional: init with an explicit backend
│   ├── main.tf
│   └── README.md
└── scripts/
    ├── demo.sh                      ← guided 12-step demo with pauses
    ├── show-files.sh                ← lists every file incl. hidden ones
    └── cleanup.sh                   ← reset to the original state
```

## Quick start

```bash
unzip terraform-declarative-demo.zip
cd terraform-declarative-demo
chmod +x scripts/*.sh 01-imperative-vs-declarative/*.sh

./scripts/demo.sh            # guided; press Enter before each step
# or
AUTO=1 ./scripts/demo.sh     # run straight through

./scripts/cleanup.sh         # reset afterwards
```

## Lesson flow (about 45 minutes)

| # | Part | Time | What students see |
|---|------|------|-------------------|
| 1 | `01-imperative-vs-declarative` | 5 min | A bash script duplicates content when re-run and never deletes anything |
| 2 | Before `init` | 2 min | Only `.tf` files exist |
| 3 | `terraform init` | 8 min | `.terraform/` and `.terraform.lock.hcl` appear; **no state yet** |
| 4 | `terraform plan -out=tfplan` | 5 min | `Plan: 5 to add`; nothing is created; a `tfplan` file appears |
| 5 | `terraform apply tfplan` | 5 min | Files are created; `terraform.tfstate` appears |
| 6 | Plan again | 3 min | `No changes`: **idempotent** |
| 7 | 3 → 5 → 2 servers | 7 min | Terraform adds 2, then destroys 3, and you never wrote that logic |
| 8 | Drift | 5 min | A hand-edited file is detected and repaired |
| 9 | dev → prod | 3 min | Changed files are replaced (`-/+`); the random team name stays |
| 10 | `terraform destroy` | 2 min | Only what is in state gets removed |
| 11 | `03-backend-init` (optional) | 5 min | `.terraform/terraform.tfstate` = backend cache, not real state |

## Run it by hand (without the script)

```bash
cd 02-workflow

terraform init                    # download providers + modules, write lock file
terraform validate
terraform plan -out=tfplan        # preview: 5 to add
terraform apply tfplan            # create; writes terraform.tfstate
terraform plan                    # "No changes."  <- declarative / idempotent

# edit terraform.tfvars: server_count = 5
terraform apply                   # 2 to add
# edit terraform.tfvars: server_count = 2
terraform apply                   # 3 to destroy

echo "hacked" >> output/server-1.txt
terraform plan                    # drift detected -> 1 to add (recreate)
terraform apply

terraform destroy
```

## The workflow in one picture

```
   .tf code (desired state)
          │
          ▼
  ┌──────────────────┐   downloads providers + modules, writes lock file,
  │  terraform init  │   configures backend. Safe to re-run any time.
  └────────┬─────────┘
           ▼
  ┌──────────────────┐   refresh real world → compare with code →
  │  terraform plan  │   print diff (+ create, ~ update, -/+ replace, - destroy)
  └────────┬─────────┘   Changes nothing.
           ▼
  ┌──────────────────┐   executes the diff via provider APIs,
  │  terraform apply │   then records the result in terraform.tfstate
  └────────┬─────────┘
           ▼
     terraform.tfstate  (Terraform's memory of what it manages)
```

See **TEACHING_NOTES.md** for a file-by-file explanation of what `init` creates.
