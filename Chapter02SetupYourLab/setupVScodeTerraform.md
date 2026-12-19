# Terraform + Visual Studio Code + Microsoft Azure Setup

A beginner-friendly, step-by-step lab to prepare Windows for Terraform development, configure Visual Studio Code, connect Terraform to Azure, and create a test Azure Resource Group.

> **Lab outcome:** By the end, you will be able to open a Terraform project in VS Code, initialize the Azure provider, review a plan, create an Azure Resource Group, and delete it safely.

---

## 1. What we are setting up

```text
Your Windows laptop
│
├── Terraform CLI
│
├── Visual Studio Code
│   ├── HashiCorp Terraform extension
│   └── Azure Terraform extension
│
└── Azure authentication
    └── Azure subscription
         │
         ▼
     Terraform AzureRM provider
         │
         ▼
     Azure Resource Manager API
         │
         ▼
     Azure Resource Group
```

Terraform is the command-line tool that reads your `.tf` files. The AzureRM provider is the plugin that allows Terraform to communicate with Azure.

## 2. Prerequisites

- Windows 10 or Windows 11 (the screenshots/paths in this lab are Windows-oriented).
- An Azure account with an active subscription.
- Permission to create resources in the target subscription or resource group.
- Internet access.
- A Microsoft account or work/school account that can sign in to Azure.

You do **not** need to create a new Azure account if you already have an active subscription. Check your subscription and available credits before creating resources.

Official links:

- [Terraform installation](https://developer.hashicorp.com/terraform/install)
- [Visual Studio Code download](https://code.visualstudio.com/)
- [Azure portal](https://portal.azure.com/)
- [Azure CLI installation](https://learn.microsoft.com/cli/azure/install-azure-cli-windows)

## 3. Install Terraform on Windows

### Step 1: Download Terraform

1. Open the official [Terraform installation page](https://developer.hashicorp.com/terraform/install).
2. Select Windows.
3. Download the package that matches your computer architecture (normally AMD64 for a typical 64-bit Windows laptop).
4. The download is a ZIP file.

### Step 2: Extract Terraform

1. Open your Downloads folder.
2. Right-click the Terraform ZIP file and select **Extract All**.
3. Create a folder named `C:\Terraform`.
4. Copy `terraform.exe` from the extracted folder into `C:\Terraform`.

Your folder should look like this:

```text
C:\
└── Terraform\
    └── terraform.exe
```

You do not need to run a traditional installer for this ZIP-based installation.

### Step 3: Add Terraform to PATH

PATH tells Windows where to find executable commands.

1. Open the Windows Start menu and search for **Edit the system environment variables**.
2. Open it and select **Environment Variables**.
3. Under **System variables**, select `Path` and click **Edit**.
4. Click **New** and add:

```text
C:\Terraform
```

5. Click **OK** on each open dialog.
6. Close existing terminals and open a new PowerShell or Command Prompt window.

Do not replace the existing PATH entries. Add a new entry.

### Step 4: Verify Terraform

Open a new terminal and run:

```powershell
terraform version
```

You should see the installed Terraform CLI version.

If Windows says that `terraform` is not recognized:

- Confirm that `C:\Terraform\terraform.exe` exists.
- Confirm that `C:\Terraform` (the folder, not the EXE file) is in PATH.
- Close and reopen the terminal.

---

## 4. Install Visual Studio Code

1. Open [https://code.visualstudio.com/](https://code.visualstudio.com/).
2. Download the Windows installer.
3. Run the installer.
4. Accept the licence and continue through the setup.
5. Keep the useful default options and complete the installation.
6. Open Visual Studio Code.

If VS Code is already installed, you can continue to the extension setup.

## 5. Install the Terraform extensions

In VS Code:

1. Select the **Extensions** icon on the left, or press `Ctrl + Shift + X`.
2. Search for **HashiCorp Terraform**.
3. Install the extension published by **HashiCorp**.
4. Search for **Azure Terraform**.
5. Install the Azure Terraform extension if you want the Azure-specific authoring helpers shown in this lesson.

The HashiCorp Terraform extension provides Terraform language support, syntax highlighting, formatting and editor assistance. Extensions help you write code; they do not replace the Terraform CLI and do not themselves authenticate you to Azure.

## 6. Create and open a Terraform project

Create a working folder. For example:

```powershell
mkdir C:\Terraform\Azure-RG-Demo
```

In VS Code:

1. Select **File → Open Folder**.
2. Open `C:\Terraform\Azure-RG-Demo`.
3. If prompted, confirm that you trust the folder.
4. Create a new file named `main.tf`.
5. Open the integrated terminal using **Terminal → New Terminal**.

The integrated terminal should start in your project folder. Check with:

```powershell
Get-Location
```

---

## 7. Sign in to Azure

### Recommended beginner method: Azure CLI authentication

For an individual learning lab, Azure CLI authentication is usually simpler and safer than placing a client secret in a Terraform file.

1. Install the [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli-windows).
2. Open a new VS Code terminal.
3. Sign in:

```powershell
az login
```

A browser window will open. Complete the sign-in process.

4. List the subscriptions available to your account:

```powershell
az account list --output table
```

5. Select the subscription you intend to use:

```powershell
az account set --subscription "<SUBSCRIPTION_ID>"
```

6. Confirm the active subscription:

```powershell
az account show --output table
```

Keep the subscription ID available for the Terraform configuration.

> **Important:** Being signed in does not automatically mean you have permission to create resources. Your account needs an appropriate Azure role at the scope where you intend to deploy.

### Alternative method: Service principal authentication

The lesson also demonstrates creating an app registration and using four values:

- Subscription ID
- Tenant ID
- Client ID (application ID)
- Client secret **value**

This is a non-interactive identity commonly used by automation and CI/CD pipelines. Use it only when you need service-principal authentication.

#### Step A: Find the subscription ID

1. Open the [Azure portal](https://portal.azure.com/).
2. Search for **Subscriptions**.
3. Open the subscription you will use.
4. Copy its **Subscription ID**.

#### Step B: Find the tenant ID

1. In the Azure portal, search for **Microsoft Entra ID**.
2. Open **Overview**.
3. Copy the **Tenant ID**.

The service formerly called Azure Active Directory (Azure AD) is now Microsoft Entra ID.

#### Step C: Register an application

1. In Microsoft Entra ID, open **App registrations**.
2. Select **New registration**.
3. Enter a name, for example `terraform-lab`.
4. For a typical single-tenant learning setup, keep the supported account type as **Accounts in this organizational directory only**.
5. Select **Register**.
6. On the application **Overview** page, copy the **Application (client) ID**.

#### Step D: Create a client secret

1. Open the app registration.
2. Select **Certificates & secrets**.
3. Under **Client secrets**, select **New client secret**.
4. Enter a description and choose an expiry suitable for the lab.
5. Select **Add**.
6. Copy the secret's **Value** immediately and store it securely.

**Do not copy the Secret ID.** Terraform authentication needs the secret **value**. The value is shown only when the secret is created. If you lose it, create a new secret and securely update the configuration that uses it.

#### Step E: Assign Azure permissions

The app registration creates an application identity. It does not automatically grant that identity permission to create Azure resources.

1. Open the target subscription in the Azure portal.
2. Select **Access control (IAM)**.
3. Select **Add → Add role assignment**.
4. Choose the least-privileged role that supports the lab. For this simple Resource Group creation exercise, **Contributor** at the subscription scope is sufficient, but it grants broad permissions across that subscription.
5. On the members step, choose **User, group, or service principal**.
6. Search for and select the application/service principal you registered.
7. Review and assign the role.

For production, avoid broad subscription-level Contributor access where a narrower resource-group scope or custom role will work. Follow your organisation's identity and access policies.

---

## 8. Configure Terraform authentication

### Option A: Use Azure CLI (recommended for this lab)

Create `main.tf` with the following configuration:

```hcl
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = "YOUR_SUBSCRIPTION_ID"
}

resource "azurerm_resource_group" "demo" {
  name     = "rg-terraform-vscode-demo"
  location = "Central India"

  tags = {
    Environment = "Learning"
    ManagedBy   = "Terraform"
  }
}
```

Replace `YOUR_SUBSCRIPTION_ID` with your subscription ID. The AzureRM provider v4 requires the subscription ID to be provided, either in the provider configuration or through supported environment-based authentication settings.

Because you signed in with `az login`, the provider can use the Azure CLI identity. Do not add a client secret to this file for this method.

### Option B: Use service principal environment variables

If you created a service principal, keep credentials out of `.tf` files. Set the following environment variables in the VS Code PowerShell terminal:

```powershell
$env:ARM_SUBSCRIPTION_ID = "<SUBSCRIPTION_ID>"
$env:ARM_TENANT_ID       = "<TENANT_ID>"
$env:ARM_CLIENT_ID       = "<CLIENT_ID>"
$env:ARM_CLIENT_SECRET   = "<CLIENT_SECRET_VALUE>"
```

Then use this provider block:

```hcl
provider "azurerm" {
  features {}
}
```

The environment variables apply to the current PowerShell session. If you open a new terminal, set them again. Do not paste real secrets into screenshots, source control, shared README files, or chat messages.

For a long-lived or production environment, prefer managed identity, workload identity federation, or your organisation's approved secret-management approach instead of a long-lived client secret.

---

## 9. Understand the Terraform configuration

The configuration contains three main parts:

| Block | Purpose |
|---|---|
| `terraform` | Defines Terraform requirements and provider dependencies. |
| `provider "azurerm"` | Configures the Azure provider connection. |
| `resource "azurerm_resource_group"` | Describes the Resource Group Terraform should manage. |

In this example:

- `azurerm` is the provider name.
- `azurerm_resource_group` is the resource type.
- `demo` is Terraform's local name for this resource.
- `rg-terraform-vscode-demo` is the actual Azure Resource Group name.
- `Central India` is the Azure region.

## 10. Run the Terraform commands

Save `main.tf` before running commands.

### Step 1: Initialize

```powershell
terraform init
```

Terraform downloads the AzureRM provider and creates the local `.terraform` working directory and `.terraform.lock.hcl` lock file.

### Step 2: Format the code

```powershell
terraform fmt
```

This formats Terraform files consistently.

### Step 3: Validate the configuration

```powershell
terraform validate
```

Expected result:

```text
Success! The configuration is valid.
```

### Step 4: Review the plan

```powershell
terraform plan
```

Terraform should show that it plans to add one Resource Group.

Read the plan carefully before proceeding.

### Step 5: Create the Resource Group

```powershell
terraform apply
```

Review the proposed changes. Type `yes` when Terraform asks for confirmation.

Expected result:

```text
Apply complete! Resources: 1 added, 0 changed, 0 destroyed.
```

### Step 6: Verify in Azure

1. Open the Azure portal.
2. Search for **Resource groups**.
3. Refresh the list.
4. Find `rg-terraform-vscode-demo`.
5. Open it and check its region and tags.

### Step 7: Check Terraform state

```powershell
terraform state list
```

You should see:

```text
azurerm_resource_group.demo
```

Terraform state records the resources Terraform manages. Treat state files as sensitive because they can contain infrastructure details and sometimes sensitive values.

### Step 8: Delete the demo Resource Group

If you created this Resource Group only for the lab and no longer need it, run:

```powershell
terraform destroy
```

Review the proposed deletion and type `yes` when prompted.

Verify in the Azure portal that the Resource Group has been removed.

> **Cost and cleanup:** A Resource Group itself has no separate charge, but resources inside it can incur charges. This lab creates only a Resource Group. If you later add VMs, disks, public IPs, or other billable resources, remove them when finished.

---

## 11. Expected project structure

After initialization, your folder will look similar to this:

```text
Azure-RG-Demo/
│
├── main.tf
├── .terraform.lock.hcl
├── .terraform/
└── terraform.tfstate
```

Notes:

- `main.tf`: Your Terraform configuration.
- `.terraform.lock.hcl`: Records the selected provider version and checksums. Commit this file to Git.
- `.terraform/`: Downloaded provider plugins and working data. Do not commit it.
- `terraform.tfstate`: Tracks managed infrastructure. Do not commit local state to a public repository.

Create a `.gitignore` file:

```gitignore
.terraform/
*.tfstate
*.tfstate.*
*.tfplan
crash.log
crash.*.log
```

Do not ignore `.terraform.lock.hcl`; normally it should be committed.

---

## 12. Common problems and fixes

| Problem | What to check |
|---|---|
| `terraform` is not recognized | Check `C:\Terraform` in PATH, then reopen the terminal. |
| `az` is not recognized | Install Azure CLI and reopen the terminal. |
| Azure sign-in fails | Run `az login` again and check the account/tenant. |
| Wrong subscription selected | Run `az account list --output table`, then `az account set`. |
| `AuthorizationFailed` | The signed-in identity or service principal lacks the required Azure role at the target scope. |
| `features` is required | Ensure the Azure provider block contains `features {}`. |
| Subscription ID is missing | Add `subscription_id` to the provider block or set `ARM_SUBSCRIPTION_ID`. |
| Client secret authentication fails | Check that you used the secret **Value**, not Secret ID, and that it has not expired. |
| Provider download fails | Check internet/proxy access and run `terraform init` again. |

---

## 13. Important security practices

- Never hardcode a client secret in `main.tf`.
- Never commit secrets, `.tfstate` files, or plan files to a public Git repository.
- Use the minimum Azure permissions needed for the task.
- Set an expiry for client secrets and rotate them before expiry.
- Prefer Azure CLI authentication for local learning and managed identity or federated identity for suitable automation environments.
- Run `terraform plan` and review it before `terraform apply`.
- Run `terraform destroy` only when you are certain the resources are safe to remove.

## 14. Final setup checklist

- [ ] Terraform installed and `terraform version` works.
- [ ] Terraform folder added to Windows PATH.
- [ ] Visual Studio Code installed.
- [ ] HashiCorp Terraform extension installed.
- [ ] Azure Terraform extension installed (if using the lesson's editor helpers).
- [ ] Azure CLI installed and signed in, or service principal authentication configured securely.
- [ ] Correct Azure subscription selected.
- [ ] `main.tf` created and saved.
- [ ] `terraform init` completed successfully.
- [ ] `terraform validate` succeeded.
- [ ] `terraform plan` reviewed.
- [ ] Test Resource Group created and verified.
- [ ] Test Resource Group destroyed after the lab, if no longer needed.

---

## 15. Official documentation

- [Terraform installation](https://developer.hashicorp.com/terraform/install)
- [Visual Studio Code](https://code.visualstudio.com/)
- [HashiCorp Terraform extension for VS Code](https://marketplace.visualstudio.com/items?itemName=HashiCorp.terraform)
- [Azure CLI installation](https://learn.microsoft.com/cli/azure/install-azure-cli-windows)
- [Sign in with Azure CLI](https://learn.microsoft.com/cli/azure/authenticate-azure-cli)
- [AzureRM provider documentation](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Microsoft Entra app registrations](https://learn.microsoft.com/entra/identity-platform/quickstart-register-app)
- [Azure built-in roles](https://learn.microsoft.com/azure/role-based-access-control/built-in-roles)
