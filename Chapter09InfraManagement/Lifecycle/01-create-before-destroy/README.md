# Lab 01 – `create_before_destroy`

## Objective

Understand how Terraform creates a replacement object before deleting the old object when a change requires replacement.

## Concept

Normally, Terraform may destroy an existing object first and then create its replacement. With:

```hcl
lifecycle {
  create_before_destroy = true
}
```

Terraform attempts the reverse order: create the replacement first, then remove the old object.

Both objects must be able to exist at the same time. Real cloud resources with globally unique names or fixed addresses may not support this pattern without a naming strategy.

## Why this lab uses files

The `local_file` resource creates a local file. Changing `filename` forces replacement, and two different filenames can coexist. This demonstrates the ordering without creating billable Azure resources.

## Steps

1. Run:

   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

2. Confirm `release-v1.txt` exists.

3. Change the default in `main.tf` from `release-v1.txt` to `release-v2.txt`, or create a `terraform.tfvars` file:

   ```hcl
   release_name = "release-v2.txt"
   ```

4. Run:

   ```bash
   terraform plan
   ```

5. Inspect the plan. The new file is created before the old file is destroyed because `create_before_destroy` is enabled.

6. Apply and inspect the folder. `release-v2.txt` should remain; the old managed file should be removed.

## Key teaching points

- This setting changes replacement ordering; it does not guarantee application-level zero downtime by itself.
- The replacement must be able to coexist with the old object.
- Dependencies can inherit create-before-destroy behavior through Terraform's dependency graph.

## Cleanup

```bash
terraform destroy
```

Remove any manually created `terraform.tfvars` file if you added one.
