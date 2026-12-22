# Lab 06 – `removed` block with `lifecycle { destroy = false }`

## Objective

Remove an object from Terraform state without deleting the real object. This is useful when handing management of an existing object to another team or tool.

## Important correction

`destroy = false` is **not** a lifecycle argument to place inside a normal `resource` block. It belongs inside the `lifecycle` block of a `removed` block.

The `removed` block workflow is available in Terraform 1.7 and later.

## Phase 1 – Create the object

1. Initialize and apply:

   ```bash
   terraform init
   terraform apply
   ```

2. Confirm `handoff-record.txt` exists.

3. Inspect Terraform state:

   ```bash
   terraform state list
   ```

   You should see `local_file.handoff_file`.

## Phase 2 – Hand off management without deleting the file

1. Edit `main.tf`. Remove the entire `resource "local_file" "handoff_file"` block and its output. Add this block instead:

   ```hcl
   removed {
     from = local_file.handoff_file

     lifecycle {
       destroy = false
     }
   }
   ```

2. The complete configuration can be as small as:

   ```hcl
   terraform {
     required_version = ">= 1.7.0"
     required_providers {
       local = {
         source  = "hashicorp/local"
         version = "~> 2.5"
       }
     }
   }

   removed {
     from = local_file.handoff_file

     lifecycle {
       destroy = false
     }
   }
   ```

3. Run:

   ```bash
   terraform plan
   ```

   Review the plan. Terraform should indicate that the object will be removed from state without destroying the real file.

4. Apply:

   ```bash
   terraform apply
   ```

5. Verify both sides:

   ```bash
   terraform state list
   ```

   The resource should no longer be listed.

   Also verify that `handoff-record.txt` still exists on disk.

## What happened?

- Terraform removed its state association with the file.
- The file itself was not deleted.
- Terraform no longer manages changes to that file.
- If you want Terraform to manage it again, define/import it back into configuration using the appropriate import workflow.

## Alternative

The CLI command `terraform state rm` can also remove a resource from state, but a `removed` block allows you to review the intended handoff through a plan.

## Cleanup

After the state handoff, Terraform no longer manages the file. Delete `handoff-record.txt` manually when you no longer need it. Do not expect `terraform destroy` to remove it.
