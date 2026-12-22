# Terraform Lifecycle Meta-Arguments – Teaching Practical

This project contains six independent labs. Each folder has its own `README.md` and Terraform configuration.

## Labs

1. `01-create-before-destroy` – create a replacement before removing the old object.
2. `02-prevent-destroy` – block accidental destruction or replacement.
3. `03-ignore-changes` – ignore selected out-of-band changes during updates.
4. `04-replace-triggered-by` – replace a resource when a related resource changes.
5. `05-preconditions-postconditions` – validate assumptions before and after resource operations.
6. `06-removed-block-destroy-false` – remove an object from Terraform state while leaving it in place.

## Requirements

- Terraform CLI 1.7 or later is recommended for the complete set, including the `removed` block lab.
- Internet access for the first provider installation.
- No Azure subscription is required. These labs are designed to run locally and do not provision cloud infrastructure.
- The `local` provider is used in labs that create files. `terraform_data` is a built-in Terraform resource.

Check your version:

```bash
terraform version
```

## How to run a lab

Open a terminal in one lab folder and run:

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

Read that folder's README before applying. Some labs intentionally ask you to edit a variable or configuration between runs so you can observe a lifecycle behavior.

## Important teaching notes

- Lifecycle rules influence Terraform's dependency graph and operation ordering.
- `prevent_destroy` is not an absolute protection if the resource block itself is removed from configuration. Keep the rule in the configuration and use remote backups/permissions for critical data.
- `ignore_changes` is not a general drift-remediation mechanism. It deliberately tells Terraform not to reconcile the selected attributes during updates.
- `create_before_destroy` only works as intended when the old and new objects can coexist (for example, unique names).
- `replace_triggered_by` references managed resources or their attributes. Use `terraform_data` when you need to turn a plain value change into a resource lifecycle event.
- `destroy = false` is used in a `removed` block. It removes Terraform's state association but leaves the real object untouched. Terraform then stops managing that object.

## Cleanup

Follow the cleanup section in each lab. The `prevent_destroy` and `removed` block labs have special cleanup steps. Do not blindly run `terraform destroy` in the `prevent_destroy` lab while the protection is enabled.
