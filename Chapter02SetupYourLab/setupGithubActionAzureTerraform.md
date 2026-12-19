# Run Terraform with GitHub Actions (Public Repository + Azure)

This lab explains how to connect a **public GitHub repository** to Microsoft Azure and run Terraform automatically using **GitHub Actions**.

The example deploys one Azure Resource Group. You can later replace the sample Terraform code with a Virtual Network, Storage Account, Virtual Machine, or your own infrastructure.

> **Security first:** Because this repository is public, never put passwords, client secrets, storage keys, Terraform state files, or other credentials in the repository. This guide uses **OpenID Connect (OIDC)** so GitHub Actions can authenticate to Azure without a long-lived client secret.

---

## 1. What we are building

```text
Developer
   |
   | Push Terraform code / manually start workflow
   v
Public GitHub Repository
   |
   | .github/workflows/terraform.yml
   v
GitHub Actions (Ubuntu runner)
   |
   | 1. Checkout code
   | 2. Install Terraform
   | 3. Request GitHub OIDC token
   v
Microsoft Entra ID
   |
   | Federated identity credential trusts this repo/branch
   | No client secret is exchanged or stored
   v
Azure access token
   |
   v
Terraform AzureRM Provider
   |
   +--------------------------+
   |                          |
   v                          v
Azure Resource Manager     Azure Storage Account
Create/update resources    Store Terraform state
```

### What is GitHub Actions?

GitHub Actions is GitHub's automation and CI/CD service. It runs jobs when an event occurs, such as a push or a manually started workflow.

A workflow is a YAML file stored in:

```text
.github/workflows/
```

### What is OIDC?

OpenID Connect allows GitHub Actions to prove its identity to Azure. Azure checks whether the token came from the repository and branch that you trust. If the identity matches, Azure issues a short-lived access token.

This avoids storing an Azure client secret in GitHub.

---

## 2. Prerequisites

You need:

- A GitHub account.
- A **public** GitHub repository where you have permission to push changes and configure Actions.
- An Azure subscription.
- Permission in Microsoft Entra ID to create an app registration/service principal and federated credential, or an administrator who can do it for you.
- Permission to assign Azure RBAC roles.
- Git installed on your computer.
- Terraform installed locally (optional, but useful for testing before pushing).

Official pages:

- [GitHub](https://github.com/)
- [Azure portal](https://portal.azure.com/)
- [GitHub Actions documentation](https://docs.github.com/en/actions)
- [Terraform installation](https://developer.hashicorp.com/terraform/install)

---

## 3. Create a public GitHub repository

1. Sign in to [GitHub](https://github.com/).
2. Select the **+** menu and choose **New repository**.
3. Enter a repository name, for example:

```text
terraform-github-actions-azure
```

4. Add a description:

```text
Deploy Azure infrastructure using Terraform and GitHub Actions.
```

5. Select **Public**.
6. Select **Add a README file** if you want GitHub to initialize the repository.
7. Select **Create repository**.

Your repository URL will look like:

```text
https://github.com/<GITHUB_USERNAME>/terraform-github-actions-azure
```

Replace `<GITHUB_USERNAME>` with your GitHub username.

### Important: Public does not mean trusted

Anyone can view and download code in a public repository. Only people with suitable repository permissions should be able to change the trusted deployment branch or start privileged deployment workflows.

Do not give an untrusted pull request access to Azure credentials or an OIDC token.

---

## 4. Create the Azure identity for GitHub Actions

We will create an application registration in Microsoft Entra ID. Its service principal will represent the GitHub Actions workflow in Azure.

### Step 4.1: Open Microsoft Entra ID

1. Open the [Azure portal](https://portal.azure.com/).
2. Search for **Microsoft Entra ID**.
3. Open **Overview**.
4. Copy the **Tenant ID**.

### Step 4.2: Create an app registration

1. In Microsoft Entra ID, select **App registrations**.
2. Select **New registration**.
3. Name it:

```text
github-terraform-deployer
```

4. For a typical single-tenant Azure subscription, select **Accounts in this organizational directory only**.
5. Select **Register**.
6. On the Overview page, copy the **Application (client) ID**.

The app registration creates an enterprise application/service principal in the tenant. If the service principal is not visible yet, refresh the Enterprise applications list.

### Step 4.3: Find the subscription ID

1. In the Azure portal, search for **Subscriptions**.
2. Open the subscription you want Terraform to use.
3. Copy the **Subscription ID**.

Keep these three values available:

| Value | Where it comes from |
|---|---|
| Tenant ID | Microsoft Entra ID → Overview |
| Client ID | App registration → Overview |
| Subscription ID | Azure portal → Subscriptions |

These identifiers are not passwords, but keep them in GitHub Actions secrets/variables rather than hardcoding them in the workflow.

---

## 5. Give the Azure identity permissions

The service principal needs permission to create the resources managed by Terraform.

### Step 5.1: Assign Contributor

For this introductory lab:

1. Open the target **Subscription** in Azure.
2. Select **Access control (IAM)**.
3. Select **Add → Add role assignment**.
4. Select **Contributor**.
5. Select **Next**.
6. Under members, choose **User, group, or service principal**.
7. Select **Select members**.
8. Search for `github-terraform-deployer`.
9. Select it and confirm.
10. Select **Review + assign**.

Contributor at subscription scope is broad: it allows the identity to manage most resources in that subscription. It does not grant permission to assign Azure RBAC roles. For production, use a narrower scope, such as a dedicated resource group, and grant only the permissions needed.

If you use a dedicated resource group for the lab, create that group first and assign Contributor at that resource-group scope instead.

---

## 6. Configure the GitHub OIDC federated credential in Azure

This step tells Azure:

> Trust an OIDC token only when it comes from my specified GitHub repository and deployment branch.

### Step 6.1: Identify the GitHub subject (`sub`) value

For a repository created **after July 15, 2026**, GitHub's default OIDC subject includes immutable owner and repository IDs. Its branch subject has this format:

```text
repo:<OWNER>@<OWNER_ID>/<REPOSITORY>@<REPOSITORY_ID>:ref:refs/heads/main
```

For example (illustrative values only):

```text
repo:octo-user@1234567/terraform-github-actions-azure@7654321:ref:refs/heads/main
```

Do not copy the example IDs. Use your own repository's actual values.

You can retrieve the owner ID and repository ID with GitHub CLI:

```bash
gh api repos/<OWNER>/<REPOSITORY> --jq '"repo:\(.owner.login)@\(.owner.id)/\(.name)@\(.id):ref:refs/heads/main"'
```

Replace `<OWNER>` and `<REPOSITORY>`. The GitHub CLI must be installed and authenticated (`gh auth login`).

For repositories created before July 15, 2026 that have not opted into immutable subject claims, the older subject format is:

```text
repo:<OWNER>/<REPOSITORY>:ref:refs/heads/main
```

**Use the subject format actually issued by your repository.** If the subject does not match exactly, Azure authentication will fail.

### Step 6.2: Add a federated credential

1. Open **Microsoft Entra ID → App registrations**.
2. Open `github-terraform-deployer`.
3. Select **Certificates & secrets**.
4. Open the **Federated credentials** tab.
5. Select **Add credential**.
6. Choose the GitHub Actions deployment scenario if the portal offers it. Otherwise, create a custom credential.
7. Enter the following:

| Field | Value |
|---|---|
| Issuer | `https://token.actions.githubusercontent.com` |
| Subject identifier | Exact subject from Step 6.1 |
| Audience | `api://AzureADTokenExchange` |
| Name | `github-main-branch` |

8. Save the credential.

The subject must match the repository and branch that will run the deployment. This example trusts only the `main` branch.

If you use a GitHub Environment instead of a branch-based subject, the subject format is different. Configure the Azure federated credential to match that environment subject exactly.

---

## 7. Create an Azure Storage Account for Terraform state

Terraform state records which real Azure resources are managed by Terraform. GitHub-hosted runners are temporary, so do not rely on local state inside a runner. Store state in an Azure Storage Account.

Create the backend **once**, before running the workflow:

1. In the Azure portal, create a resource group, for example:

```text
rg-terraform-state
```

2. Create a Storage Account in that resource group. Example name:

```text
sttfstate<unique-number>
```

Storage Account names must be globally unique, lowercase, and 3–24 characters long. Use a unique name of your own.
3. Use a standard General Purpose v2 Storage Account for this lab.
4. Open the Storage Account.
5. Go to **Data storage → Containers**.
6. Create a private container named:

```text
tfstate
```

7. Keep public blob access disabled.

### Step 7.1: Grant access to the state container

The GitHub service principal needs data-plane access to read/write the state blob.

1. Open the Storage Account.
2. Select **Access control (IAM)**.
3. Add the **Storage Blob Data Contributor** role to `github-terraform-deployer`.
4. For least privilege, assign it at the `tfstate` container scope if your access-management process supports that scope. Otherwise, assign it at the Storage Account scope.

This role is separate from the Contributor role used to create infrastructure.

### Step 7.2: Record the backend details

You will need:

- State resource group name
- Storage Account name
- Container name (`tfstate`)
- State key (for example, `terraform.tfstate`)

Do not store a Storage Account access key in the public repository. This lab uses Microsoft Entra ID and OIDC to access the state.

---

## 8. Add GitHub Actions secrets and variables

Open your GitHub repository:

1. Select **Settings**.
2. Under **Security**, select **Secrets and variables → Actions**.
3. Under **Secrets**, select **New repository secret**.
4. Add the following secrets:

| Secret name | Value |
|---|---|
| `AZURE_CLIENT_ID` | App registration Client ID |
| `AZURE_TENANT_ID` | Microsoft Entra Tenant ID |
| `AZURE_SUBSCRIPTION_ID` | Azure Subscription ID |

These are identifiers, not client secrets. OIDC means you do **not** create or store an Azure client secret for this workflow.

### Add repository variables

In the same **Secrets and variables → Actions** page, open the **Variables** tab and add:

| Variable name | Example value |
|---|---|
| `TFSTATE_RESOURCE_GROUP` | `rg-terraform-state` |
| `TFSTATE_STORAGE_ACCOUNT` | Your Storage Account name |
| `TFSTATE_CONTAINER` | `tfstate` |
| `TFSTATE_KEY` | `terraform.tfstate` |

Use your actual values. Variables are configuration, not secrets. Do not put credentials in variables.

---

## 9. Create the Terraform project files

In your local project folder, create this structure:

```text
terraform-github-actions-azure/
│
├── .github/
│   └── workflows/
│       └── terraform.yml
│
├── main.tf
├── .gitignore
└── README.md
```

### Step 9.1: Create `main.tf`

This example creates one Resource Group in Central India.

```hcl
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  backend "azurerm" {
    use_oidc         = true
    use_azuread_auth = true
  }
}

provider "azurerm" {
  features {}
}

resource "azurerm_resource_group" "demo" {
  name     = "rg-github-actions-demo"
  location = "Central India"

  tags = {
    Environment = "Learning"
    ManagedBy   = "GitHub-Actions-Terraform"
  }
}
```

The provider and backend use the OIDC environment variables supplied by the workflow. The backend location details are supplied to `terraform init` as backend configuration.

### Step 9.2: Create `.gitignore`

```gitignore
.terraform/
*.tfstate
*.tfstate.*
*.tfplan
crash.log
crash.*.log
```

Do not ignore `.terraform.lock.hcl`. Commit it so that local runs and GitHub Actions use the same selected provider versions.

---

## 10. Create the GitHub Actions workflow

Create this file:

```text
.github/workflows/terraform.yml
```

Add the following YAML:

```yaml
name: Terraform Azure Deployment

on:
  workflow_dispatch:
    inputs:
      action:
        description: "Choose what Terraform should do"
        required: true
        type: choice
        options:
          - plan
          - apply
          - destroy
        default: plan

permissions:
  contents: read
  id-token: write

concurrency:
  group: terraform-azure-main
  cancel-in-progress: false

jobs:
  terraform:
    name: Terraform
    runs-on: ubuntu-latest

    # Only allow this deployment workflow to run from main.
    if: github.ref == 'refs/heads/main'

    env:
      ARM_USE_OIDC: "true"
      ARM_USE_AZUREAD: "true"
      ARM_CLIENT_ID: ${{ secrets.AZURE_CLIENT_ID }}
      ARM_TENANT_ID: ${{ secrets.AZURE_TENANT_ID }}
      ARM_SUBSCRIPTION_ID: ${{ secrets.AZURE_SUBSCRIPTION_ID }}

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Setup Terraform
        uses: hashicorp/setup-terraform@v3
        with:
          terraform_version: 1.13.5

      - name: Azure Login using OIDC
        uses: azure/login@v3
        with:
          client-id: ${{ secrets.AZURE_CLIENT_ID }}
          tenant-id: ${{ secrets.AZURE_TENANT_ID }}
          subscription-id: ${{ secrets.AZURE_SUBSCRIPTION_ID }}

      - name: Terraform Format
        run: terraform fmt -check -recursive

      - name: Terraform Init
        run: |
          terraform init \
            -backend-config="resource_group_name=${{ vars.TFSTATE_RESOURCE_GROUP }}" \
            -backend-config="storage_account_name=${{ vars.TFSTATE_STORAGE_ACCOUNT }}" \
            -backend-config="container_name=${{ vars.TFSTATE_CONTAINER }}" \
            -backend-config="key=${{ vars.TFSTATE_KEY }}"

      - name: Terraform Validate
        run: terraform validate

      - name: Terraform Plan
        if: inputs.action == 'plan' || inputs.action == 'apply'
        run: terraform plan -out=tfplan

      - name: Terraform Apply
        if: inputs.action == 'apply'
        run: terraform apply -auto-approve tfplan

      - name: Terraform Destroy
        if: inputs.action == 'destroy'
        run: terraform destroy -auto-approve
```

### Understand the workflow

| Step | What it does |
|---|---|
| `workflow_dispatch` | Allows you to start the workflow manually from GitHub. |
| `permissions` | Allows the job to read the repository and request an OIDC token. |
| `actions/checkout` | Downloads your repository code to the runner. |
| `setup-terraform` | Installs the Terraform CLI. |
| `azure/login` | Authenticates to Azure using GitHub OIDC. |
| `terraform fmt` | Checks Terraform formatting. |
| `terraform init` | Downloads providers and connects to the remote state backend. |
| `terraform validate` | Checks Terraform configuration syntax and structure. |
| `terraform plan` | Shows the proposed infrastructure changes. |
| `terraform apply` | Applies the saved plan. |
| `terraform destroy` | Removes resources managed by this Terraform state. |

The `destroy` option is included only for this learning lab. Use it carefully.

> **Action version note:** The workflow uses major-version tags for readability. For production, pin third-party actions to reviewed full commit SHAs and update them through a controlled process.

---

## 11. Push the project to GitHub

From your local project folder, run:

```bash
git init
git add .
git commit -m "Add Terraform GitHub Actions Azure workflow"
git branch -M main
git remote add origin https://github.com/<GITHUB_USERNAME>/terraform-github-actions-azure.git
git push -u origin main
```

Replace `<GITHUB_USERNAME>` with your username.

If you created the GitHub repository with a README, GitHub may already have an initial commit. In that case, first pull the remote branch and resolve any merge instructions Git prints, or create the repository without initializing files.

After pushing, open your repository on GitHub and verify that you can see:

```text
.github/workflows/terraform.yml
main.tf
.gitignore
README.md
```

---

## 12. Run the GitHub Actions workflow

1. Open your GitHub repository.
2. Select the **Actions** tab.
3. Select **Terraform Azure Deployment**.
4. Select **Run workflow**.
5. Select branch `main`.
6. Choose the action:
   - `plan` – show the proposed changes only.
   - `apply` – create or update resources.
   - `destroy` – delete resources managed by this Terraform state.
7. Select **Run workflow**.
8. Open the running job to view each step and its logs.

### Recommended first run

1. Choose `plan`.
2. Confirm that Terraform proposes one Resource Group.
3. Run the workflow again and choose `apply`.
4. Open the Azure portal → Resource Groups.
5. Refresh and verify `rg-github-actions-demo`.

### Test an update

Change a tag in `main.tf`, commit and push the change to `main`. Run the workflow again with `plan`. Terraform should show the proposed tag update. Choose `apply` to apply it.

### Clean up

When finished, run the workflow with `destroy` and verify the Resource Group is gone.

The Azure Storage Account and `tfstate` container are intentionally separate from this Terraform demo. They are the backend used to store state. Delete them separately only after you no longer need the state or any other Terraform project using it.

---

## 13. Important security settings for a public repository

Use these safeguards:

1. **Keep deployment restricted to `main`.** Protect the branch and require review before changes are merged.
2. **Do not run privileged Terraform apply on `pull_request` events.** Forked pull requests are untrusted input.
3. **Never use `pull_request_target` to check out and run untrusted pull request code with secrets or OIDC permissions.**
4. Keep `id-token: write` limited to the deployment job/workflow that needs it.
5. Use OIDC rather than an Azure client secret.
6. Use a dedicated service principal or managed identity with least-privilege RBAC.
7. Keep Terraform state in a private Azure Storage container. State can contain sensitive infrastructure details.
8. Do not upload state files or plan files as public workflow artifacts.
9. Review the plan before applying changes.
10. Consider a GitHub Environment with required reviewers for production deployments. If you use an environment, update the Azure federated credential subject to match the environment-based subject rather than the branch-based subject in this example.
11. Pin actions to full commit SHAs for production use.
12. Do not expose deployment workflows to arbitrary branches or untrusted workflow dispatch inputs.

A public repository can safely contain Terraform source code and workflow YAML when credentials and state are kept out of the repository and the Azure trust relationship is tightly scoped.

---

## 14. Common errors and troubleshooting

| Error | Possible reason | What to check |
|---|---|---|
| `AADSTS70021` / no matching federated identity record | Federated credential subject does not match | Check issuer, audience, exact subject, branch, and immutable IDs if applicable. |
| `Login failed` in Azure Login | OIDC trust or identity values are wrong | Check the three GitHub secrets and Azure federated credential. |
| `AuthorizationFailed` | Service principal lacks Azure RBAC permission | Check Contributor or narrower required role at the correct scope. |
| `403` while accessing Terraform state | Missing Storage Blob Data Contributor | Assign the role to the identity at the state container or storage account scope. |
| `terraform init` cannot access backend | Backend name/configuration or RBAC issue | Check storage account, container, state key, tenant, client ID and backend role. |
| `terraform fmt -check` fails | Files are not formatted | Run `terraform fmt -recursive` locally, commit and push. |
| Subscription ID missing | AzureRM provider configuration is incomplete | Check `ARM_SUBSCRIPTION_ID` and GitHub secret spelling. |
| Workflow does not appear under Actions | Workflow file path or YAML issue | Confirm `.github/workflows/terraform.yml` exists on the default branch. |
| Workflow cannot run from a branch | The job is restricted to `main` | Select `main` when starting the workflow. |

---

## 15. Final checklist

- [ ] Public GitHub repository created.
- [ ] Azure app registration/service principal created.
- [ ] Correct Tenant ID, Client ID and Subscription ID collected.
- [ ] Azure Contributor (or least-privileged alternative) role assigned.
- [ ] GitHub OIDC federated credential created with the exact subject.
- [ ] Azure Storage Account and private `tfstate` container created.
- [ ] Storage Blob Data Contributor assigned to the Terraform identity.
- [ ] GitHub Actions secrets created.
- [ ] GitHub repository variables created for backend configuration.
- [ ] `main.tf` created.
- [ ] `.github/workflows/terraform.yml` created.
- [ ] Files pushed to `main`.
- [ ] `plan` completed successfully.
- [ ] `apply` completed successfully.
- [ ] Resource Group verified in Azure.
- [ ] `destroy` completed after the lab, if cleanup is intended.

---

## 16. Official documentation

- [GitHub Actions overview](https://docs.github.com/en/actions)
- [GitHub Actions workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax)
- [GitHub OIDC with Azure](https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-azure)
- [GitHub OIDC reference and subject claims](https://docs.github.com/en/actions/reference/security/oidc)
- [Microsoft: Authenticate to Azure from GitHub Actions using OIDC](https://learn.microsoft.com/azure/developer/github/connect-from-azure-openid-connect)
- [Azure Login action](https://github.com/marketplace/actions/azure-login)
- [Terraform AzureRM provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Terraform Azure Storage backend](https://developer.hashicorp.com/terraform/language/backend/azurerm)
- [GitHub Actions secrets](https://docs.github.com/en/actions/how-tos/write-workflows/choose-what-workflows-do/use-secrets)
