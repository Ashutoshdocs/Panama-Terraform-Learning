variable "name_prefix" { type = string }
variable "load_balancer_id" { type = string }
variable "frontend_ip_configuration_name" { type = string }
variable "backend_address_pool_id" { type = string }
variable "vm_nic_ids" {
  description = "Map with exactly the NIC IDs to attach, keyed by VM name."
  type        = map(string)
}
variable "backend_port" {
  type    = number
  default = 30080
}
variable "frontend_port" {
  type    = number
  default = 80
}
