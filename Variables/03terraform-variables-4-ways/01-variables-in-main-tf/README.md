# 01: Variables and values inside main.tf

**Idea:** a variable is declared with `variable "name" { }`, used as `var.name`,
and here gets its value from `default`, all in one file.

```
01-variables-in-main-tf/
└── main.tf    ← provider + variables (with defaults) + resource + outputs
```

## Commands

```powershell
terraform init
terraform plan
terraform apply          # type yes
Get-Content .\main-tf.txt
terraform destroy        # type yes
```

## Expected

```
filename_used = "main-tf.txt"
content_used  = "Value came from the default in main.tf"
```

## Try it

Change `default = "main-tf.txt"` to `"hello.txt"` and run `terraform plan`
again. To change the value, you had to **edit the code**. The next folders fix that.
