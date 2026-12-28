#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../projects/04-fresh"
terraform init
terraform fmt -recursive ../../modules .
terraform validate
terraform plan
terraform apply
