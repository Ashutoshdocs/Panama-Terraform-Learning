# Terraform Local-Exec Provisioner Practical (Azure + PowerShell)

## 1. Objective

This practical teaches the Terraform `local-exec` provisioner using Azure resources.

Terraform will:

1. Create an Azure Resource Group.
2. Create a Standard Static Public IP in that Resource Group.
3. Run a local PowerShell command from the machine executing Terraform.
4. Write the Resource Group name, Public IP name, Public IP address, and timestamp into `terraform-log.txt`.

The command runs **locally on the Terraform execution machine**. It does not run inside an Azure VM.

## 2. Understand the architecture

```text
Your Windows machine / Terraform execution host
|
+-- Terraform CLI
|   |
|   +-- AzureRM provider -> Azure Resource Group
|   |                     -> Azure Standard Public IP
|   |
|   +-- local-exec provisioner
|       |
|       +-- Starts PowerShell locally
|       +-- Creates terraform-log.txt in the current working directory
|
+-- terraform-log.txt
```

The Public IP is an Azure resource. The text log is a local file on the machine where Terraform is running.

## 3. Important - what must be done before running Terraform?

Complete these prerequisites before `terraform init` and `terraform apply`.

### Prerequisite 1 - Install Terraform

Install Terraform 1.5 or later and verify:

```powershell
terraform version
```

### Prerequisite 2 - Install Azure CLI

Verify:

```powershell
az version
```

If Azure CLI is not installed, install it using Microsoft's official installation instructions.

### Prerequisite 3 - Install / verify PowerShell

This project uses:

```hcl
interpreter = ["PowerShell", "-NoProfile", "-Command"]
```

On Windows, confirm that `PowerShell` is available in PATH:

```powershell
Get-Command PowerShell
$PSVersionTable.PSVersion
```

If you use PowerShell 7, you may need to change the interpreter to:

```hcl
interpreter = ["pwsh", "-NoProfile", "-Command"]
```

Then verify:

```powershell
Get-Command pwsh
```

**Important:** This exact project uses PowerShell commands. It will not run unchanged on a Linux host unless PowerShell is installed and the interpreter is changed appropriately. For a Linux practical, use `["bash", "-c"]` and rewrite the command using Bash.

### Prerequisite 4 - Sign in to Azure

```powershell
az login
az account list --output table
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

Make sure the selected subscription is the one in which you want to create the resources.

### Prerequisite 5 - Check Azure permissions

The signed-in identity needs permission to create a Resource Group and a Public IP. For a training lab, Contributor at the appropriate subscription or resource scope is commonly used, subject to organizational policy.

### Prerequisite 6 - Review Azure cost

A Resource Group itself has no direct charge. A Standard Public IP can incur a charge while it exists, depending on current Azure pricing and usage. Check pricing for your subscription and region, and destroy the lab when finished.

### Prerequisite 7 - Prepare the variables file

Copy the example:

```powershell
Copy-Item terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:

```hcl
subscription_id     = "YOUR-SUBSCRIPTION-ID"
location            = "Central India"
resource_group_name = "localexec-demo-rg"
public_ip_name      = "ungabunga"
```

The uploaded example used `localexec-demo-rg` and `ungabunga`; those names are retained as defaults. Ensure the Public IP name is unique within the Resource Group and follows Azure naming rules.

Do not commit `terraform.tfvars` to source control.

## 4. Understand the Terraform files

| File | Purpose |
|---|---|
| `providers.tf` | Terraform version and AzureRM provider |
| `variables.tf` | Subscription, region, Resource Group, and Public IP inputs |
| `terraform.tfvars.example` | Example input values |
| `main.tf` | Azure resources and local-exec provisioner |
| `outputs.tf` | Displays created resource details |
| `.gitignore` | Excludes local state, variables, plans, and generated log |

## 5. Understand `local-exec`

The key block is:

```hcl
provisioner "local-exec" {
  interpreter = ["PowerShell", "-NoProfile", "-Command"]
  command     = "Write-Host 'Hello from Terraform'"
}
```

- `provisioner`: Runs an action during a resource lifecycle operation.
- `local-exec`: Runs the command on the machine executing Terraform.
- `interpreter`: Selects the shell or executable used to run the command.
- `command`: The command passed to that interpreter.

### Why does this project use `terraform_data`?

The uploaded configuration used `null_resource`. That resource requires the separate `hashicorp/null` provider. This project uses Terraform's built-in `terraform_data` resource instead, so a separate null provider is not required.

The `terraform_data.log_details` resource depends on the values from the Azure Public IP and runs the local command after those values are available.

`triggers_replace` is used so that a changed Public IP address causes the `terraform_data` resource to be replaced and its create-time provisioner to run again.

## 6. Run Terraform

Open PowerShell in this project directory.

Initialize:

```powershell
terraform init
```

Format and validate:

```powershell
terraform fmt
terraform validate
```

Preview:

```powershell
terraform plan
```

Review the plan. It should create:

- One Resource Group
- One Standard Static Public IP
- One `terraform_data` instance that runs the local command

Apply:

```powershell
terraform apply
```

Enter `yes` when prompted.

## 7. Verify the local-exec result

Check Terraform outputs:

```powershell
terraform output
```

Check the log file:

```powershell
Get-Content .\terraform-log.txt
```

Expected content (the IP address and timestamp will be different):

```text
==========================
Terraform Local Exec Log
==========================
Resource Group : localexec-demo-rg
Public IP Name : ungabunga
Public IP      : <allocated-public-ip>
Created On     : <date and time>
```

Check the Public IP in Azure:

```powershell
az network public-ip show `
  --resource-group localexec-demo-rg `
  --name ungabunga `
  --query "{name:name,ipAddress:ipAddress,sku:sku.name}" `
  --output json
```

## 8. Demonstrate when local-exec runs again

A creation-time provisioner normally runs when its parent resource is created. It does not run on every `terraform plan` or every `terraform apply`.

This project sets:

```hcl
triggers_replace = [
  azurerm_public_ip.pip.ip_address
]
```

If the Public IP address value changes, Terraform replaces the `terraform_data` instance, causing its create-time provisioner to run again.

To demonstrate a rerun without changing the Azure Public IP, force replacement of the Terraform data resource:

```powershell
terraform apply -replace="terraform_data.log_details"
```

Then inspect the log again:

```powershell
Get-Content .\terraform-log.txt
```

The provisioner has run again and the timestamp should be updated.

## 9. Important behavior and limitations

### Local-exec is not remote-exec

| Provisioner | Where command runs |
|---|---|
| `local-exec` | Machine running Terraform |
| `remote-exec` | Target remote machine, through a connection block |

### Provisioners are not the preferred way to configure infrastructure

Terraform recommends using provider-native resources, cloud-init, images, configuration-management tools, or other purpose-built mechanisms where possible. Provisioners are a last resort because Terraform cannot fully model or predict arbitrary commands.

### Failure behavior

If the local command fails, Terraform reports a provisioner error. The Azure resources may already have been created. Inspect the state and Azure resources before retrying or destroying.

### Execution location matters

If Terraform runs in a CI/CD agent, Cloud Shell, or a remote Terraform runner, `terraform-log.txt` is created on that execution host—not necessarily on your laptop.

### Avoid secrets in local-exec commands

Do not interpolate passwords, tokens, or client secrets into command strings. They may appear in logs, process arguments, state, or diagnostic output.

## 10. Troubleshooting

### Error: PowerShell executable not found

Verify:

```powershell
Get-Command PowerShell
```

If using PowerShell 7, change the interpreter to `pwsh` and verify it is in PATH.

### Error: AuthorizationFailed

Confirm the Azure CLI is signed into the correct subscription and the identity has permission to create the Resource Group and Public IP.

### Public IP name conflict

Change `public_ip_name` in `terraform.tfvars` to a valid name not already used in that Resource Group.

### Log file not found

- Confirm `terraform apply` completed successfully.
- Check the current working directory with `Get-Location`.
- Check whether the provisioner failed.
- Check whether Terraform is running on a different host or CI agent.

### Provisioner did not run on a second apply

This is expected if the parent `terraform_data` resource did not need to be created or replaced. Use the documented `-replace` command to demonstrate another execution.

## 11. Cleanup

Review the destroy plan:

```powershell
terraform plan -destroy
```

Destroy the lab resources:

```powershell
terraform destroy
```

Enter `yes`.

The generated local log file is not an Azure resource and is not removed by `terraform destroy`. Remove it manually if desired:

```powershell
Remove-Item .\terraform-log.txt -ErrorAction SilentlyContinue
```

## 12. Classroom demonstration sequence

1. Explain the difference between Terraform resources and provisioners.
2. Show the Azure Resource Group and Public IP resources.
3. Explain that local-exec runs on the Terraform execution machine.
4. Verify PowerShell is installed before starting.
5. Run `terraform init`, `validate`, and `plan`.
6. Apply and inspect `terraform-log.txt`.
7. Run `terraform apply` again and show that the provisioner does not run every time.
8. Use `terraform apply -replace="terraform_data.log_details"` to run it again.
9. Explain why provisioners are a last resort.
10. Destroy the Azure resources and remove the local log.

## Key takeaway

`local-exec` executes a command on the machine running Terraform. In this practical, Terraform creates Azure resources, then PowerShell locally writes their details to a text file.
