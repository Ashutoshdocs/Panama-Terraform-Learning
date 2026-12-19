# -----------------------------------------------------------------------------
# ONE variable, set by EVERY method at once. Whichever value prints is the
# winner. The script adds the sources one at a time from ./sources/.
#
# Read the value without plan/apply/state:
#   echo 'var.color' | terraform console
# (console loads tfvars files, TF_VAR_ env vars, -var and -var-file exactly
#  like plan and apply do)
# -----------------------------------------------------------------------------

terraform {
  required_version = ">= 1.5.0"
}

variable "color" {
  type    = string
  default = "1 - default in variables block"
}

output "color" {
  value = var.color
}
