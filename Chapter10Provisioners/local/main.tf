resource "azurerm_resource_group" "rg" {
  name     = var.resource_group_name
  location = var.location
}

resource "azurerm_public_ip" "pip" {
  name                = var.public_ip_name
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  allocation_method = "Static"
  sku               = "Standard"
}

# terraform_data is built into Terraform. It avoids needing the older
# null_resource and the separate hashicorp/null provider for this demo.
resource "terraform_data" "log_details" {
  input = {
    resource_group_name = azurerm_resource_group.rg.name
    public_ip_name      = azurerm_public_ip.pip.name
    public_ip_address   = azurerm_public_ip.pip.ip_address
  }

  # Re-run the local-exec provisioner if the Public IP address changes.
  triggers_replace = [
    azurerm_public_ip.pip.ip_address
  ]

  provisioner "local-exec" {
    # This practical targets Windows PowerShell. Use "pwsh" if PowerShell 7
    # is installed and the executable is available in PATH.
    interpreter = ["PowerShell", "-NoProfile", "-Command"]

    command = <<-EOT
      $ErrorActionPreference = "Stop"

      @(
        "=========================="
        "Terraform Local Exec Log"
        "=========================="
        "Resource Group : ${self.input.resource_group_name}"
        "Public IP Name : ${self.input.public_ip_name}"
        "Public IP      : ${self.input.public_ip_address}"
        "Created On     : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
      ) | Set-Content -Path "terraform-log.txt" -Encoding UTF8

      Write-Host "Local-exec completed. Log written to terraform-log.txt"
    EOT
  }
}
