# main.tf
# -----------------------------------------------------------------------------
# DECLARATIVE: we describe WHAT should exist (the desired end state),
# not HOW to create it step by step.
#
#   "There should be <server_count> server files, one welcome file,
#    and one random team name."
#
# Terraform works out the steps: create, update, replace or delete.
# -----------------------------------------------------------------------------

# A random two-word name, e.g. "happy-walrus".
# Generated ONCE and then remembered in terraform.tfstate.
resource "random_pet" "team" {
  length = 2
}

# One file per server. Change var.server_count and Terraform will
# add or remove files to match - you never write the add/remove logic.
resource "local_file" "server" {
  count = var.server_count

  filename = "${path.module}/output/server-${count.index + 1}.txt"
  content  = <<-EOT
    server      = ${count.index + 1} of ${var.server_count}
    team        = ${random_pet.team.id}
    environment = ${var.environment}
  EOT
}

# A local module. Its only purpose in this demo is to show that
# `terraform init` also installs modules (.terraform/modules/modules.json).
module "welcome" {
  source = "./modules/welcome"

  team        = random_pet.team.id
  environment = var.environment
}
