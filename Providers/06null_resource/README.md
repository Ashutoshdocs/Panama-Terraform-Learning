# Small Terraform `null_resource` Demo

## 1. Objective

This is a very small, local-only practical to teach what `null_resource` does.

It does **not** create Azure resources, VMs, networks, or incur cloud charges.

Students will learn:

- `null_resource` does not create infrastructure.
- A provisioner can run a local command.
- `triggers` control when Terraform replaces the `null_resource`.
- A stable trigger does not cause the provisioner to run on every apply.
- `timestamp()` can force it to run on every apply.

## 2. Files

| File | Purpose |
|---|---|
| `versions.tf` | Declares the Null provider |
| `main.tf` | Defines variables, null_resource, local-exec and output |
| `terraform.tfvars.example` | Example input values |
| `.gitignore` | Ignores state and local variable files |

## 3. Prerequisites

Install Terraform CLI 1.6 or later.

Verify:

```powershell
terraform version
```

No Azure login or cloud subscription is needed.

## 4. Initialize

Open PowerShell in the extracted folder:

```powershell
cd .\terraform-null-resource-small-demo
```

Copy the example variable file:

```powershell
Copy-Item .\terraform.tfvars.example .\terraform.tfvars
```

Initialize:

```powershell
terraform init
terraform fmt
terraform validate
```

## 5. Demo 1 – First apply

```powershell
terraform plan
terraform apply
```

Type `yes`.

Expected terminal message:

```text
Hello, Terraform Student! The null_resource provisioner ran.
```

Explain:
- Terraform creates a `null_resource` state object.
- It does not create an Azure or other infrastructure resource.
- The `local-exec` provisioner runs the command on the machine executing Terraform.

## 6. Demo 2 – Apply again without changes

Run:

```powershell
terraform plan
terraform apply
```

Expected behavior: Terraform reports no changes and the greeting command does not run again.

Why? The trigger values have not changed. The `null_resource` is not replaced, so its create-time provisioner is not run again.

## 7. Demo 3 – Change a trigger

Open `terraform.tfvars` and change:

```hcl
student_name = "Terraform Student"
```

to:

```hcl
student_name = "Azure Student"
```

Run:

```powershell
terraform plan
```

Terraform should show that `null_resource.hello` must be replaced because `student_name` changed.

Apply:

```powershell
terraform apply
```

Expected message:

```text
Hello, Azure Student! The null_resource provisioner ran.
```

This is the key concept: **changing a trigger causes Terraform to replace the null_resource, which runs its create-time provisioner again.**

## 8. Demo 4 – Force it to run on every apply

In `terraform.tfvars`, set:

```hcl
run_every_apply = true
```

Run:

```powershell
terraform apply
```

Run it a second time:

```powershell
terraform apply
```

The provisioner runs again because `timestamp()` changes whenever Terraform evaluates the configuration for a new plan/apply.

To stop the every-apply behavior, set:

```hcl
run_every_apply = false
```

Then run `terraform apply` once to record the stable trigger value. Subsequent applies with no other changes should not rerun it.

## 9. Understand the code

```hcl
resource "null_resource" "hello" {
  triggers = {
    student_name = var.student_name
  }

  provisioner "local-exec" {
    command = "echo Hello, ${var.student_name}!"
  }
}
```

- `null_resource`: Terraform-managed lifecycle object; it does not create cloud infrastructure.
- `triggers`: map of values that Terraform watches for changes.
- `local-exec`: executes a command on the Terraform execution machine.
- Replacement: when a trigger changes, Terraform replaces the null resource and runs its create-time provisioner.

## 10. Why use it?

Use this demo to explain cases where a Terraform-managed action needs its own lifecycle, independently of a cloud resource. For example, a teaching example might print a message, generate a local marker file, or invoke a local script when an input changes.

Do not treat `null_resource` as a general configuration-management solution. Provisioners are a last resort because they are imperative and Terraform cannot fully understand or roll back arbitrary commands.

For new Terraform configurations, consider the built-in `terraform_data` resource as a modern alternative for many lifecycle-trigger patterns. This exercise uses `null_resource` specifically to teach the resource and the `hashicorp/null` provider.

## 11. Verify state

```powershell
terraform state list
terraform state show null_resource.hello
```

You should see `null_resource.hello` in Terraform state.

## 12. Cleanup

```powershell
terraform destroy
```

Type `yes`.

There are no Azure resources to clean up. The command removes the null resource from Terraform state.

## 13. Teaching summary

| Action | Does the provisioner run? | Reason |
|---|---|---|
| First `terraform apply` | Yes | Resource is created |
| Apply again with no changes | No | Trigger values are unchanged |
| Change `student_name` | Yes | Trigger changes; resource is replaced |
| Set `run_every_apply = true` | Yes, each apply | Timestamp changes every evaluation |
| `terraform destroy` | No create-time rerun | Resource is removed |

**One-line explanation for students:** `null_resource` does not create infrastructure; it gives Terraform a lifecycle object that can run provisioners again when its trigger values change.
