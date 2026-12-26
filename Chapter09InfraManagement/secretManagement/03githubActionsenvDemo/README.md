# GitHub Actions + Terraform + Azure VM + Azure Storage Remote State

**Repository folder:** `Panama-Terraform-Learning/Chapter09InfraManagement/secretManagement/03githubActionsenvDemo`

This demo provisions an Ubuntu Azure VM with password authentication. The VM password is supplied at workflow runtime from a **GitHub Actions Secret**, mapped to Terraform using `TF_VAR_admin_password`. Non-sensitive configuration is stored in GitHub **Variables**. Terraform state is stored in an Azure Storage Account that you create manually.

> Important terminology: GitHub Variables are for non-sensitive configuration. A VM administrator password is a credential and must be stored as a GitHub Actions **Secret**, not a plain GitHub Variable. The workflow below uses `secrets.VM_ADMIN_PASSWORD`.

## What gets created

- Resource Group
- VNet and subnet
- Network Security Group allowing SSH only from the configured CIDR
- Standard static public IP
- NIC
- Ubuntu 22.04 LTS Gen2 VM, default size `Standard_B2s`
- Azure Storage backend for Terraform state (created manually, not by this Terraform code)

The VM has password authentication enabled for this teaching demo. For production, prefer SSH keys or Azure Bastion and avoid exposing SSH directly.

## 1. Create Azure Storage Account manually

Run these commands locally or in Azure Cloud Shell. Choose a globally unique storage account name (3–24 lowercase letters/numbers).

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID>"

az group create \
  --name "rg-tfstate-gha-demo" \
  --location "Central India"

az storage account create \
  --name "<UNIQUE_STORAGE_ACCOUNT_NAME>" \
  --resource-group "rg-tfstate-gha-demo" \
  --location "Central India" \
  --sku Standard_LRS \
  --kind StorageV2 \
  --https-only true \
  --min-tls-version TLS1_2 \
  --allow-blob-public-access false

az storage container create \
  --name "tfstate" \
  --account-name "<UNIQUE_STORAGE_ACCOUNT_NAME>" \
  --auth-mode login
```

### Grant the GitHub workflow identity access to the state container

After creating the federated identity in step 2, assign `Storage Blob Data Contributor` to its service principal at the storage account scope:

```bash
STORAGE_ID=$(az storage account show \
  --name "<UNIQUE_STORAGE_ACCOUNT_NAME>" \
  --resource-group "rg-tfstate-gha-demo" \
  --query id -o tsv)

az role assignment create \
  --assignee "<AZURE_CLIENT_ID>" \
  --role "Storage Blob Data Contributor" \
  --scope "$STORAGE_ID"
```

The role assignment may take several minutes to propagate. Terraform backend uses Microsoft Entra ID data-plane authentication (`use_azuread_auth=true`); do not put storage account keys in GitHub.

## 2. Configure Azure authentication with GitHub OIDC

OIDC avoids keeping a long-lived Azure client secret in GitHub.

### 2.1 Create an app registration and service principal

```bash
az ad app create --display-name "github-actions-terraform-demo"

APP_ID=$(az ad app list \
  --display-name "github-actions-terraform-demo" \
  --query "[0].appId" -o tsv)

az ad sp create --id "$APP_ID"

TENANT_ID=$(az account show --query tenantId -o tsv)
SUBSCRIPTION_ID=$(az account show --query id -o tsv)

echo "Client ID: $APP_ID"
echo "Tenant ID: $TENANT_ID"
echo "Subscription ID: $SUBSCRIPTION_ID"
```

### 2.2 Grant Azure permissions

For a simple classroom lab, grant Contributor at the target subscription. This is broad permission; in production scope it to the workload resource group and use a separately scoped role for the state storage account.

```bash
SUB_SCOPE=$(az account show --query id -o tsv)

az role assignment create \
  --assignee "$APP_ID" \
  --role "Contributor" \
  --scope "$SUB_SCOPE"
```

If you scope Contributor to a pre-created workload resource group instead, create that resource group manually first. The workflow identity then cannot create arbitrary resource groups outside that scope.

### 2.3 Add federated credentials

In Azure Portal:
1. Open **Microsoft Entra ID** → **App registrations**.
2. Select `github-actions-terraform-demo`.
3. Open **Certificates & secrets** → **Federated credentials** → **Add credential**.
4. Choose **GitHub Actions deploying Azure resources**.
5. Enter your GitHub organization/user, repository, and entity type **Branch**.
6. Branch name: `main`.
7. Name it `github-main-branch`.
8. Save.

The subject must match the repository and branch exactly, for example:
`repo:YOUR_GITHUB_OWNER/YOUR_REPOSITORY:ref:refs/heads/main`

For `workflow_dispatch` launched from `main`, this branch subject is also used. If you later run from a GitHub Environment or another branch, add a matching federated credential for that subject.

## 3. Add GitHub repository Variables and Secret

Open GitHub repository → **Settings** → **Secrets and variables** → **Actions**.

### Repository Variables

Create these variables:

| Variable | Example value |
|---|---|
| `AZURE_CLIENT_ID` | App registration Application (client) ID |
| `AZURE_TENANT_ID` | Microsoft Entra tenant ID |
| `AZURE_SUBSCRIPTION_ID` | Azure subscription ID |
| `TFSTATE_RESOURCE_GROUP` | `rg-tfstate-gha-demo` |
| `TFSTATE_STORAGE_ACCOUNT` | Your unique storage account name |
| `TFSTATE_CONTAINER` | `tfstate` |
| `TFSTATE_KEY` | `03githubActionsenvDemo.tfstate` |
| `TF_RESOURCE_GROUP` | `rg-gha-vm-demo` |
| `AZURE_LOCATION` | `Central India` |
| `VM_NAME_PREFIX` | `ghavmdemo` |
| `VM_SIZE` | `Standard_B2s` |
| `VM_ADMIN_USERNAME` | `azureuser` |
| `SSH_ALLOWED_CIDR` | Your public IPv4 address followed by `/32` |

Find your public IP from a trusted IP-check service, then set e.g. `198.51.100.25/32`. Do not use `0.0.0.0/0` for SSH.

### Repository Secret

Create this under **Secrets**:

| Secret | Value |
|---|---|
| `VM_ADMIN_PASSWORD` | A strong, unique demo password meeting Azure Linux VM password requirements |

Do not create `VM_ADMIN_PASSWORD` as a GitHub Variable. Do not put it in `terraform.tfvars`, YAML literals, or source control.

## 4. Place the code in the requested repository path

Copy this demo folder into:

```text
Panama-Terraform-Learning/
└── Chapter09InfraManagement/
    └── secretManagement/
        └── 03githubActionsenvDemo/
            ├── .github/
            │   └── workflows/
            │       └── terraform-azure-vm.yml
            ├── main.tf
            ├── variables.tf
            ├── terraform.tfvars.example
            └── .gitignore
```

The workflow's `working-directory` is set to this exact repository path. The workflow file itself must be committed at the repository root under `.github/workflows/terraform-azure-vm.yml` for GitHub to discover it. Therefore, copy the YAML file to the repository-root `.github/workflows/` folder, while keeping the Terraform files in the requested subfolder.

**Important:** The `push.paths` filter in the sample workflow is relative to the repository root. It watches the requested project folder.

## 5. Understand how the password reaches Terraform

The workflow maps the GitHub Secret to an environment variable:

```yaml
env:
  TF_VAR_admin_password: ${{ secrets.VM_ADMIN_PASSWORD }}
```

Terraform automatically maps `TF_VAR_admin_password` to:

```hcl
variable "admin_password" {
  type      = string
  sensitive = true
}
```

No password is hardcoded in Terraform files or committed `.tfvars` files.

`sensitive = true` redacts normal Terraform CLI output. It does **not** encrypt the password in state or guarantee it is absent from plan data. The Azure Storage backend must therefore be protected with RBAC and secure storage configuration.

## 6. Run the pipeline

Commit and push the files to `main`. Or open GitHub → Actions → **Terraform Azure VM** → **Run workflow**.

Choose:
- `plan-apply` to plan and create/update the VM.
- `destroy` to remove the Terraform-managed workload.

The workflow uses OIDC to sign in to Azure, initializes the remote backend, validates, plans, applies, and prints only non-secret Terraform outputs.

Do not upload `tfplan`, state files, or `terraform show -json` output as public artifacts.

## 7. Verify in Azure

In Azure Portal:
1. Open Resource Groups.
2. Open `rg-gha-vm-demo`.
3. Verify the VM, VNet, subnet, NSG, NIC and Public IP.
4. Check the VM overview for its public IP.

SSH command:

```bash
ssh azureuser@<VM_PUBLIC_IP>
```

The NSG allows SSH only from `SSH_ALLOWED_CIDR`. Ensure the address is your current public IP.

## 8. Cleanup

Run the workflow manually with action `destroy`. Verify that the workload resource group and VM resources are removed.

The manually created state storage account and container are intentionally retained. Do not delete them until Terraform destroy has completed and you no longer need the state file.

## Teaching points

1. Why is the VM password a GitHub Secret, not a GitHub Variable?
2. What does `TF_VAR_admin_password` do?
3. Does `sensitive = true` encrypt Terraform state? No.
4. Why is Azure Storage created manually before `terraform init`?
5. Why does the GitHub identity need `Storage Blob Data Contributor`?
6. Why use OIDC instead of a long-lived service-principal client secret?
7. Why should SSH be restricted to a known CIDR?

## Important production notes

- Password-based SSH is included because this is the requested teaching demo. Prefer SSH keys, Bastion, or private access for production.
- `Standard_B2s` availability and pricing vary by region/subscription. Change `VM_SIZE` if unavailable.
- Public IP, VM, disks and storage can incur charges.
- The Terraform state contains the VM password because it is a resource argument. Protect state access and rotate the demo password after the lab.
- For a production setup, use least-privilege custom roles and scope resource permissions to the smallest possible scope.
