data "azurerm_client_config" "current" {}

resource "random_string" "suffix" {
  length  = 6
  upper   = false
  special = false
}

resource "random_password" "sql_admin" {
  length  = 28
  special = true
}

# Signs login sessions. Generated once and kept in Key Vault.
resource "random_password" "flask_secret" {
  length  = 64
  special = false
}

locals {
  name = "${var.project}-${var.environment}-${random_string.suffix.result}"

  tags = {
    project     = var.project
    environment = var.environment
    managed_by  = "terraform"
  }
}

# -----------------------------
# Resource Group
# -----------------------------

resource "azurerm_resource_group" "rg" {
  name     = "rg-${local.name}"
  location = var.location
  tags     = local.tags
}

# -----------------------------
# Virtual Network
# -----------------------------

resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-${local.name}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  address_space       = ["10.20.0.0/16"]
  tags                = local.tags
}

# Web App VNet Integration Subnet
resource "azurerm_subnet" "webapp_integration" {
  name                 = "snet-webapp-integration"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.20.1.0/24"]

  delegation {
    name = "appservice-delegation"

    service_delegation {
      name = "Microsoft.Web/serverFarms"

      actions = [
        "Microsoft.Network/virtualNetworks/subnets/action"
      ]
    }
  }
}

# Private Endpoint Subnet
resource "azurerm_subnet" "private_endpoints" {
  name                 = "snet-private-endpoints"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.20.2.0/24"]

  private_endpoint_network_policies = "Disabled"
}

# -----------------------------
# Azure SQL Server
# -----------------------------

resource "azurerm_mssql_server" "sql" {
  name                         = "sql-${local.name}"
  resource_group_name          = azurerm_resource_group.rg.name
  location                     = azurerm_resource_group.rg.location
  version                      = "12.0"
  administrator_login          = var.sql_admin_username
  administrator_login_password = random_password.sql_admin.result
  minimum_tls_version          = "1.2"

  public_network_access_enabled = false

  tags = local.tags
}

# Azure SQL Database - Basic Tier
resource "azurerm_mssql_database" "db" {
  name      = var.sql_database_name
  server_id = azurerm_mssql_server.sql.id

  sku_name    = "Basic"
  max_size_gb = var.sql_max_size_gb

  zone_redundant = false

  tags = local.tags
}

# -----------------------------
# Private DNS Zone
# -----------------------------

resource "azurerm_private_dns_zone" "sql" {
  name                = "privatelink.database.windows.net"
  resource_group_name = azurerm_resource_group.rg.name

  tags = local.tags
}

# Link Private DNS Zone with VNet


resource "azurerm_private_dns_zone_virtual_network_link" "sql" {
  name = "link-${local.name}"

  resource_group_name   = azurerm_resource_group.rg.name
  private_dns_zone_name = azurerm_private_dns_zone.sql.name
  virtual_network_id    = azurerm_virtual_network.vnet.id

  registration_enabled = false
}



# -----------------------------
# SQL Private Endpoint
# -----------------------------

resource "azurerm_private_endpoint" "sql" {
  name                = "pe-sql-${local.name}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  subnet_id           = azurerm_subnet.private_endpoints.id

  private_service_connection {
    name                           = "psc-sql-${local.name}"
    private_connection_resource_id = azurerm_mssql_server.sql.id
    subresource_names              = ["sqlServer"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name = "sql-dns-zone-group"

    private_dns_zone_ids = [
      azurerm_private_dns_zone.sql.id
    ]
  }

  tags = local.tags
}

# -----------------------------
# Azure Key Vault
# -----------------------------

resource "azurerm_key_vault" "kv" {
  name = "kv-${substr(replace(var.project, "-", ""), 0, 8)}-${var.environment}-${random_string.suffix.result}"

  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tenant_id           = data.azurerm_client_config.current.tenant_id

  sku_name = "standard"

  rbac_authorization_enabled = true

  purge_protection_enabled   = false
  soft_delete_retention_days = 7

  tags = local.tags
}

# Terraform identity permission to create secrets
resource "azurerm_role_assignment" "terraform_kv_secrets_officer" {
  scope                = azurerm_key_vault.kv.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

# Azure role assignments take a little while to become active.
# Without this wait, the first run can fail with 403 when writing secrets.
resource "time_sleep" "kv_role_propagation" {
  create_duration = "90s"

  triggers = {
    role_assignment = azurerm_role_assignment.terraform_kv_secrets_officer.id
  }
}

# -----------------------------
# App Service Plan
# -----------------------------

resource "azurerm_service_plan" "plan" {
  name                = "asp-${local.name}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  os_type  = "Linux"
  sku_name = var.app_service_sku

  tags = local.tags
}

# -----------------------------
# Linux Web App
# -----------------------------

resource "azurerm_linux_web_app" "web" {
  name                = "app-${local.name}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  service_plan_id = azurerm_service_plan.plan.id

  https_only = true

  public_network_access_enabled = true

  # Deployments use Microsoft Entra sign-in only, never a publish password.
  webdeploy_publish_basic_authentication_enabled = false
  ftp_publish_basic_authentication_enabled       = false

  identity {
    type = "SystemAssigned"
  }

  site_config {
    always_on = true

    application_stack {
      python_version = "3.12"
    }

    minimum_tls_version = "1.2"
    ftps_state          = "Disabled"
    http2_enabled       = true

    health_check_path                 = "/health"
    health_check_eviction_time_in_min = 10

    app_command_line = "gunicorn --bind=0.0.0.0:8000 --workers 1 --threads 8 --timeout 600 --access-logfile - app:app"
  }

  app_settings = {
    SCM_DO_BUILD_DURING_DEPLOYMENT = "true"
    ENABLE_ORYX_BUILD              = "true"
    KEY_VAULT_URI                  = azurerm_key_vault.kv.vault_uri
    OPENLIBRARY_CONTACT_EMAIL      = var.openlibrary_contact_email
    WEBSITE_RUN_FROM_PACKAGE       = "0"

    # First start waits for Key Vault access and the database.
    WEBSITES_CONTAINER_START_TIME_LIMIT = "600"
  }

  logs {
    application_logs {
      file_system_level = "Information"
    }

    http_logs {
      file_system {
        retention_in_days = 7
        retention_in_mb   = 35
      }
    }
  }

  tags = local.tags

  # VNet integration is managed by the separate resource below. Without this,
  # a later apply would disconnect the app from the private database.
  lifecycle {
    ignore_changes = [virtual_network_subnet_id]
  }
}

# -----------------------------
# Web App VNet Integration
# -----------------------------

resource "azurerm_app_service_virtual_network_swift_connection" "vnet" {
  app_service_id = azurerm_linux_web_app.web.id
  subnet_id      = azurerm_subnet.webapp_integration.id
}

# -----------------------------
# Managed Identity Permissions
# -----------------------------

resource "azurerm_role_assignment" "web_kv_secrets" {
  scope                = azurerm_key_vault.kv.id
  role_definition_name = "Key Vault Secrets User"

  principal_id = azurerm_linux_web_app.web.identity[0].principal_id
}

# -----------------------------
# Key Vault Secrets
# -----------------------------

resource "azurerm_key_vault_secret" "sql_connection" {
  name         = "sql-connection-string"
  key_vault_id = azurerm_key_vault.kv.id

  value = "mssql+pyodbc://${var.sql_admin_username}:${urlencode(random_password.sql_admin.result)}@${azurerm_mssql_server.sql.fully_qualified_domain_name}:1433/${azurerm_mssql_database.db.name}?driver=ODBC+Driver+18+for+SQL+Server&Encrypt=yes&TrustServerCertificate=no"

  depends_on = [
    time_sleep.kv_role_propagation
  ]
}

resource "azurerm_key_vault_secret" "sql_server" {
  name         = "sql-server"
  key_vault_id = azurerm_key_vault.kv.id

  value = azurerm_mssql_server.sql.fully_qualified_domain_name

  depends_on = [
    time_sleep.kv_role_propagation
  ]
}

resource "azurerm_key_vault_secret" "sql_database" {
  name         = "sql-database"
  key_vault_id = azurerm_key_vault.kv.id

  value = azurerm_mssql_database.db.name

  depends_on = [
    time_sleep.kv_role_propagation
  ]
}

resource "azurerm_key_vault_secret" "flask_secret" {
  name         = "flask-secret-key"
  key_vault_id = azurerm_key_vault.kv.id

  value = random_password.flask_secret.result

  depends_on = [
    time_sleep.kv_role_propagation
  ]
}
