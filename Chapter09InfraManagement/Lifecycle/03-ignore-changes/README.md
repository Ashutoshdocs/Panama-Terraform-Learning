# Lab 03 – `ignore_changes`

## Objective

See how Terraform can ignore changes to selected resource attributes during update planning.

## Lifecycle configuration

```hcl
lifecycle {
  ignore_changes = [file_permission]
}
```

Terraform still uses the configured value when creating the object. On later updates, it ignores differences to `file_permission`.

## Steps

1. Initialize and apply:

   ```bash
   terraform init
   terraform apply
   ```

2. Change the file permission outside Terraform.

   On Linux/macOS:

   ```bash
   chmod 0600 managed-note.txt
   ```

   On Windows, filesystem permission behavior differs; use WSL or Git Bash for this part if `chmod` is not supported by your filesystem.

3. Run:

   ```bash
   terraform plan
   ```

   Terraform should not propose changing the ignored `file_permission` attribute back to `0644`.

4. Change `content` in `main.tf` and run `terraform plan` again. Terraform should still detect the content change because only `file_permission` is ignored.

## Other forms

Ignore more than one attribute:

```hcl
lifecycle {
  ignore_changes = [
    file_permission,
    content
  ]
}
```

Ignore all attributes:

```hcl
lifecycle {
  ignore_changes = all
}
```

`ignore_changes = all` is broad: Terraform can create and destroy the object but will not propose updates to its attributes.

## Key teaching points

- `ignore_changes` applies to updates, not initial creation.
- Use it only when another process or team is intentionally responsible for the selected attributes.
- Ignoring an attribute can hide drift that you might otherwise want to detect.

## Cleanup

```bash
terraform destroy
```
