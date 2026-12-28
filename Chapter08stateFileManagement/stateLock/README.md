# Terraform Remote State Locking Demo – VS Code + Git Bash

## 1. Objective

Demonstrate Terraform state locking by running two Terraform processes at nearly the same time from:

- Terminal 1: VS Code integrated terminal.
- Terminal 2: Git Bash.

Both terminals must use:

- The same project configuration.
- The same AzureRM remote backend.
- The same Storage Account.
- The same Blob container.
- The same state key: `terraform.tfstate`.

The expected demonstration:

1. Terminal 1 starts a Terraform apply.
2. Terraform acquires a lock on the remote state.
3. A demonstration-only resource waits for 90 seconds, keeping the apply active.
4. During that wait, Terminal 2 runs a Terraform plan.
5. Terminal 2 cannot acquire the state lock and reports that the state is locked.
6. Terminal 1 finishes and releases the lock.
7. Terminal 2 can then run its plan successfully.

## 2. Architecture

```text
VS Code terminal                         Git Bash terminal
----------------                         -----------------
Terminal 1                               Terminal 2
terraform apply                          terraform plan
     |                                        |
     +----------------+-----------------------+
                      |
                      v
             AzureRM remote backend
                      |
             Storage Account
                tfstateblaze
                      |
              Blob container
                  tfstate
                      |
            terraform.tfstate
                      |
               Azure Blob lease
                 STATE LOCK
```

**Critical requirement:** Both terminals must point to the same backend state key. If they use different state keys, they are managing different states and will not block each other.

## 3. Project files

| File | Purpose |
|---|---|
| `provider.tf` | AzureRM and Time providers |
| `backend.tf` | Azure Blob remote backend |
| `variables.tf` | Input variable declarations |
| `terraform.tfvars` | Demo values |
| `main.tf` | Resource Group and NSG |
| `lock_demo.tf` | 90-second wait to make the lock visible |
| `outputs.tf` | Terraform outputs |
| `.gitignore` | Excludes local state and generated files |

The `time_sleep.lock_demo` resource is only a teaching aid. It does not create an Azure resource. It deliberately waits for 90 seconds during creation so the second terminal has time to attempt a competing operation.

## 4. Prerequisites

- Terraform CLI 1.5 or later.
- Azure CLI installed.
- Azure subscription and authenticated identity.
- Existing backend Resource Group, Storage Account, and container.
- Permission to read/write blobs in the backend container.
- VS Code and Git Bash installed on Windows.

Backend values in this project:

| Setting | Value |
|---|---|
| Resource Group | `tfstate12345` |
| Storage Account | `tfstateblaze` |
| Container | `tfstate` |
| State key | `terraform.tfstate` |

The backend Storage Account and container must already exist. If your real Storage Account has a different name, update `backend.tf` before initialization.

## 5. Azure authentication and permissions

Sign in using Azure CLI. Do this before opening both terminals:

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

For AzureRM provider 4.x, set the subscription ID.

Git Bash:

```bash
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
```

For VS Code PowerShell terminal:

```powershell
$env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)
```

The backend uses Azure CLI and Microsoft Entra ID:

```hcl
use_cli          = true
use_azuread_auth = true
```

The identity needs the **Storage Blob Data Contributor** role on the Storage Account or a narrower appropriate scope. A management-plane Contributor role alone is not sufficient for Blob data access.

If needed, an administrator can assign the role:

```bash
STORAGE_ID=$(az storage account show \
  --resource-group tfstate12345 \
  --name tfstateblaze \
  --query id -o tsv)

USER_OBJECT_ID=$(az ad signed-in-user show --query id -o tsv)

az role assignment create \
  --assignee-object-id "$USER_OBJECT_ID" \
  --assignee-principal-type User \
  --role "Storage Blob Data Contributor" \
  --scope "$STORAGE_ID"
```

Allow time for role assignment propagation.

## 6. Step 1 – Open the SAME project directory in both terminals

Extract the ZIP into one folder, for example:

```text
C:\Terraform\terraform-azure-state-lock-demo
```

Open that folder in VS Code.

### Terminal 1 – VS Code

Open Terminal → New Terminal.

Check:

```powershell
Get-Location
```

### Terminal 2 – Git Bash

Open Git Bash and change to the exact same directory:

```bash
cd /c/Terraform/terraform-azure-state-lock-demo
pwd
```

The two paths should refer to the same physical project folder.

Do not create a second copy of the project for Git Bash.

## 7. Step 2 – Initialize the remote backend

Run this once from either terminal:

```bash
terraform init
```

If this project already has a different backend configuration and you intend to migrate existing state, do not blindly reconfigure it. Back up and use the appropriate migration procedure first.

Format and validate:

```bash
terraform fmt -recursive
terraform validate
```

Check the backend blob:

```bash
az storage blob list \
  --account-name tfstateblaze \
  --container-name tfstate \
  --auth-mode login \
  --output table
```

## 8. Step 3 – Confirm both terminals use the same state

In either terminal:

```bash
terraform workspace show
terraform state list
```

The workspace should normally be `default` for this simple demo.

The remote backend state key is `terraform.tfstate`. Both terminals must use the same workspace and key.

## 9. Step 4 – Start the lock from VS Code (Terminal 1)

In VS Code Terminal 1, run:

```bash
terraform apply -replace=time_sleep.lock_demo -auto-approve
```

What happens:

1. Terraform initializes the operation.
2. Terraform acquires the remote state lock.
3. Terraform replaces the `time_sleep.lock_demo` resource.
4. The resource waits for 90 seconds during creation.
5. The apply remains active while the lock is held.

Wait until you see output indicating that `time_sleep.lock_demo` is creating and that it will complete after 90 seconds.

Do not wait until the apply finishes before moving to Terminal 2.

If the resource has not been created before, this command also creates it and waits. On later runs, `-replace` forces it to be recreated so the wait happens again.

## 10. Step 5 – Attempt an operation from Git Bash (Terminal 2)

While Terminal 1 is still showing the 90-second wait, immediately switch to Git Bash Terminal 2.

Run:

```bash
terraform plan -lock-timeout=0s
```

Expected result: Terraform cannot acquire the state lock because Terminal 1 currently holds it.

The error usually includes wording similar to:

```text
Error: Error acquiring the state lock

Error message: state blob is already locked
```

Exact wording varies by Terraform version and backend response.

This is the proof: the second process is blocked from acquiring the same remote state lock while the first operation is active.

Do not use `-lock=false`. That disables locking and defeats the demonstration.

## 11. Step 6 – Wait for Terminal 1 to finish

Return to VS Code Terminal 1.

After the 90-second wait, the apply should finish and release the lock.

The lock is automatically released when the Terraform operation completes normally.

## 12. Step 7 – Retry from Git Bash

Now run in Git Bash:

```bash
terraform plan
```

It should now acquire the lock and proceed with the plan.

The lock error should no longer occur because Terminal 1 has completed.

## 13. Step 8 – Demonstrate waiting instead of failing immediately

Repeat the test if desired.

In VS Code Terminal 1:

```bash
terraform apply -replace=time_sleep.lock_demo -auto-approve
```

While it is waiting, run in Git Bash Terminal 2:

```bash
terraform plan -lock-timeout=120s
```

This tells Terraform to wait up to 120 seconds to acquire the lock rather than failing immediately.

After Terminal 1 completes and releases the lock, Terminal 2 should be able to continue, provided the lock becomes available within the timeout.

## 14. What exactly is being locked?

For the AzureRM backend, Terraform uses Azure Blob Storage lease functionality to coordinate access to the state blob.

The lock protects Terraform state operations from concurrent writers. It helps prevent two Terraform runs from simultaneously modifying the same state.

Important points:

- Locking is associated with the backend state, not with the VS Code application or Git Bash application.
- The two terminals can be on the same computer or different machines.
- Both processes must target the same state key and workspace.
- Terraform automatically acquires and releases locks for operations that require locking.
- Do not manually delete the lock blob or break the lease during a normal demo.

## 15. Optional – Observe the lock in Azure Portal

While Terminal 1 is in the 90-second wait:

1. Open Azure Portal.
2. Navigate to the Storage Account `tfstateblaze`.
3. Open Data storage → Containers.
4. Open container `tfstate`.
5. Locate `terraform.tfstate`.
6. Inspect available blob properties or lease status if exposed by the portal.

The portal display can vary. The most reliable classroom proof is the lock-acquisition error from Terminal 2 while Terminal 1 is still running.

## 16. Common mistakes

### The second terminal does not show a lock error

Check:

- Both terminals are in the same project folder.
- Both are using the same backend configuration.
- Both use the same `terraform.tfstate` key.
- Both use the same workspace.
- Terminal 1 is still running.
- Terminal 1 is actually performing an operation that holds a state lock.

A normal `terraform plan` or `apply` can finish quickly. The `time_sleep` resource is included to keep the first apply active long enough for the test.

### Different state keys

If one terminal uses `terraform.tfstate` and the other uses `dev.tfstate`, they use separate state blobs and do not contend for the same lock.

### Different workspaces

Different workspaces generally map to different state instances. Use the same workspace in both terminals.

### Backend permission error

Confirm the signed-in identity has Storage Blob Data Contributor and that RBAC has propagated.

### Provider installation or lock-file conflict

Run `terraform init` once in the shared project directory before the exercise. Avoid running `terraform init` simultaneously from both terminals.

### Lock remains after an interrupted run

First confirm that no Terraform process is still running and that the lock is genuinely stale. Only then consider `terraform force-unlock` using the lock ID shown by Terraform. Never force-unlock an active operation.

## 17. Cleanup

The demonstration-only `time_sleep.lock_demo` resource is not an Azure resource. You can remove it from `lock_demo.tf` after the class and run:

```bash
terraform apply
```

Review the plan before approving. Do not use `terraform destroy` as a cleanup shortcut because the configuration also manages a real Resource Group and NSG.

## 18. Final classroom sequence

| Order | Terminal | Command/action | Expected observation |
|---|---|---|---|
| 1 | Either | `terraform init` | Remote backend initialized |
| 2 | VS Code | `terraform apply -replace=time_sleep.lock_demo -auto-approve` | Apply starts and holds lock |
| 3 | Git Bash | `terraform plan -lock-timeout=0s` | Lock acquisition fails |
| 4 | VS Code | Wait for apply to finish | Lock released |
| 5 | Git Bash | `terraform plan` | Plan succeeds |
| 6 | VS Code | Repeat apply | Lock can be demonstrated again |

## 19. Expected learning outcome

Students should understand:

1. What Terraform state locking is.
2. Why concurrent state modifications are dangerous.
3. How Azure Blob Storage lease-based locking protects the state.
4. Why both Terraform processes must use the same backend and state key.
5. How `-lock-timeout` changes lock-wait behavior.
6. Why `-lock=false` should not be used for normal operations.
7. Why `force-unlock` is only for verified stale locks.

**Final result:** VS Code starts an apply and holds the remote state lock. Git Bash attempts a plan against the same state and receives a lock error. Once the first operation completes, the second terminal can proceed.
