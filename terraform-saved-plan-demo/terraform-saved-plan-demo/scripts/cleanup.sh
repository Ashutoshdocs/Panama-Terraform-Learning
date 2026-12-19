#!/usr/bin/env bash
# Reset the demo to only the original .tf / .tfvars files.
cd "$(dirname "$0")/.." || exit 1
rm -rf .terraform .terraform.lock.hcl terraform.tfstate terraform.tfstate.backup ./*.tfplan student.txt
echo "Demo reset."
