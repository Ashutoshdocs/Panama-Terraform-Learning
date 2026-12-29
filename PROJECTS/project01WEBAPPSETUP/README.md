# Project 01 – Azure Digital Book Library

A Flask digital library on Azure App Service with a private Azure SQL database.
Everything is created, updated and deleted from **GitHub Actions**. Nothing runs on your computer.

## Workflows

Both files must be in `.github/workflows` at the **top of the repository**, not inside this project folder.

| Workflow | What it does |
|---|---|
| `01 - Deploy Azure Infrastructure` | Creates the Terraform state storage if it is missing, then applies Terraform. Choose `plan` to preview only. |
| `02 - Deploy Library Web App` | Tests and deploys the app, then checks the live site and database. Also runs by itself when app files change on `main`. |

Run 01 first, then 02. Workflow 01 stops without changing the infrastructure if the plan would delete or replace the database, Key Vault or resource group, unless you tick `allow_data_loss`.

## One-time setup (all in the browser)

### Azure portal

1. **Microsoft Entra ID → App registrations → New registration.** Note the client ID and tenant ID.
2. In that app: **Certificates & secrets → Federated credentials → Add → GitHub Actions.** Enter your organization, repository, entity type **Branch**, and branch `main`.
3. **Subscriptions → your subscription → Access control (IAM).** Give the app **Contributor** and **User Access Administrator**. The second is needed because Terraform assigns Key Vault roles.

### GitHub

**Settings → Secrets and variables → Actions → Secrets:**

| Secret | Value |
|---|---|
| `AZURE_CLIENT_ID` | App registration client ID |
| `AZURE_TENANT_ID` | Tenant ID |
| `AZURE_SUBSCRIPTION_ID` | Subscription ID |
| `TF_STATE_RESOURCE_GROUP` | Resource group for state, such as `rg-tfstate` |
| `TF_STATE_STORAGE_ACCOUNT` | Globally unique name, 3–24 lowercase letters and digits |
| `TF_STATE_CONTAINER` | Container name, such as `tfstate` |
| `OPENLIBRARY_CONTACT_EMAIL` | Contact email sent to Open Library |

`AZURE_RESOURCE_GROUP` and `AZURE_WEBAPP_NAME` are no longer used; the workflow reads them from Terraform.

If your state file is not called `project01webappsetup-dev.tfstate`, add a repository **variable** named `TF_STATE_KEY` with its name.

## Changing settings

Edit the defaults in `infra/variables.tf` on GitHub, then run workflow 01. Changing `project`, `environment` or `location` replaces the resources and loses the data.

## Deleting everything

In the Azure portal, delete the resource group named `rg-project01webappsetup-dev-...`. This permanently deletes the app and all user data.

## Architecture

```text
Browser --HTTPS--> App Service (Flask, B1)
                     |-- managed identity --> Key Vault (SQL connection, session key)
                     |-- VNet integration --> SQL private endpoint --> Azure SQL (Basic)
                     '-- HTTPS -------------> Open Library Search API
```

- `/health` says the app is running. `/ready` also checks the database.
- Book search shows 20 results a page, up to 50 pages. Reading and borrowing happen on Open Library, under its rules.

## If a run fails

| Message | Fix |
|---|---|
| `AADSTS700213` or "No matching federated identity record" | The federated credential's subject must exactly match the "subject claim" printed in the sign-in step's log. |
| "cannot assign roles" or `AuthorizationFailed` on role assignments | Add **User Access Administrator** to the app registration, as above. |
| "state file ... is empty" | Azure already has this project under another state file. Set `TF_STATE_KEY` as the message explains. |
| "Error acquiring the state lock" | An earlier run was cut off. In the portal, open the state file in the storage account and choose **Break lease**, once no run is in progress. |
| "No SQL Server ODBC driver" | Keep `python_version = "3.12"`. Microsoft's Python 3.14 image does not include the driver. |

## Limits of this training setup

- The website is public; only the database is private.
- There is no login rate limiting, email verification or password reset yet. Add them before opening it to real users.
- The app creates its tables with `db.create_all()`, which does not change existing tables. Use Flask-Migrate if the schema needs to change.
- Terraform state contains passwords. Keep access to the state storage account restricted.
