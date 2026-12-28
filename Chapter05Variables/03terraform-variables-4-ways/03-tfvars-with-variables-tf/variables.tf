# Declared here WITH defaults...
variable "filename" {
  type    = string
  default = "variables-tf.txt"
}

variable "content" {
  type    = string
  default = "Value came from the default in variables.tf"
}
