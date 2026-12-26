# Terraform Workspaces on Azure – Multi-Environment Web App + Blob Storage

A complete hands-on project for teaching **one Terraform codebase with separate workspaces** for `dev`, `prod`, and `psq`.

Each workspace provisions its own:
- Azure Resource Group
- Linux App Service Plan using the small **B1 Basic** tier
- Linux Web App (Python)
- Storage Account (Standard/LRS)
- Private Blob container for application submissions
- System-assigned managed identity on the Web App
- `Storage Blob Data Contributor` role assignment so the Web App can save data to Blob Storage without storage keys

The included Flask web application is a small, polished environment dashboard. It displays the active environment, Azure region, App Service plan, and storage destination. Users can submit a message through the UI; the app stores each submission as a JSON blob using its managed identity.

> **Important:** Only deploy one workspace at a time. The Terraform workspace selects the environment state; the matching `.tfvars` file supplies that environment's settings.

---

## 1. What you will teach

By the end of the lab, learners should understand:

1. What a Terraform workspace is.
2. How `terraform workspace new`, `select`, `list`, and `show` work.
3. How one Terraform configuration can create separate DEV, PROD, and PSQ environments.
4. How `terraform.workspace` can be used in resource names and app settings.
5. Why each workspace has its own Terraform state.
6. Why workspace selection and `.tfvars` selection must match.
7. How Azure App Service hosts a small Python web application.
8. How the application saves data to Azure Blob Storage.
9. How Managed Identity and RBAC avoid embedding storage account keys in application settings.

## 2. Architecture

```text
                 One Terraform codebase
                         |
          +--------------+--------------+
          |              |              |
       workspace       workspace      workspace
          dev            prod            psq
          |              |              |
     Resource Group  Resource Group  Resource Group
          |              |              |
     Linux Web App   Linux Web App   Linux Web App
       (B1 tier)       (B1 tier)       (B1 tier)
          |              |              |
     Managed Identity Managed Identity Managed Identity
          |              |              |
     Blob Storage    Blob Storage    Blob Storage
     (private data)  (private data)  (private data)
```

Each workspace has its own state and creates its own resource names. The B1 App Service Plan is deliberately small and is the same tier in all three environments.

## 3. Project files

```text
terraform_azure_workspaces_webapp_demo/
├── README.md
├── terraform.tf
├── variable.tf
├── main.tf
├── outputs.tf
├── dev.tfvars
├── prod.tfvars
├── psq.tfvars
├── deploy_app.sh
└── app/
    ├── app.py
    ├── requirements.txt
    └── startup.txt
```

`terraform.tf` contains Terraform/provider requirements and AzureRM provider configuration. `variable.tf` declares inputs. `main.tf` contains the shared infrastructure code. Environment values are in the three tfvars files.

## 4. Requirements

- Azure subscription
- Azure CLI
- Terraform CLI 1.5+
- Python 3.10+ and `zip` utility for packaging the app
- Permissions to create Resource Groups, App Service Plans, Web Apps, Storage Accounts, and role assignments
- Permission to assign the `Storage Blob Data Contributor` role (for example, Owner or User Access Administrator plus required resource permissions)

Sign in:

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

The provider accepts `subscription_id` as an optional input. You can set it in each `.tfvars` file or set `ARM_SUBSCRIPTION_ID` in your shell. The provider uses Azure CLI authentication. Do not place client secrets or storage keys in source code.

## 5. Understand the three environment files

Each file supplies settings for the same Terraform variables:

- `dev.tfvars`: development app name and Central India location
- `prod.tfvars`: production app name and West India location
- `psq.tfvars`: performance/QA app name and Central India location

The subscription ID can be supplied through the `subscription_id` variable (or `ARM_SUBSCRIPTION_ID`). The environment label itself comes from `terraform.workspace`, not from a variable. This avoids accidentally naming a `prod` workspace as `dev` because of a mismatched environment variable.

The B1 App Service Plan and Standard/LRS Storage Account settings are intentionally kept small and consistent for this teaching demo.

## 6. Initialize Terraform

From the project root:

```bash
terraform init
terraform fmt -recursive
terraform validate
```

## 7. Create and deploy DEV workspace

```bash
terraform workspace new dev
terraform workspace show
terraform plan -var-file="dev.tfvars"
terraform apply -var-file="dev.tfvars"
```

If the workspace already exists:

```bash
terraform workspace select dev
terraform plan -var-file="dev.tfvars"
terraform apply -var-file="dev.tfvars"
```

After Terraform finishes, package and deploy the Python app:

```bash
chmod +x deploy_app.sh
./deploy_app.sh dev
```

Open the Web App URL shown by Terraform:

```bash
terraform output -raw web_app_url
```

## 8. Switch to PROD workspace

Create or select PROD:

```bash
terraform workspace new prod
# If it already exists instead use:
# terraform workspace select prod

terraform workspace show
terraform plan -var-file="prod.tfvars"
terraform apply -var-file="prod.tfvars"
```

Deploy the app code:

```bash
./deploy_app.sh prod
```

The production deployment has its own Resource Group, App Service Plan, Web App, Storage Account, Blob container, and Terraform state.

## 9. Switch to PSQ workspace

```bash
terraform workspace new psq
# If it already exists instead use:
# terraform workspace select psq

terraform workspace show
terraform plan -var-file="psq.tfvars"
terraform apply -var-file="psq.tfvars"
./deploy_app.sh psq
```

## 10. Demonstrate workspace switching

List workspaces:

```bash
terraform workspace list
```

Switch between them:

```bash
terraform workspace select dev
terraform workspace show
terraform output

terraform workspace select prod
terraform workspace show
terraform output

terraform workspace select psq
terraform workspace show
terraform output
```

**Key teaching point:** `terraform workspace select` switches the active state. It does not automatically select a matching `.tfvars` file. Always pass the matching file to `plan` and `apply`.

## 11. Test Blob Storage persistence

Open each environment's Web App URL. Submit a message using the form.

The app:
1. Receives the form submission.
2. Uses the Web App's system-assigned managed identity.
3. Authenticates to Azure Storage using `DefaultAzureCredential`.
4. Uploads a JSON record to the private `appdata` Blob container.

No storage account key is stored in the app configuration.

To list the blobs (your signed-in user needs appropriate data-plane RBAC on the storage account):

```bash
az storage blob list \
  --account-name "<STORAGE_ACCOUNT_NAME>" \
  --container-name appdata \
  --auth-mode login \
  --output table
```

The storage account name is available with:

```bash
terraform output -raw storage_account_name
```

## 12. Useful commands for the live class

```bash
terraform workspace list
terraform workspace show
terraform workspace new dev
terraform workspace select dev
terraform workspace select prod
terraform workspace select psq
terraform state list
terraform output
terraform plan -var-file="dev.tfvars"
```

## 13. Important workspace concepts

- The `default` workspace exists automatically.
- A workspace has a separate state file for the same Terraform configuration.
- Workspaces do not create separate Terraform code.
- Workspaces are not a complete security boundary or a substitute for separate credentials and access controls.
- Workspaces are useful for similar deployments that share the same configuration.
- For strongly isolated production environments, separate root configurations and separately managed remote state/access controls may be more appropriate.
- Do not apply one environment's tfvars while another workspace is selected.
- Do not delete a workspace while it still manages infrastructure. Destroy its resources first.

## 14. Destroy environments safely

Destroy one environment at a time, selecting the matching workspace and tfvars file.

DEV:

```bash
terraform workspace select dev
terraform destroy -var-file="dev.tfvars"
```

PROD:

```bash
terraform workspace select prod
terraform destroy -var-file="prod.tfvars"
```

PSQ:

```bash
terraform workspace select psq
terraform destroy -var-file="psq.tfvars"
```

After resources are destroyed, you may delete the non-default workspaces:

```bash
terraform workspace select default
terraform workspace delete dev
terraform workspace delete prod
terraform workspace delete psq
```

Do not delete a workspace before destroying the resources tracked in its state.

## 15. Cost and sizing notes

- The App Service Plan is **Basic B1**, a small dedicated App Service tier, in each environment.
- Each workspace creates its own App Service Plan. Three deployed workspaces therefore mean three separately billed B1 plans.
- The Storage Account uses Standard/Locally Redundant Storage (LRS). Charges depend on stored data, transactions, and redundancy.
- Resource Groups, VNet resources (none are created in this lab), and role assignments do not have hourly compute charges.
- This lab does not create VMs, NAT Gateways, Azure Firewall, or Application Gateway.
- Azure pricing varies by region and date. Check the Azure Pricing Calculator before deploying.
- Destroy all three environments after the class to stop ongoing App Service Plan charges.

## 16. Troubleshooting

### Workspace and tfvars mismatch

Before every plan/apply:

```bash
terraform workspace show
```

Confirm that the workspace matches the file, e.g. `prod` with `prod.tfvars`.

### App shows a storage permission error

Role assignment propagation can take several minutes. Wait and retry. Confirm the Web App has a system-assigned identity and the `Storage Blob Data Contributor` role at the Storage Account scope.

### App deployment does not start

Check logs:

```bash
az webapp log config --name "<WEB_APP_NAME>" --resource-group "<RESOURCE_GROUP>" --application-logging filesystem --level information
az webapp log tail --name "<WEB_APP_NAME>" --resource-group "<RESOURCE_GROUP>"
```

### App package deployment

The deploy script uses `az webapp deploy --type zip`. Run it from the project root after the corresponding workspace has been applied.

## 17. Official documentation

- Terraform CLI workspaces: https://developer.hashicorp.com/terraform/cli/workspaces
- AzureRM provider: https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs
- Azure App Service Linux: https://learn.microsoft.com/azure/app-service/overview
- App Service managed identity: https://learn.microsoft.com/azure/app-service/overview-managed-identity
- Azure Blob Storage Python: https://learn.microsoft.com/azure/storage/blobs/storage-quickstart-blobs-python
- Azure built-in roles: https://learn.microsoft.com/azure/role-based-access-control/built-in-roles/storage
