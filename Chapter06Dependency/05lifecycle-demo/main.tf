#############################################################
# Terraform lifecycle meta-argument demo
#
# RULE: a resource can have only ONE lifecycle block.
# Uncomment ONE demo block at a time, run it, then comment
# it out again before moving to the next demo.
# (Two lifecycle blocks at once = "Duplicate lifecycle block" error.)
#
# Full step-by-step instructions: README.md
#############################################################

#############################################
# Resource Group
#############################################

resource "azurerm_resource_group" "rg" {
  name     = var.resource_group_name
  location = var.location
}

#############################################
# Storage Account
#############################################

resource "azurerm_storage_account" "demo" {
  name                     = var.storage_account_name
  resource_group_name      = azurerm_resource_group.rg.name
  location                 = azurerm_resource_group.rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  tags = {
    Environment = "Dev"
    Owner       = "Terraform"
  }

  ###########################################################
  # DEMO 0 - Default behaviour (no lifecycle block)
  #
  # Leave every block below commented out.
  # In terraform.tfvars change storage_account_name
  #   lifecycledemo12345  ->  lifecycledemo54321
  # Run: terraform apply
  # Result: OLD account destroyed FIRST, then NEW one created.
  #         Plan shows: -/+ destroy and then create replacement
  ###########################################################

  ###########################################################
  # DEMO 1 - create_before_destroy
  #
  # Uncomment the block below.
  # In terraform.tfvars change storage_account_name
  #   lifecycledemo54321  ->  lifecycledemo12345 (or any new name)
  # Run: terraform apply
  # Result: NEW account created FIRST, then OLD one destroyed.
  #         Plan shows: +/- create replacement and then destroy
  ###########################################################

  # lifecycle {
  #   create_before_destroy = true
  # }

  ###########################################################
  # DEMO 2 - prevent_destroy
  #
  # Uncomment the block below.
  # Run: terraform destroy
  # Result: Terraform REFUSES with
  #         "Instance cannot be destroyed"
  # Also try changing storage_account_name -> also refused,
  # because a rename needs destroy + create.
  ###########################################################

  # lifecycle {
  #   prevent_destroy = true
  # }

  ###########################################################
  # DEMO 3 - ignore_changes
  #
  # Step A (block still commented out):
  #   Azure Portal -> Storage Account -> Tags
  #   Add CostCenter = IT -> Save
  #   Run: terraform plan
  #   Result: Terraform wants to REMOVE CostCenter (drift).
  #
  # Step B: uncomment the block below.
  #   Run: terraform plan
  #   Result: "No changes." Terraform ignores tag edits.
  ###########################################################

  # lifecycle {
  #   ignore_changes = [
  #     tags
  #   ]
  # }
}
