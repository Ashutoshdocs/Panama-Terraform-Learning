#!/usr/bin/env bash
cd "$(dirname "$0")/.." || exit 1
rm -rf .terraform .terraform.lock.hcl terraform.tfstate terraform.tfstate.backup run.log
echo "Demo reset."
