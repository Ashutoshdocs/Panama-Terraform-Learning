# -----------------------------------------------------------------------------
# Parallelism demo
#
# 20 independent "jobs". Each job:
#   1. writes   START <unix-time> job-N   to run.log
#   2. sleeps   4 seconds (pretend this is a slow cloud API call)
#   3. writes   END   <unix-time> job-N   to run.log
#
# The jobs have NO dependencies on each other, so the only thing limiting
# how many run at once is Terraform's -parallelism setting (default 10).
#
#   default (10)      -> 20 jobs / 10 at a time = 2 rounds x 4s  = ~8 s
#   -parallelism=5    -> 4 rounds x 4s                           = ~16 s
#   -parallelism=20   -> 1 round  x 4s                           = ~4 s
#
# terraform_data is built into Terraform (1.4+), so no provider download
# and no cloud account are needed.
# -----------------------------------------------------------------------------

terraform {
  required_version = ">= 1.4.0"
}

resource "terraform_data" "job" {
  count = var.job_count

  # local-exec runs on YOUR machine when the resource is created.
  # ": TFPAR_JOB" is a no-op marker so scripts/monitor.sh can count running jobs.
  provisioner "local-exec" {
    command = <<-EOT
      : TFPAR_JOB
      echo "START $(date +%s) job-${count.index}" >> "${path.module}/run.log"
      sleep ${var.sleep_seconds}
      echo "END $(date +%s) job-${count.index}" >> "${path.module}/run.log"
    EOT
  }
}
