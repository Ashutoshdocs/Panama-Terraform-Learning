#!/usr/bin/env bash
# Resets the whole demo to its original "only .tf files" state.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

for d in "$ROOT/02-workflow" "$ROOT/03-backend-init"; do
  rm -rf "$d/.terraform" "$d/.terraform.lock.hcl" "$d"/terraform.tfstate* \
         "$d/tfplan" "$d/output" "$d/state"
done
rm -rf "$ROOT/01-imperative-vs-declarative/output"

cat > "$ROOT/02-workflow/terraform.tfvars" <<'EOF'
# terraform.tfvars - the "knobs" students change during the demo.
# Terraform loads this file automatically.

server_count = 3
environment  = "dev"
EOF

echo "Demo reset. Only the original .tf files remain."
