# GitHub Actions + Terraform + Azure Remote State (DEV / PROD / PSQ)

A practical teaching project showing how GitHub Actions can run Terraform against Azure, with remote state stored in three separate Azure Blob containers.

## 1. What you will build

For each selected environment, the pipeline provisions:

- Azure Resource Group
- Linux App Service Plan (Basic B1)
- Linux Python Web App
- Standard LRS Storage Account
- Private Blob container named `appdata`
- System-assigned managed identity for the Web App
- `Storage Blob Data Contributor` role assignment for the Web App identity

The sample Flask UI displays the environment and saves submitted notes as JSON blobs. The Web App accesses Blob Storage through managed identity; no storage account key is placed in the application.

### Architecture

```text
GitHub repository
  |
  | workflow_dispatch: environment + action
  v
GitHub Actions runner
  |
  | Azure OIDC login (no client secret)
  v
Azure subscription
  |
  +-- Terraform state backend
  |     +-- Storage Account
  |           +-- dev  / terraform.tfstate
  |           +-- prod / terraform.tfstate
  |           +-- psq  / terraform.tfstate
  |
  +-- Terraform-managed application resources
        +-- DEV Resource Group / Web App / Storage Account
        +-- PROD Resource Group / Web App / Storage Account
        +-- PSQ Resource Group / Web App / Storage Account
```

## 2. Important: state isolation design

This project uses **one Azure Storage Account and three Blob containers**:

| Environment | Container | Blob key |
|---|---|---|
| DEV | `dev` | `terraform.tfstate` |
| PROD | `prod` | `terraform.tfstate` |
| PSQ | `psq` | `terraform.tfstate` |

The workflow selects the matching `backend-<environment>.hcl` file and runs `terraform init -reconfigure`.

The backend container is selected at initialization time. Terraform variables and `.tfvars` files cannot dynamically select a backend. This is why there are three small backend configuration files.

This project does **not** use Terraform CLI workspaces to separate these three state files. The three containers provide the state separation. Each pipeline run starts with the default workspace in the selected container.

## 3. Repository location

Place the project files in your repository at:

```text
Panama-Terraform-Learning/                 # GitHub repository root
├── .github/workflows/terraform.yml        # Active workflow (must be at repository root)
└── Chapter11Reuseability/
    └── 04workspace/
        └── 02workspacePipeline/
            ├── app/
            ├── terraform.tf
            ├── variable.tf
            ├── main.tf
            ├── outputs.tf
            ├── dev.tfvars
            ├── prod.tfvars
            ├── psq.tfvars
            ├── backend-dev.hcl
            ├── backend-prod.hcl
            └── backend-psq.hcl
```

Commit and push the repository structure. The active workflow is supplied at the repository-root `.github/workflows/terraform.yml`; it already sets the Terraform working directory to `Chapter11Reuseability/04workspace/02workspacePipeline`. GitHub does not discover workflows stored in a nested project `.github` directory.

## 4. Create the remote state Storage Account yourself

Create a dedicated Resource Group and Storage Account for Terraform state. Keep this state Storage Account separate from the application Storage Accounts created by Terraform.

Example Azure CLI commands (change names to globally unique values):

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID>"

az group create \
  --name rg-tfstate-panama \
  --location centralindia

az storage account create \
  --name "<UNIQUE_STATE_STORAGE_ACCOUNT>" \
  --resource-group rg-tfstate-panama \
  --location centralindia \
  --sku Standard_LRS \
  --kind StorageV2 \
  --min-tls-version TLS1_2 \
  --allow-blob-public-access false \
  --https-only true
```

Create the three private containers:

```bash
az storage container create --name dev  --account-name "<UNIQUE_STATE_STORAGE_ACCOUNT>" --auth-mode login
az storage container create --name prod --account-name "<UNIQUE_STATE_STORAGE_ACCOUNT>" --auth-mode login
az storage container create --name psq  --account-name "<UNIQUE_STATE_STORAGE_ACCOUNT>" --auth-mode login
```

Verify:

```bash
az storage container list \
  --account-name "<UNIQUE_STATE_STORAGE_ACCOUNT>" \
  --auth-mode login \
  --output table
```

Update `storage_account_name` in all three `backend-*.hcl` files. Do not put a storage account key in Git.

### State storage permissions

The GitHub Actions identity needs the `Storage Blob Data Contributor` role on the state Storage Account (or, preferably, only on the three state containers). Assign it to the service principal / managed identity represented by the GitHub OIDC app registration.

Example account-scope assignment:

```bash
STATE_ID=$(az storage account show \
  --name "<UNIQUE_STATE_STORAGE_ACCOUNT>" \
  --resource-group rg-tfstate-panama \
  --query id -o tsv)

az role assignment create \
  --assignee "<AZURE_CLIENT_ID>" \
  --role "Storage Blob Data Contributor" \
  --scope "$STATE_ID"
```

The identity also needs permission to create and manage the Azure application resources in the target subscription/resource groups. For a teaching subscription, a subscription-level `Contributor` assignment is straightforward; in production, scope permissions to the required resource groups and required role-assignment permissions.

The Terraform configuration creates a role assignment for the Web App managed identity. The GitHub identity therefore also needs `Microsoft.Authorization/roleAssignments/write` at the relevant scope (commonly provided by `Owner` or `Role Based Access Control Administrator` plus the required resource permissions). Do not grant broad permissions in production without reviewing the security model.

## 5. Configure GitHub OIDC authentication

OIDC lets GitHub Actions authenticate to Azure without storing a client secret.

### Step A — Create or select an app registration / service principal

You need these values:

- Azure Client ID
- Azure Tenant ID
- Azure Subscription ID

The Client ID is the application (client) ID of the Entra application used for federated credentials.

### Step B — Add a federated credential

In Microsoft Entra admin center:

1. Open **App registrations** and select the application.
2. Open **Certificates & secrets**.
3. Select **Federated credentials**.
4. Add a GitHub Actions credential.
5. Select your organization/user, repository, and the appropriate subject.
6. For this workflow, create credentials matching the GitHub Environments `dev`, `prod`, and `psq`, or use a branch-based subject if you choose not to use GitHub Environments.

Example environment subject values:

```text
repo:YOUR_GITHUB_OWNER/YOUR_REPOSITORY:environment:dev
repo:YOUR_GITHUB_OWNER/YOUR_REPOSITORY:environment:prod
repo:YOUR_GITHUB_OWNER/YOUR_REPOSITORY:environment:psq
```

Issuer:

```text
https://token.actions.githubusercontent.com
```

Audience:

```text
api://AzureADTokenExchange
```

The subject must match the GitHub Environment name exactly.

### Step C — Add GitHub repository/environment secrets

In GitHub, open **Settings → Secrets and variables → Actions**.

Create these secrets. For stronger separation, configure them on each GitHub Environment (`dev`, `prod`, `psq`) rather than only at repository level.

| Secret | Value |
|---|---|
| `AZURE_CLIENT_ID` | Entra application client ID |
| `AZURE_TENANT_ID` | Entra tenant ID |
| `AZURE_SUBSCRIPTION_ID` | Azure subscription ID |

No client secret is required.

### Step D — Create GitHub Environments

Go to **Settings → Environments** and create:

- `dev`
- `prod`
- `psq`

For `prod`, enable required reviewers / deployment protection rules if available in your GitHub plan. The workflow declares `environment: ${{ inputs.environment }}`, so the selected GitHub Environment is used for the run.

## 6. Configure project files

### Backend configuration

Edit each file with the same Storage Account name:

`backend-dev.hcl`
```hcl
storage_account_name = "yourstateaccount"
container_name       = "dev"
key                  = "terraform.tfstate"
```

`backend-prod.hcl` uses `container_name = "prod"`.

`backend-psq.hcl` uses `container_name = "psq"`.

### Environment variables

Update the subscription ID in each `.tfvars` file, or remove the `subscription_id` line and rely on the `AZURE_SUBSCRIPTION_ID` GitHub secret. The workflow also exports `TF_VAR_subscription_id`.

Review the region and B1 SKU values before deploying.

## 7. Run the GitHub Actions workflow

1. Push the project to GitHub.
2. Open the repository's **Actions** tab.
3. Select **Terraform Azure - DEV / PROD / PSQ**.
4. Click **Run workflow**.
5. Choose an environment: `dev`, `prod`, or `psq`.
6. Choose an action:
   - `plan` — runs init, validate and plan, then uploads a plan artifact.
   - `apply` — creates/updates resources using the saved plan from the same run.
   - `destroy` — creates a destroy plan and executes it.
7. Run the workflow.

**Recommended teaching sequence:** run `dev + plan`, inspect the logs and artifact, then run `dev + apply`. Repeat for `psq`. Only deploy `prod` after configuring approval protection.

The plan artifact is useful for reviewing a plan. In this demo, the `apply` operation creates and applies its plan in the same workflow run, so it does not depend on a previous workflow's artifact.

## 8. What happens inside the YAML?

| Step | Purpose |
|---|---|
| `workflow_dispatch` | Adds manual environment/action inputs |
| `permissions: id-token: write` | Allows GitHub to request an OIDC token |
| `azure/login@v2` | Exchanges GitHub OIDC identity for Azure access |
| `hashicorp/setup-terraform` | Installs Terraform CLI |
| Select environment files | Maps environment to its `.tfvars` and backend `.hcl` |
| `terraform init` | Connects to the selected state container |
| `terraform validate` | Checks configuration syntax and consistency |
| `terraform plan` | Shows intended Azure changes |
| `terraform apply` | Provisions resources |
| `terraform destroy` | Removes resources for the selected environment |

## 9. Deploy the Flask application

After Terraform apply completes, deploy the app code to the created Web App.

Install Azure CLI and authenticate with an account that can deploy to the Web App. From this project directory:

```bash
az login
az webapp deploy \
  --resource-group "<RESOURCE_GROUP_OUTPUT>" \
  --name "<WEB_APP_NAME_OUTPUT>" \
  --src-path app.zip \
  --type zip
```

Create the deployment ZIP from inside the `app` directory:

```bash
cd app
zip -r ../app.zip .
cd ..
```

Open the `web_app_url` Terraform output. Submit a note in the UI and verify the JSON blob in the application's `appdata` container.

> The workflow provisions infrastructure. This teaching version keeps application deployment as a separate manual Azure CLI step so that the Terraform pipeline remains focused on infrastructure state and lifecycle. You can extend the workflow with a deployment job after apply.

## 10. Understand the state files

After each environment's first successful apply, open the state Storage Account in Azure Portal → **Data storage → Containers**.

You should see:

```text
dev/
  terraform.tfstate

prod/
  terraform.tfstate

psq/
  terraform.tfstate
```

Each container stores only that environment's state. The same blob key name is safe because each key is in a different container.

Azure Blob Storage's Terraform backend supports state locking and consistency checks. Do not manually edit or delete a state blob while Terraform is using it.

## 11. Local testing commands

For DEV:

```bash
terraform init -reconfigure -backend-config=backend-dev.hcl
terraform validate
terraform plan -var-file=dev.tfvars
```

For PROD:

```bash
terraform init -reconfigure -backend-config=backend-prod.hcl
terraform plan -var-file=prod.tfvars
```

For PSQ:

```bash
terraform init -reconfigure -backend-config=backend-psq.hcl
terraform plan -var-file=psq.tfvars
```

When changing backend configuration, use `-reconfigure` to initialize against the selected backend. Be careful: do not point an environment at another environment's container.

## 12. Cost and cleanup

The Basic B1 App Service Plan is a billable tier. Every environment creates its own App Service Plan, Web App and Storage Account. Deploy only the environment you need for the lesson, and destroy it afterward.

The remote state Storage Account is separate and is not destroyed by this Terraform project. Keep it until all environment state files are no longer needed.

To destroy an environment, run the workflow with that environment and `destroy`. Do not delete its state container as part of cleanup.

## 13. Troubleshooting

### A. `AuthorizationPermissionMismatch` or state backend authorization errors

- Confirm the GitHub OIDC identity has `Storage Blob Data Contributor` on the state account/container.
- Confirm the Storage Account firewall/network rules allow the GitHub-hosted runner, or use a self-hosted runner with private network access.
- Allow time for RBAC propagation.

### B. `AADSTS...` / federated credential failure

- Check Client ID, Tenant ID and Subscription ID.
- Check issuer and audience.
- The federated credential subject must exactly match the repository and GitHub Environment name.
- Confirm `permissions: id-token: write` is present.

### C. `terraform init` cannot find the container

- Create `dev`, `prod`, and `psq` containers before running the workflow.
- Check the Storage Account name in the selected backend HCL file.
- Check spelling and subscription/tenant.

### D. Role assignment fails

The GitHub identity needs permission to create Azure role assignments. `Contributor` alone does not grant role-assignment write permission. Grant a narrowly scoped role that includes the required authorization action.

### E. Web App cannot write to Blob Storage

- Confirm the Web App system-assigned identity is enabled.
- Confirm `Storage Blob Data Contributor` is assigned at the Storage Account scope.
- Allow RBAC propagation after the role assignment.
- Check App Service logs and application settings.
- The application uses `DefaultAzureCredential`; it should obtain a token from the App Service managed identity when running in Azure.

## 14. Security notes for real projects

- Use OIDC instead of a long-lived Azure client secret.
- Protect PROD with GitHub Environment approvals.
- Restrict Azure role assignments to the narrowest practical scope.
- Enable Storage Account soft delete/versioning and appropriate retention for state recovery.
- Restrict public network access to the state Storage Account where your runner architecture permits it.
- Never commit state files, plan files, credentials, or storage account keys.
- Terraform state can contain sensitive values. Treat access to the state containers as privileged.
- GitHub Actions workflow files should be reviewed like application code.

## 15. Official references

- Terraform AzureRM backend: https://developer.hashicorp.com/terraform/language/backend/azurerm
- Azure Login GitHub Action: https://github.com/Azure/login
- GitHub Actions OIDC with Azure: https://learn.microsoft.com/azure/developer/github/connect-from-azure-openid-connect
- Terraform setup action: https://github.com/hashicorp/setup-terraform
- Azure Blob Storage authorization with Microsoft Entra ID: https://learn.microsoft.com/azure/storage/blobs/authorize-access-azure-active-directory
