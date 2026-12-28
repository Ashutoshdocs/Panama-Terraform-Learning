#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../projects/04-fresh"
terraform destroy
