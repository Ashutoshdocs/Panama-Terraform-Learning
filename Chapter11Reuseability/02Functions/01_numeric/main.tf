
terraform {
  required_version = ">= 1.4.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0.0, < 5.0.0"
    }
  }
}

provider "azurerm" {
  features {}

  subscription_id = var.subscription_id
}

# ==========================================================
# LOCAL VALUES AND MATHEMATICAL FUNCTIONS
# ==========================================================


locals {

  minimum_workers = 2
  maximum_workers = 6

  # ------------------------------------------------
  # FLOOR: Calculate complete VM capacity groups.
  # ------------------------------------------------

  complete_batches = floor(
    var.application_instances / var.instances_per_vm
  )

  # ------------------------------------------------
  # CEIL: Calculate total VMs required.
  # ------------------------------------------------

  calculated_workers = ceil(
    var.application_instances / var.instances_per_vm
  )

  # ------------------------------------------------
  # MAX: Enforce minimum VM count.
  # ------------------------------------------------

  workers_after_minimum = max(
    local.calculated_workers,
    local.minimum_workers
  )

  # ------------------------------------------------
  # MIN: Enforce maximum VM count.
  # ------------------------------------------------

  selected_workers = min(
    local.workers_after_minimum,
    local.maximum_workers
  )

  # ------------------------------------------------
  # Calculate unused application capacity.
  # ------------------------------------------------

  total_capacity = local.selected_workers * var.instances_per_vm

  remaining_capacity = max(
    local.total_capacity - var.application_instances,
    0
  )

  # ------------------------------------------------
  # Calculate total vCPUs.
  # ------------------------------------------------

  vcpus_per_vm = 2

  total_vcpus = local.selected_workers * local.vcpus_per_vm

  common_tags = {
    Environment = "Demo"
    ManagedBy   = "Terraform"
    Project     = "MathFunctions"
  }
}


# ==========================================================
# RESOURCE GROUP
# ==========================================================

resource "azurerm_resource_group" "rg" {
  name     = var.resource_group_name
  location = var.location

  tags = local.common_tags
}

# ==========================================================
# VIRTUAL NETWORK
# ==========================================================

resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-workers"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  address_space = ["10.0.0.0/16"]

  tags = local.common_tags
}

# ==========================================================
# SUBNET
# ==========================================================

resource "azurerm_subnet" "subnet" {
  name                 = "snet-workers"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name

  address_prefixes = ["10.0.1.0/24"]
}

# ==========================================================
# LINUX VIRTUAL MACHINE SCALE SET
# ==========================================================

resource "azurerm_linux_virtual_machine_scale_set" "workers" {
  name                = "vmss-workers-demo"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  sku      = "Standard_B2s"
  instances = local.selected_workers

  computer_name_prefix = "azworker"

  # Password authentication.

  admin_username                  = var.admin_username
  admin_password                  = var.admin_password
  disable_password_authentication = false

  upgrade_mode = "Manual"

  # OS disk.

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  # Ubuntu 24.04.

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  # Network configuration.

  network_interface {
    name    = "nic-workers"
    primary = true

    ip_configuration {
      name      = "internal"
      primary   = true
      subnet_id = azurerm_subnet.subnet.id
    }
  }

  tags = local.common_tags
}
