resource "random_pet" "server" {
  length = 2
}

# Demonstration only:
# terraform_data stores its input in Terraform state.
# Do NOT use this pattern to store production passwords or credentials.
resource "terraform_data" "database" {
  input = {
    username = var.db_username
    password = var.db_password
  }
}
