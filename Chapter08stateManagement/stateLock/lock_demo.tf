# DEMONSTRATION ONLY:
# This resource deliberately waits during creation so a second Terraform
# process has time to attempt an operation while the first process holds
# the remote state lock. It does not create an Azure resource.

resource "time_sleep" "lock_demo" {
  create_duration = "90s"

  # A new timestamp makes this resource replaceable for repeated demos.
  triggers = {
    demo_run = timestamp()
  }
}
