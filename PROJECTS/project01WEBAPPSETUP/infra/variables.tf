variable "project" {
  type    = string
  default = "project01webappsetup"
}
variable "location" {
  type    = string
  default = "Central India"
}
variable "environment" {
  type    = string
  default = "dev"
}
variable "sql_admin_username" {
  type    = string
  default = "libadmin"
}
variable "sql_database_name" {
  type    = string
  default = "LibraryDb"
}
variable "app_service_sku" {
  type    = string
  default = "B1"
}
variable "sql_max_size_gb" {
  type    = number
  default = 2
}
variable "openlibrary_contact_email" {
  type        = string
  description = "Contact email used in the Open Library API User-Agent."
}
