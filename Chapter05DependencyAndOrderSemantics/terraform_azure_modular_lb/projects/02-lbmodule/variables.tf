variable "subscription_id" {
  description = "Azure subscription ID."
  type        = string
}
variable "location" {
  type    = string
  default = "Central India"
}
variable "name_prefix" {
  type    = string
  default = "tfmodlab"
}
