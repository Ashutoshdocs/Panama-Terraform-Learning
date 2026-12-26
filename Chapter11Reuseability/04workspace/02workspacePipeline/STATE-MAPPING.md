# Environment to remote state mapping

| GitHub input | tfvars file | Backend HCL | Azure container | Blob key |
|---|---|---|---|---|
| dev | dev.tfvars | backend-dev.hcl | dev | terraform.tfstate |
| prod | prod.tfvars | backend-prod.hcl | prod | terraform.tfstate |
| psq | psq.tfvars | backend-psq.hcl | psq | terraform.tfstate |

The workflow maps the environment input to exactly one backend file and one variable file.
Do not reuse a backend container between environments.
