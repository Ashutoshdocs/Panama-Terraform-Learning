# Part 3 (optional) - init with a backend

```bash
cd 03-backend-init
terraform init
cat .terraform/terraform.tfstate     # backend cache: type "local", path "state/demo.tfstate"
terraform apply -auto-approve
ls state/                            # real state lives here now, not ./terraform.tfstate
```

Then change `path = "state/demo.tfstate"` to `path = "state/v2.tfstate"` and run
`terraform plan`. Terraform refuses with a "Backend configuration changed" error
and asks you to run `terraform init -migrate-state` (or `-reconfigure`).

**Teaching point:** whenever the backend, providers, or modules change, you must
re-run `init`. Changing a normal resource argument never needs a new `init`.

Clean up: `rm -rf .terraform .terraform.lock.hcl state`
