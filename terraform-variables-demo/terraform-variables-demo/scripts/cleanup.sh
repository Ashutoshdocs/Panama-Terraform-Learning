#!/usr/bin/env bash
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
for d in "$ROOT/01-each-method" "$ROOT/02-precedence"; do
  rm -rf "$d/.terraform" "$d/.terraform.lock.hcl" "$d"/terraform.tfstate*
done
rm -f "$ROOT/02-precedence/terraform.tfvars" "$ROOT/02-precedence/terraform.tfvars.json" \
      "$ROOT"/02-precedence/*.auto.tfvars
echo "Demo reset."
