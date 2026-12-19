# versions.tf
# -----------------------------------------------------------------------------
# This block is what `terraform init` reads FIRST.
# It tells init which providers (plugins) to download, and from where.
# Both providers below work entirely on your laptop - no cloud account needed.
# -----------------------------------------------------------------------------

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    # Creates / manages files on the local disk
    local = {
      source  = "hashicorp/local"   # => registry.terraform.io/hashicorp/local
      version = "~> 2.5"            # any 2.5.x or later 2.x
    }

    # Generates random values (we use it for a random team name)
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}
