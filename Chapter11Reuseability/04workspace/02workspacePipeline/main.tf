data "azurerm_client_config" "current" {}

resource "random_string" "suffix" {
  length  = 5
  upper   = false
  special = false
}

locals {
  # Environment is supplied by the selected GitHub Actions environment/tfvars file.
  name_prefix = "${var.project_name}-${var.environment}"

  resource_group_name = "rg-${local.name_prefix}"
  plan_name           = "asp-${local.name_prefix}"
  web_app_name        = "${var.app_name_prefix}-${var.environment}-${random_string.suffix.result}"
  storage_name        = lower(replace("${var.project_name}${var.environment}${random_string.suffix.result}", "-", ""))

  common_tags = {
    project     = var.project_name
    environment = var.environment
    managed_by  = "terraform"
    repository  = "Panama-Terraform-Learning"
  }
}

resource "azurerm_resource_group" "app" {
  name     = local.resource_group_name
  location = var.location
  tags     = local.common_tags
}

resource "azurerm_service_plan" "app" {
  name                = local.plan_name
  resource_group_name = azurerm_resource_group.app.name
  location            = azurerm_resource_group.app.location
  os_type             = "Linux"
  sku_name            = var.app_service_sku
  tags                = local.common_tags
}

resource "azurerm_storage_account" "appdata" {
  name                     = local.storage_name
  resource_group_name      = azurerm_resource_group.app.name
  location                 = azurerm_resource_group.app.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  min_tls_version          = "TLS1_2"
  tags                     = local.common_tags
}

resource "azurerm_storage_container" "appdata" {
  name                  = "appdata"
  storage_account_id    = azurerm_storage_account.appdata.id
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
    "SCM_DO_BUILD_DURING_DEPLOYMENT" = "true"
    "ENVIRONMENT_NAME"               = var.environment
    "AZURE_STORAGE_ACCOUNT_URL"      = "https://${azurerm_storage_account.appdata.name}.blob.core.windows.net"
    "AZURE_STORAGE_CONTAINER"        = azurerm_storage_container.appdata.name
  }

  tags = local.common_tags
}

resource "azurerm_role_assignment" "webapp_blob_writer" {
  scope                = azurerm_storage_account.appdata.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_linux_web_app.app.identity[0].principal_id
}
