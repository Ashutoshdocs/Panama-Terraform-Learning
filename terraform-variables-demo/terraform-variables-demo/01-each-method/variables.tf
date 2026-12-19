# -----------------------------------------------------------------------------
# One variable per method. Each value says WHERE it came from, so the output
# of `terraform apply` proves every method works.
# -----------------------------------------------------------------------------

# 1. DEFAULT value in the variable block
variable "from_default" {
  type    = string
  default = "I came from the DEFAULT in variables.tf"
}

# 2. terraform.tfvars (loaded automatically)
variable "from_tfvars" {
  type = string
}

# 3. terraform.tfvars.json (loaded automatically, JSON syntax)
variable "from_tfvars_json" {
  type = string
}

# 4. *.auto.tfvars (loaded automatically - any name ending in .auto.tfvars)
variable "from_auto_tfvars" {
  type = string
}

# 5. -var-file=custom.tfvars (only when you pass the flag)
variable "from_var_file" {
  type = string
}

# 6. -var 'name=value' on the command line
variable "from_cli_var" {
  type = string
}

# 7. TF_VAR_<name> environment variable
variable "from_env" {
  type = string
}

# 8. Interactive prompt: no value anywhere, so Terraform ASKS you
variable "from_prompt" {
  type        = string
  description = "Type anything - this proves the interactive prompt"
}

# 9. Complex type (map) through an environment variable - value uses HCL syntax
variable "tags" {
  type = map(string)
}

# 10. A secret through an environment variable (never put secrets in .tf files)
variable "db_password" {
  type      = string
  sensitive = true # hidden in plan/apply output (but still stored in state!)
}
