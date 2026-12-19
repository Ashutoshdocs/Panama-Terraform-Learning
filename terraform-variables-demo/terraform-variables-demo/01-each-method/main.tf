terraform {
  required_version = ">= 1.5.0"
}

# No resources needed - outputs are enough to show the values Terraform received.

output "values" {
  description = "Every variable, showing where its value came from"
  value = {
    "1_default"          = var.from_default
    "2_terraform_tfvars" = var.from_tfvars
    "3_tfvars_json"      = var.from_tfvars_json
    "4_auto_tfvars"      = var.from_auto_tfvars
    "5_var_file_flag"    = var.from_var_file
    "6_var_flag"         = var.from_cli_var
    "7_TF_VAR_env"       = var.from_env
    "8_prompt"           = var.from_prompt
    "9_map_from_env"     = var.tags
  }
}

output "db_password" {
  value     = var.db_password
  sensitive = true # shows <sensitive> unless you ask with: terraform output -raw db_password
}
