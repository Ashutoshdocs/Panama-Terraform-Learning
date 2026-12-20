# Terraform Practical: Drift Detection and Drift Handling (Azure)

## 1. Objective

In this practical, you will learn how Terraform detects **configuration drift** and how to handle it.

You will:

1. Create an Azure Resource Group using Terraform.
2. Change a resource outside Terraform (Azure Portal or Azure CLI).
3. Detect the difference using `terraform plan`.
4. Understand why Terraform reports the change.
5. Choose how to handle drift:
   - Revert the manual change so Azure matches the Terraform configuration.
   - Accept the manual change and update Terraform configuration.
   - Use a refresh-only operation to update Terraform state to match the real Azure object.
6. Verify the final configuration, state, and Azure resource.

> This practical creates only one Azure Resource Group. Azure Resource Groups do not incur a direct resource charge, but normal subscription policies and any resources you add later may have costs.

---

## 2. What is Terraform Drift?

**Drift** is a difference between the configuration Terraform is meant to manage and the actual infrastructure currently running in the cloud.

Example:

- Terraform configuration says the resource group has `environment = "training"`.
- Someone changes the tag in Azure Portal to `environment = "production"`.
- Terraform configuration and the real Azure resource no longer agree.
- That difference is called configuration drift.

Terraform compares three important things:

| Item | Meaning |
|---|---|
| Configuration | Desired settings written in `.tf` files |
| State | Terraform's recorded understanding of managed resources |
| Real infrastructure | The actual object currently present in Azure |

A normal `terraform plan` refreshes information from the provider and compares the real object with the configuration and state. The plan shows proposed actions; it does not normally change infrastructure.

## 3. Prerequisites

- An Azure subscription.
- Terraform CLI 1.5 or later.
- Azure CLI.
- An identity permitted to create and update Resource Groups.

Sign in:

```bash
az login
az account list --output table
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
terraform version
az version
```

For this practical, use an identity with sufficient Azure permissions. If you use a service principal or a managed identity, configure the AzureRM provider authentication for that identity.

## 4. Project files

```text
terraform-drift-detection-handling/
├── versions.tf
├── variables.tf
├── terraform.tfvars.example
├── main.tf
├── outputs.tf
├── .gitignore
└── README.md
```

Copy `terraform.tfvars.example` to `terraform.tfvars`, then enter your subscription ID.

```bash
cp terraform.tfvars.example terraform.tfvars
```

On Windows PowerShell:

```powershell
Copy-Item terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:

```hcl
subscription_id     = "YOUR-SUBSCRIPTION-ID"
resource_group_name = "rg-terraform-drift-demo"
location            = "Central India"
environment         = "training"
```

Do not commit `terraform.tfvars` or state files to source control.

## 5. Step 1 - Initialize and create the Resource Group

Run these commands from the project directory:

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

Enter `yes` when prompted.

Verify in Azure:

```bash
az group show \
  --name rg-terraform-drift-demo \
  --query "{name:name,location:location,tags:tags}" \
  --output json
```

Expected tags include:

```json
{
  "environment": "training",
  "managed_by": "terraform",
  "owner": "training"
}
```

Also inspect Terraform's state:

```bash
terraform state list
terraform state show azurerm_resource_group.demo
```

## 6. Step 2 - Create drift outside Terraform

The important teaching point: make a change directly in Azure, not in the Terraform files.

### Option A - Azure CLI

Change the `environment` tag to `production`:

```bash
az group update \
  --name rg-terraform-drift-demo \
  --set tags.environment=production
```

Add a tag that is not present in the Terraform configuration:

```bash
az tag update \
  --resource-id "$(az group show --name rg-terraform-drift-demo --query id --output tsv)" \
  --operation Merge \
  --tags changed_by=manual
```

### Option B - Azure Portal

1. Open **Azure Portal**.
2. Search for **Resource groups**.
3. Open `rg-terraform-drift-demo`.
4. Select **Tags**.
5. Change `environment` from `training` to `production`.
6. Add a tag named `changed_by` with value `manual`.
7. Select **Apply** or **Save**.

The Terraform files still declare `environment = "training"` and do not declare `changed_by`.

Verify the actual Azure values:

```bash
az group show \
  --name rg-terraform-drift-demo \
  --query tags \
  --output json
```

## 7. Step 3 - Detect drift

Run:

```bash
terraform plan
```

Terraform refreshes the resource information from Azure and compares it with the desired configuration.

You should see a proposed in-place update that changes the tags back to the values declared in `main.tf`:

- `environment`: `production` -> `training`
- `changed_by`: `manual` -> removed

The exact plan formatting can vary by Terraform and AzureRM provider version.

**Teaching point:** `terraform plan` detects and displays the difference. It does not apply the proposed correction.

For a more explicit view of what Terraform proposes:

```bash
terraform plan -out=drift.tfplan
terraform show drift.tfplan
```

The saved plan file can contain sensitive values in other projects. Protect it and do not commit it.

## 8. Step 4 - Handle drift: choose the correct strategy

There is no single correct response to every drift event. First determine whether the out-of-band change was accidental or intentional.

### Strategy A - Revert the manual change (configuration is the source of truth)

Use this when the manual change was unauthorized, accidental, or should not be retained.

The current configuration says `environment = "training"`. Apply the plan:

```bash
terraform plan
terraform apply
```

Confirm the proposed changes and enter `yes`.

Verify:

```bash
az group show \
  --name rg-terraform-drift-demo \
  --query tags \
  --output json
```

The Azure tags should now match the Terraform configuration. The manually added `changed_by` tag should be removed because it is not declared in the configuration.

### Strategy B - Accept the manual change (update configuration)

Use this when the manual change is valid and should become the new desired state.

Edit `main.tf`:

```hcl
tags = {
  environment = "production"
  managed_by  = "terraform"
  owner       = "training"
  changed_by  = "manual"
}
```

Then run:

```bash
terraform fmt
terraform validate
terraform plan
```

The plan should no longer propose reverting those tag values. Apply only if the plan is correct:

```bash
terraform apply
```

**Teaching point:** If a manual change is approved, update the Terraform configuration so the desired state records that decision. Otherwise, a later plan may try to undo it.

### Strategy C - Refresh-only: update Terraform state to reflect Azure

Use this when you intentionally want Terraform's state to record the real object's current values without changing the remote object.

First inspect the refresh-only plan:

```bash
terraform plan -refresh-only
```

If the state update is appropriate, apply it:

```bash
terraform apply -refresh-only
```

This updates Terraform state from the remote object. It does **not** update the `.tf` configuration files and does **not** make the configuration agree with Azure.

Now run:

```bash
terraform plan
```

Because the configuration still says `training` and omits `changed_by`, Terraform will normally propose changing Azure back to match the configuration.

**Important distinction:**

- `terraform apply -refresh-only` updates state to reflect remote changes.
- It does not permanently accept those changes as desired configuration.
- To retain intentional drift, also update the Terraform configuration (Strategy B), or deliberately manage the relevant attributes using an appropriate design.

## 9. Step 5 - Compare the three strategies

| Situation | Recommended action |
|---|---|
| Someone made an unapproved change | Review plan, then apply configuration to revert it |
| Manual change is approved and should remain | Update `.tf` configuration, then plan and apply |
| You need state to reflect the current remote object | Use `plan -refresh-only`, review, then `apply -refresh-only` |
| You do not understand why the plan changed | Do not apply yet; inspect the plan and investigate |

## 10. Step 6 - Useful drift investigation commands

```bash
# Show current Terraform-managed addresses
terraform state list

# Inspect the resource recorded in state
terraform state show azurerm_resource_group.demo

# Preview normal reconciliation
terraform plan

# Preview state-only refresh
terraform plan -refresh-only

# Apply a reviewed state-only refresh
terraform apply -refresh-only

# Save and inspect a normal execution plan
terraform plan -out=review.tfplan
terraform show review.tfplan
```

Remember that Terraform state is not a complete audit log of every manual action. Use Azure Activity Log and your organization's change-management records to investigate who changed a resource and when.

## 11. Suggested classroom demonstration

1. Ask students to identify the desired tags in `main.tf`.
2. Run `terraform apply` and show the tags in Azure Portal.
3. Change `environment` to `production` in Azure Portal.
4. Run `terraform plan` and ask students to explain the proposed change.
5. Do not apply immediately. Discuss whether the manual change was approved.
6. Demonstrate Strategy A by applying the normal plan, or reset the lab and demonstrate Strategy B.
7. Demonstrate `terraform plan -refresh-only` and explain that it updates state, not configuration.
8. Run a final `terraform plan` to show whether configuration and Azure agree.

For a clean repeat of the drift exercise, change the Azure tag again after the previous strategy has completed.

## 12. Common misunderstandings

**Does `terraform plan` fix drift?**  
No. It reports proposed actions. `terraform apply` performs the selected changes.

**Does refresh-only change Azure?**  
No. Refresh-only updates Terraform state based on the remote object.

**Does refresh-only update the `.tf` file?**  
No. You must edit configuration yourself if the change should become the desired state.

**Will Terraform always detect every kind of change?**  
Not necessarily. Detection depends on provider read behavior, the attributes exposed by the provider, permissions, and resource-specific behavior.

**Is drift always bad?**  
No. Drift is a signal that actual infrastructure differs from declared configuration. Investigate it before deciding whether to revert or accept it.

**Should I run `terraform apply -refresh-only` every time I see drift?**  
No. Review the situation first. A refresh-only operation can record an unapproved change in state, while a normal plan may show how Terraform would reconcile it.

## 13. Cleanup

Destroy the resource group created by this practical:

```bash
terraform destroy
```

Review the destroy plan and enter `yes`.

Verify deletion:

```bash
az group exists --name rg-terraform-drift-demo
```

Expected output:

```text
false
```

If you changed the resource group name in `terraform.tfvars`, use that name in the verification command.

---

## Key takeaway

Terraform drift handling is a decision process:

1. **Detect** the difference with `terraform plan`.
2. **Investigate** why the real infrastructure changed.
3. **Decide** whether configuration or the approved manual change represents the desired state.
4. **Reconcile** by updating configuration and applying, or use refresh-only when the goal is specifically to update state.
5. **Verify** with a fresh plan and by checking Azure.
