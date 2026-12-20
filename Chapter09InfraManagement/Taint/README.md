# Terraform Taint Practical – Mark a Resource for Replacement

## 1. Objective

This practical teaches the idea of **tainting a Terraform resource**: marking a resource instance so Terraform replaces it during the next apply.

The project uses Terraform's built-in `terraform_data` resource. It does not require Azure credentials, an external provider, or billable cloud infrastructure.

Students will learn:

1. What resource tainting means.
2. How Terraform tracks resource instances in state.
3. How the historical `terraform taint` command works.
4. Why `terraform taint` is deprecated.
5. How to use the recommended `terraform apply -replace=...` workflow.
6. How to verify a replacement in the Terraform plan and state.

## 2. Important: `terraform taint` is deprecated

The `terraform taint` command was deprecated in Terraform 0.15.2.

The modern recommended approach is:

```bash
terraform apply -replace="terraform_data.demo"
```

This is preferable because the replacement is visible in the plan and the apply is performed as one reviewed operation.

This practical deliberately teaches both:

- **Legacy teaching command:** `terraform taint`
- **Recommended modern command:** `terraform apply -replace`

Depending on the Terraform version, the legacy command may display a deprecation warning. It may be removed in a future Terraform release, so do not use it as the normal workflow in new automation.

## 3. What does taint mean?

Terraform maintains a state record for each resource instance.

When a resource is tainted, Terraform marks that instance as needing replacement. At the next apply, Terraform plans to destroy and recreate that resource.

```text
Before taint
------------
Terraform state
└── terraform_data.demo
      Status: normal

After taint
-----------
Terraform state
└── terraform_data.demo
      Status: tainted / marked for replacement

Next terraform apply
--------------------
Destroy old instance
        |
        v
Create replacement instance
```

Tainting does not immediately recreate the resource. It marks the resource for replacement on a subsequent apply.

## 4. Why use terraform_data for this demo?

The project uses:

```hcl
resource "terraform_data" "demo" {
  input = {
    application = var.application_name
    environment = var.environment
    version     = var.application_version
  }

  triggers_replace = [
    var.replacement_trigger
  ]
}
```

`terraform_data` is a built-in resource available in modern Terraform. It allows the class to demonstrate state and replacement behavior without creating a VM, Storage Account, or other billable Azure service.

## 5. Project files

| File | Purpose |
|---|---|
| `main.tf` | Defines the demo resource |
| `variables.tf` | Declares input variables |
| `terraform.tfvars` | Provides classroom values |
| `outputs.tf` | Displays resource ID and stored input |
| `.gitignore` | Excludes state and generated files |

## 6. Prerequisites

Install Terraform CLI 1.4 or later (Terraform 1.5+ recommended).

Check:

```bash
terraform version
```

No Azure login is required for this project.

## 7. Step 1 – Initialize Terraform

Open a terminal in the project folder:

```bash
terraform init
```

Validate:

```bash
terraform validate
```

Format:

```bash
terraform fmt -recursive
```

## 8. Step 2 – Create the initial resource

Run:

```bash
terraform plan
```

Review the plan. It should propose creating:

```text
terraform_data.demo
```

Apply:

```bash
terraform apply
```

Type `yes` when prompted.

View the state:

```bash
terraform state list
```

Expected:

```text
terraform_data.demo
```

Inspect the resource:

```bash
terraform state show terraform_data.demo
```

Display outputs:

```bash
terraform output
```

Explain that Terraform has now recorded the resource instance in its state.

## 9. Step 3 – Understand the normal plan

Run:

```bash
terraform plan
```

Expected result:

```text
No changes. Your infrastructure matches the configuration.
```

This is the baseline. The resource exists and its configuration matches the state.

## 10. Step 4 – Demonstrate the legacy terraform taint command

Run:

```bash
terraform taint terraform_data.demo
```

This marks the resource instance as tainted in state.

Inspect the state:

```bash
terraform state list
terraform state show terraform_data.demo
```

Depending on Terraform version, state inspection may show that the resource is tainted or the plan will identify it as needing replacement.

Now run:

```bash
terraform plan
```

Look for a replacement action. Terraform plan notation commonly shows:

```text
-/+ destroy and then create replacement
```

or an equivalent replacement indication.

**Do not run `terraform apply` yet if you want to inspect the plan with the class.**

Apply the replacement:

```bash
terraform apply
```

Review the plan and type `yes`.

Verify:

```bash
terraform state show terraform_data.demo
terraform output
```

The resource has been replaced. The new resource instance will generally have a new ID.

### Teaching note

`terraform taint` changes state immediately by marking the instance for replacement. It does not itself perform the destroy/create operation. The replacement happens during a later apply.

## 11. Step 5 – Recommended modern approach: -replace

The modern workflow is more direct and avoids separately tainting the state.

Run:

```bash
terraform plan -replace="terraform_data.demo"
```

This previews the replacement without applying it.

Look for the replacement action:

```text
-/+ destroy and then create replacement
```

Then apply:

```bash
terraform apply -replace="terraform_data.demo"
```

Review the plan and approve.

Verify:

```bash
terraform state show terraform_data.demo
terraform output
```

Explain the difference:

| Legacy workflow | Recommended workflow |
|---|---|
| `terraform taint ADDRESS` | `terraform plan -replace=ADDRESS` |
| Then run `terraform apply` | Then run `terraform apply -replace=ADDRESS` |
| Marks the instance in state first | Requests replacement as part of the plan/apply operation |
| Deprecated | Recommended |

## 12. Step 6 – Demonstrate automatic replacement using configuration

Tainting is not the only way to replace a resource.

The project includes:

```hcl
triggers_replace = [
  var.replacement_trigger
]
```

Open `terraform.tfvars`.

Change:

```hcl
replacement_trigger = "initial"
```

to:

```hcl
replacement_trigger = "class-demo-2"
```

Run:

```bash
terraform plan
```

Terraform should propose replacing `terraform_data.demo`, because the `triggers_replace` value changed.

Apply:

```bash
terraform apply
```

This demonstrates a declarative replacement trigger, rather than manually marking a resource as tainted.

## 13. Step 7 – Compare resource IDs

Before and after a replacement, run:

```bash
terraform output -raw demo_resource_id
```

A replacement of `terraform_data.demo` creates a new resource instance ID.

You can also inspect the full resource:

```bash
terraform state show terraform_data.demo
```

Explain that replacement means the previous instance is removed from the managed state and a new instance is created.

## 14. Common questions

### Does terraform taint immediately destroy a resource?

No. It marks the resource instance for replacement. The destroy/create happens during a subsequent apply.

### Is terraform taint still recommended?

No. It was deprecated in Terraform 0.15.2. Prefer `terraform apply -replace` or `terraform plan -replace` followed by apply.

### Does taint change the .tf configuration?

No. Taint is a state operation. It does not edit `main.tf`.

### Can I taint a resource in a module?

Yes, use its full Terraform address. For example:

```bash
terraform apply -replace="module.web.azurerm_linux_virtual_machine.vm"
```

Use the exact address shown by:

```bash
terraform state list
```

### What happens if I taint the wrong resource?

The next apply may destroy and recreate that resource. Always inspect the address and plan before applying.

### Is replacement always safe?

No. Replacing a real resource can cause downtime, data loss, or dependent-resource changes. Review the plan carefully, especially for VMs, databases, disks, and production infrastructure.

## 15. Optional – Practice with a saved plan

Preview a replacement:

```bash
terraform plan -replace="terraform_data.demo" -out=replace.tfplan
```

Review the saved plan:

```bash
terraform show replace.tfplan
```

Apply the saved plan:

```bash
terraform apply replace.tfplan
```

This demonstrates reviewing a plan before executing the replacement.

## 16. Cleanup

This project uses only the built-in `terraform_data` resource and does not create billable cloud infrastructure.

To remove the demo state and resource:

```bash
terraform destroy
```

Review the destroy plan and type `yes`.

## 17. Final command recap

```bash
terraform init
terraform validate
terraform plan
terraform apply

# Inspect resource and state
terraform state list
terraform state show terraform_data.demo

# Legacy command – deprecated
terraform taint terraform_data.demo
terraform plan
terraform apply

# Recommended modern method
terraform plan -replace="terraform_data.demo"
terraform apply -replace="terraform_data.demo"

# Inspect outputs
terraform output
terraform output -raw demo_resource_id

# Cleanup
terraform destroy
```

## 18. Expected learning outcome

At the end of the practical, students should be able to explain:

1. What a tainted resource means.
2. How Terraform state records resource instances.
3. Difference between marking a resource for replacement and actually replacing it.
4. Why `terraform taint` is deprecated.
5. How to use `-replace` to preview and perform a replacement.
6. How to identify replacement actions in a Terraform plan.
7. Why replacing production resources requires careful review.

**Final result:** Students can mark a Terraform resource for replacement, inspect the plan, perform the replacement, and explain why `-replace` is the recommended modern workflow.
