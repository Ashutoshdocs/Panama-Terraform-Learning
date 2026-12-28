# 04: Two *.auto.tfvars files

**Idea:** every file ending in `.auto.tfvars` is loaded **automatically**.
With two of them, Terraform reads them in **alphabetical order (A → Z)**.
The later file overrides the earlier one, **per variable**.

```
04-two-auto-tfvars/
├── main.tf
├── variables.tf          ← defaults (lowest)
├── common.auto.tfvars    ← read 1st ("c"): filename + content
└── terrax.auto.tfvars    ← read 2nd ("t"): filename only  (wins for filename)
```

## Commands

```powershell
terraform init
terraform plan
terraform apply          # type yes
Get-Content .\terrax.txt
terraform destroy        # type yes
```

## Expected

```
filename_used = "terrax.txt"                          ← from terrax.auto.tfvars (read last)
content_used  = "Value came from common.auto.tfvars"  ← terrax doesn't set content
```

## Try it

1. Rename `terrax.auto.tfvars` to `a.auto.tfvars` and run `terraform plan`.
   Now it is read first, so `common.txt` wins.
2. Rename it back to `terrax.auto.tfvars`.
3. Command line beats all auto files: `terraform plan -var="filename=cli.txt"`
