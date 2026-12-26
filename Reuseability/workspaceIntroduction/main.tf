# The workspace name is the environment selector.
# Valid examples for this teaching project: dev, prod, psq.
locals {
  environment = terraform.workspace

  # Use a short suffix so globally unique Storage Account naming stays valid.
  workspace_prefix = lower("${var.application_name}${local.environment}${var.location_code}")

  # App Service names are globally unique. Random suffix avoids collisions.
  resource_group_name = "rg-${var.application_name}-${local.environment}-${var.location_code}"
  app_service_plan_name = "asp-${var.application_name}-${local.environment}"
  web_app_name = "web-${var.application_name}-${local.environment}-${random_string.web_suffix.result}"

  # Storage Account names: lowercase letters/numbers only, 3–24 characters.
  storage_account_name = "st${substr(replace(local.workspace_prefix, "-", ""), 0, 13)}${random_string.storage_suffix.result}"

  common_tags = {
    Application = var.application_name
    Environment = local.environment
    ManagedBy   = "Terraform"
    Workspace   = terraform.workspace
    Purpose     = "Terraform workspace teaching demo"
  }
}

# Fail early if someone uses the default workspace or a misspelled workspace.
resource "terraform_data" "workspace_guard" {
  input = local.environment

  lifecycle {
    precondition {
      condition     = contains(["dev", "prod", "psq"], local.environment)
      error_message = "Select one of the supported workspaces: dev, prod, or psq."
    }
  }
}

resource "random_string" "web_suffix" {
  length  = 5
  lower   = true
  upper   = false
  numeric = true
  special = false
}

resource "random_string" "storage_suffix" {
  length  = 5
  lower   = true
  upper   = false
  numeric = true
  special = false
}

resource "azurerm_resource_group" "app" {
  depends_on = [terraform_data.workspace_guard]

  name     = local.resource_group_name
  location = var.location
  tags     = local.common_tags
}

# Small dedicated Basic B1 Linux App Service Plan.
resource "azurerm_service_plan" "app" {
  name                = local.app_service_plan_name
  resource_group_name = azurerm_resource_group.app.name
  location            = azurerm_resource_group.app.location
  os_type             = "Linux"
  sku_name            = var.app_service_sku
  tags                = local.common_tags
}

# Storage account used by the web application to persist form submissions.
resource "azurerm_storage_account" "app" {
  name                     = local.storage_account_name
  resource_group_name      = azurerm_resource_group.app.name
  location                 = azurerm_resource_group.app.location
  account_tier             = "Standard"
  account_replication_type = var.storage_replication_type
  min_tls_version          = "TLS1_2"
  allow_nested_items_to_be_public = false
  tags                     = local.common_tags
}

resource "azurerm_storage_container" "appdata" {
  name                  = "appdata"
  storage_account_id    = azurerm_storage_account.app.id
  container_access_type = "private"
}

resource "azurerm_linux_web_app" "app" {
  name                = local.web_app_name
  resource_group_name = azurerm_resource_group.app.name
  location            = azurerm_resource_group.app.location
  service_plan_id     = azurerm_service_plan.app.id
  https_only          = true

  identity {
    type = "SystemAssigned"
  }

  site_config {
    always_on = true

    application_stack {
      python_version = "3.11"
    }

    app_command_line = "gunicorn --bind=0.0.0.0 --timeout 600 app:app"
  }

  app_settings = {
    "APP_ENVIRONMENT"            = local.environment
    "APP_LOCATION"               = var.location
    "APP_SERVICE_TIER"           = var.app_service_sku
    "STORAGE_ACCOUNT_NAME"       = azurerm_storage_account.app.name
    "STORAGE_ACCOUNT_URL"        = "https://${azurerm_storage_account.app.name}.blob.core.windows.net"
    "STORAGE_CONTAINER_NAME"     = azurerm_storage_container.appdata.name
    "SCM_DO_BUILD_DURING_DEPLOYMENT" = "true"
  }

  tags = local.common_tags
}

# Allow the Web App's managed identity to upload blobs.
# No account key or storage connection string is placed in app settings.
resource "azurerm_role_assignment" "webapp_blob_writer" {
  scope                = azurerm_storage_account.app.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_linux_web_app.app.identity[0].principal_id
}
