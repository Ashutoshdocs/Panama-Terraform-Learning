variable "application_name" {
  description = "Name used to identify the demo application."
  type        = string
}

variable "environment" {
  description = "Environment label for the demo."
  type        = string
}

variable "application_version" {
  description = "Demo application version stored in the resource input."
  type        = string
}

variable "replacement_trigger" {
  description = "Change this value to demonstrate automatic resource replacement."
  type        = string
}
