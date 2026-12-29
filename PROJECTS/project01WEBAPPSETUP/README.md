# Project 01 – Azure Digital Book Library

**Repository/folder target:** `PROJECTS/project01WEBAPPSETUP`

A training project that provisions Azure infrastructure with Terraform and deploys a Flask digital library using two GitHub Actions workflows.

## Architecture

- Azure App Service for Linux (small **B1** plan by default; configurable).
- App Service regional VNet Integration into `snet-webapp-integration`.
- Azure SQL Database **Basic** tier (5 DTU) with public network access disabled.
- SQL Private Endpoint in `snet-private-endpoints` and `privatelink.database.windows.net` private DNS linked to the VNet.
- System-assigned managed identity on the Web App.
- Azure Key Vault with RBAC; the Web App identity receives **Key Vault Secrets User**.
- Terraform creates SQL credentials and stores the SQL connection string and connection metadata as Key Vault secrets.
- Flask app reads the connection string from Key Vault at runtime using `DefaultAzureCredential` (managed identity in Azure).
- Open Library Search API supplies paginated book discovery. Accounts and reading lists are stored in Azure SQL.

```text
Browser
   | HTTPS
   v
Azure App Service (Flask, public ingress)
   | System-assigned managed identity
   +------> Azure Key Vault (get SQL connection secret)
   |
   | Regional VNet Integration (outbound)
   v
VNet 10.20.0.0/16
   +-- Integration subnet 10.20.1.0/24
   +-- Private endpoint subnet 10.20.2.0/24
             |
             v
       SQL Private Endpoint ---> Azure SQL Database (Basic)
```

## Book catalogue and reading rights

The app displays search results in pages of 20 and supports up to 1,000 results for a query (50 pages). It does **not** download or copy 1,000 books. Open Library's API is a discovery/metadata service, not a bulk metadata backend; this app makes human-initiated searches and links to the source. Full-text access or borrowing is decided by Open Library / Internet Archive and may require their own account or availability. The app does not bypass lending, copyright, or access restrictions.

Open Library docs:
- API overview: https://openlibrary.org/developers/api
- Search API: https://openlibrary.org/dev/docs/api/search

Set a real contact email in `infra/terraform.tfvars`; Open Library asks API users to identify their application and cache/use requests responsibly.

## Repository layout

```text
PROJECTS/project01WEBAPPSETUP/
├── .github/workflows/
│   ├── 01-deploy-infra.yml
│   └── 02-deploy-webapp.yml
├── app/
│   ├── app.py
│   ├── startup.txt
│   └── templates/
├── infra/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── versions.tf
├── requirements.txt
└── README.md
```

## Before you run it

### 1. Azure prerequisites

1. Create an Azure subscription.
2. Create an Entra ID app registration/service principal for GitHub Actions.
3. Configure a **GitHub OIDC federated credential** for your repository. Recommended subjects:
   - Branch: `repo:YOUR_ORG/YOUR_REPO:ref:refs/heads/main`
   - GitHub environment (if used): `repo:YOUR_ORG/YOUR_REPO:environment:production`
4. Assign the service principal sufficient permissions to create the resource group resources (for this demo, Contributor at subscription scope, plus User Access Administrator or Owner to create role assignments). Use least privilege in production.
5. Create a dedicated Azure Storage account and private blob container for Terraform state **before** running the infrastructure workflow. The workflow is configured for an AzureRM remote backend; state is persistent and locked by Azure Blob leases.

### 2. GitHub repository variables

In GitHub: **Settings → Secrets and variables → Actions → Secrets**, add:

| Secrets | Value |
|---|---|
| `AZURE_CLIENT_ID` | Entra application/client ID used for OIDC |
| `AZURE_TENANT_ID` | Entra tenant ID |
| `AZURE_SUBSCRIPTION_ID` | Azure subscription ID |
| `AZURE_RESOURCE_GROUP` | Terraform output `resource_group_name` |
| `AZURE_WEBAPP_NAME` | Terraform output `webapp_name` |
| `TF_STATE_RESOURCE_GROUP` | Resource group containing the state storage account |
| `TF_STATE_STORAGE_ACCOUNT` | Globally unique state storage account name |
| `TF_STATE_CONTAINER` | Existing private container, e.g. `tfstate` |
|`OPENLIBRARY_CONTACT_EMAIL`| Emailid |

Bootstrap the backend once (example Azure CLI; choose a globally unique storage account name):

```bash
az group create -n rg-tfstate -l centralindia
az storage account create -g rg-tfstate -n <unique-tfstate-account> -l centralindia --sku Standard_LRS --kind StorageV2 --min-tls-version TLS1_2
az storage container create --account-name <unique-tfstate-account> --name tfstate --auth-mode login
```

Grant the GitHub OIDC deployment identity **Storage Blob Data Contributor** on the state storage account (in addition to the Azure resource deployment permissions). Set the three `TF_STATE_*` repository variables above. Keep the state account access restricted; enable blob versioning and soft delete.

No client secret or publish profile is required. GitHub authenticates with OIDC. For a production workflow, protect the `main` branch and use GitHub Environments with approvals.

### 3. Configure Terraform

```bash
cd infra
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars and set your Open Library contact email.
terraform init \\
  -backend-config="resource_group_name=<state-resource-group>" \\
  -backend-config="storage_account_name=<state-storage-account>" \\
  -backend-config="container_name=<state-container>" \\
  -backend-config="key=project01webappsetup-dev.tfstate"
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

The SQL administrator password is generated by Terraform and stored in Key Vault. Do not output it, commit it, or print it in CI logs. Terraform state contains sensitive values, including the generated password and secret payloads. The workflow stores state in the pre-created Azure Storage backend. Protect the state account as a secret, restrict RBAC, and enable versioning/soft delete.

After apply, capture the outputs and set the GitHub variables `AZURE_RESOURCE_GROUP` and `AZURE_WEBAPP_NAME`.

### 4. Deploy the application

Push the repository to GitHub. Run **Actions → 01 - Deploy Azure Infrastructure** first. Then run **Actions → 02 - Deploy Library Web App**.

The app deployment workflow uses Azure OIDC and `az webapp deploy`. App Service remote build is enabled. Confirm `requirements.txt` is included in the deployed package and the startup command is configured as:

```bash
gunicorn --bind=0.0.0.0:8000 --timeout 600 app:app
```

If required, configure the App Service startup command in **Azure Portal → App Service → Configuration → General settings**.

### 5. Test

1. Open the `webapp_url` Terraform output.
2. Register a user with a strong password.
3. Search for a book/author (for example, `Sherlock Holmes`).
4. Save a title to **My Books**.
5. Select **Read / borrow options**. The app opens the Open Library work page; actual reading availability is controlled by Open Library.

## Important implementation notes / production hardening

- **Networking:** App Service VNet Integration is outbound connectivity, not private inbound access to the website. The Web App remains publicly reachable over HTTPS in this training design. SQL is private-only. If private website ingress is required, add an App Service Private Endpoint, private DNS (`privatelink.azurewebsites.net`), and disable public network access.
- **VNet Integration:** The integration subnet is delegated to `Microsoft.Web/serverFarms`. The SQL private endpoint is placed in a separate subnet.
- **DNS:** The private DNS zone is linked to the VNet. App Service VNet Integration must have route-all/DNS behavior configured appropriately if custom DNS or forced tunnelling is later introduced. Validate name resolution from the app environment.
- **SQL driver:** The sample uses `pyodbc` with Microsoft ODBC Driver 18 for SQL Server. Confirm the selected App Service Python image includes the driver. If it does not, use a custom container image with ODBC Driver 18 installed, or switch to a supported Azure SQL Python driver approach.
- **Database tier:** Basic is a low-cost development tier with limited compute/storage and is not sized for production concurrency. Review current regional pricing and service limits before deployment.
- **Secrets:** `DefaultAzureCredential` uses the App Service managed identity in Azure. Locally, authenticate with `az login` and grant your developer identity Key Vault Secrets User. Never place passwords in source code or GitHub variables.
- **App secret key:** For production, generate a strong Flask `FLASK_SECRET_KEY` and store it in Key Vault as well. Add session-cookie security flags, CSRF protection, rate limiting, email verification, password reset, and account lockout before exposing the app to real users.
- **Schema migrations:** `db.create_all()` is used only to bootstrap this small demo. Use Flask-Migrate/Alembic for production schema evolution.
- **Reliability:** Add App Service health checks, Application Insights, SQL auditing, backups/long-term retention, and alerts.
- **Terraform state:** Never store production state in an ephemeral GitHub runner. Use Azure Storage remote state and tightly restrict access.

## Tear down

```bash
cd infra
terraform destroy
```

Keep the Terraform state until destroy completes. Key Vault soft-delete behavior may retain the vault name temporarily.
