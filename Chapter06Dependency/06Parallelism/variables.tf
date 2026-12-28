variable "job_count" {
  description = "How many independent resources to create"
  type        = number
  default     = 20
}

variable "sleep_seconds" {
  description = "How long each resource takes to 'create'"
  type        = number
  default     = 4
}
