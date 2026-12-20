variable "student_name" {
  description = "Name used to demonstrate trigger changes."
  type        = string
  default     = "Terraform Student"
}

variable "run_every_apply" {
  description = "Set true to force the null_resource to be replaced on every apply."
  type        = bool
  default     = false
}

resource "null_resource" "hello" {
  # The null_resource is replaced when a trigger value changes.
  triggers = {
    student_name = var.student_name
    always_run   = var.run_every_apply ? timestamp() : "disabled"
  }

  provisioner "local-exec" {
    command = "echo Hello, ${var.student_name}! The null_resource provisioner ran."
  }
}

output "resource_message" {
  value = "Check the terminal output above to see when null_resource.hello ran."
}
