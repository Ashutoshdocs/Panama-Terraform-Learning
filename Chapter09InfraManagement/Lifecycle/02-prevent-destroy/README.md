# Lab 02 – `prevent_destroy`

## Objective

Protect a managed object from accidental deletion or replacement.

## Lifecycle configuration

```hcl
lifecycle {
  prevent_destroy = true
}
```

When this rule is present, Terraform rejects a plan that would destroy or replace the object.

## Steps

1. Initialize and create the file:

   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

2. Confirm `important-record.txt` exists.

3. Run:

   ```bash
   terraform destroy
   ```

   Terraform should reject the operation because the resource has `prevent_destroy = true`.

4. You can also test replacement protection by changing the `filename` argument in `main.tf` and running `terraform plan`. The replacement should be blocked.

## Important limitation

`prevent_destroy` only protects the object while the resource block containing this rule remains in configuration. If you remove the entire resource block, the rule is removed too, and Terraform can plan destruction. It is a useful guardrail, not a substitute for backups, access controls, retention locks, or recovery procedures.

## Cleanup

For this teaching lab only, remove the `lifecycle` block (or change `prevent_destroy` to `false`), then run:

```bash
terraform plan
terraform destroy
```

Do not remove protection from a production resource without the appropriate review and approval.
