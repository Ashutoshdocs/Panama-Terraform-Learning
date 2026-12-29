output "resource_group_name" { value = azurerm_resource_group.rg.name }
output "webapp_name" { value = azurerm_linux_web_app.web.name }
output "webapp_url" { value = "https://${azurerm_linux_web_app.web.default_hostname}" }
output "key_vault_name" { value = azurerm_key_vault.kv.name }
output "sql_server_fqdn" { value = azurerm_mssql_server.sql.fully_qualified_domain_name }
output "sql_database_name" { value = azurerm_mssql_database.db.name }

# The app workflow uses this to confirm that the upgraded infrastructure is in place.
output "flask_secret_name" { value = azurerm_key_vault_secret.flask_secret.name }
