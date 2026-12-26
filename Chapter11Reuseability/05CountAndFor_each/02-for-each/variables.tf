variable "subscription_id" {
  description = "Azure subscription ID used for this demo."
  type        = string
}

variable "name_prefix" {
  description = "Short unique prefix for the resource group names."
  type        = string
  default     = "tf-foreach-demo"
}

variable "environments" {
  description = "Map keys become stable Terraform instance keys; values provide per-environment settings."
  type = map(object({
    location = string
    owner    = string
  }))
  default = {
    dev = {
      location = "Central India"
      owner    = "development"
    }
    qa = {
      location = "West India"
      owner    = "testing"
    }
    prod = {
      location = "Central India"
      owner    = "platform"
    }
  }
}
