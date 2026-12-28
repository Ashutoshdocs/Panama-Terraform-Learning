# 03: terraform.tfvars + variables.tf

**Idea:** `variables.tf` *declares* the variables (and defaults).
`terraform.tfvars` *assigns* values. It is loaded **automatically** and
**overrides** the defaults, so you change values without touching the code.

```
03-tfvars-with-variables-tf/
├── main.tf            ← resource uses var.filename, var.content
├── variables.tf       ← declarations, default = "variables-tf.txt"
└── terraform.tfvars   ← filename = "tfvars.txt"   (wins)
```

## Commands

```powershell
terraform init
terraform plan
terraform apply          # type yes
Get-Content .\tfvars.txt
terraform destroy        # type yes
```

## Expected

```
filename_used = "tfvars.txt"
content_used  = "Value came from terraform.tfvars"
```

The default `variables-tf.txt` is **not** used, because terraform.tfvars beats default.

## Try it

1. Rename `terraform.tfvars` to `my.tfvars` and run `terraform plan`.
   Result: `variables-tf.txt`. Only the exact name `terraform.tfvars` is auto-loaded.
2. Pick it by hand: `terraform plan -var-file="my.tfvars"`. Result: `tfvars.txt` again.
3. Rename it back to `terraform.tfvars`.
