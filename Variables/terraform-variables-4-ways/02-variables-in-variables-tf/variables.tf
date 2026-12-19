# Declarations + default values live in their own file.

variable "filename" {
  type    = string
  default = "variables-tf.txt"
}

variable "content" {
  type    = string
  default = "Value came from the default in variables.tf"
}
