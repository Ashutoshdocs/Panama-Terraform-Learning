# Lab 04 – `replace_triggered_by`

## Objective

Force one resource to be replaced when a related managed resource changes, even if the dependent resource's own arguments have not changed.

## Why `terraform_data`?

`replace_triggered_by` accepts references to managed resources or their attributes. A plain input variable is not itself a resource lifecycle event. `terraform_data` converts the variable value into a managed resource that can be referenced.

## Configuration

```hcl
resource "terraform_data" "application" {
  input = "Application deployment marker"

  lifecycle {
    replace_triggered_by = [
      terraform_data.configuration
    ]
  }
}
```

## Steps

1. Initialize and apply:

   ```bash
   terraform init
   terraform apply
   ```

2. Record the `application_id` output.

3. Change `configuration_revision` in `main.tf` from `revision-1` to `revision-2`.

4. Run:

   ```bash
   terraform plan
   ```

   Terraform should show `terraform_data.configuration` changing and `terraform_data.application` being replaced because it references the configuration resource in `replace_triggered_by`.

5. Apply and compare the new `application_id`.

## Attribute-level trigger

You can reference a specific attribute of a managed resource, for example:

```hcl
lifecycle {
  replace_triggered_by = [
    terraform_data.configuration.output
  ]
}
```

## Key teaching points

- The referenced item must be a managed resource or an attribute reference to one.
- This is useful when a VM, application deployment marker, or another resource must be recreated when a related configuration resource changes.
- The example uses `terraform_data`, so no cloud infrastructure is created.

## Cleanup

```bash
terraform destroy
```
