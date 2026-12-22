# Lab 05 – `precondition` and `postcondition`

## Objective

Validate assumptions before Terraform performs an operation and verify conditions after the resource operation.

## Precondition

A precondition checks an assumption before the resource operation proceeds. In this lab, only `dev`, `test`, and `prod` are accepted.

```hcl
precondition {
  condition     = contains(var.approved_environments, var.environment)
  error_message = "The environment must be one of: dev, test, prod."
}
```

## Postcondition

A postcondition checks a result after the resource operation. If it fails, Terraform reports the failure and blocks downstream resources that depend on the object.

```hcl
postcondition {
  condition     = self.filename != ""
  error_message = "The generated deployment marker must have a non-empty filename."
}
```

## Steps – successful precondition

1. Run:

   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

2. The default environment is `dev`, which is allowed.

## Steps – failed precondition

1. Create or edit `terraform.tfvars`:

   ```hcl
   environment = "sandbox"
   ```

2. Run:

   ```bash
   terraform plan
   ```

3. Observe the custom precondition error. Terraform should not proceed with creating the resource.

4. Change the value back to `dev` and plan/apply again.

## Teaching notes

- Preconditions are useful for checking inputs, supported regions, required SKUs, or architecture assumptions.
- Postconditions are useful for validating provider-returned attributes or resource results.
- A postcondition failure does not necessarily roll back an object that the provider has already created. Treat it as a validation failure, inspect the resulting state and remote object, and remediate deliberately.

## Cleanup

```bash
terraform destroy
```

Delete `terraform.tfvars` if you created it.
