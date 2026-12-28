# 02: Variables declared in variables.tf

**Idea:** move variable blocks to their own file. `main.tf` only *uses* them.
Terraform reads **all** `.tf` files in a folder together, so file names and
order don't matter to Terraform; the split is for people.

```
02-variables-in-variables-tf/
├── main.tf        ← provider + resource + outputs (uses var.filename, var.content)
└── variables.tf   ← variable blocks with defaults
```

## Commands

```powershell
terraform init
terraform plan
terraform apply          # type yes
Get-Content .\variables-tf.txt
terraform destroy        # type yes
```

## Expected

```
filename_used = "variables-tf.txt"
content_used  = "Value came from the default in variables.tf"
```

## Try it

Delete the `default = ...` line for `filename` and run `terraform plan`.
No value exists anywhere, so Terraform **asks**: `var.filename  Enter a value:`.
Put the line back afterwards.
