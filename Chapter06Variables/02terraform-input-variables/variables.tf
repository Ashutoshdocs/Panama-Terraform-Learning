# Declared with NO default on purpose:
# if no source gives a value, Terraform PROMPTS you for one (Step 1).
variable "filename" {
  description = "Path of the file Terraform should create"
  type        = string
}
