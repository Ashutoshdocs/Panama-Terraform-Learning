# Exercise Solutions

1. Add `qa.tfvars`. The same resource configuration accepts the QA inputs; no resource block needs to be rewritten.
2. Add `monitoring = cidrsubnet(var.vnet_cidr, var.subnet_newbits, 3)` to the local map. The subnet resource iterates over `local.subnet_cidrs` using `for_each`, so the new map entry becomes a new subnet instance.
3. Add a `cost_center` variable and include it once in `local.common_tags`. Every resource using `local.all_tags` receives the tag consistently.
4. `name_suffix` is a variable because it is supplied from outside. The full Resource Group/VNet name is a local because it is calculated from inputs.
5. Classification:
   - Azure region: variable.
   - Lowercase environment: local.
   - VNet CIDR: variable.
   - Standard tag map: local.
   - Calculated subnet CIDR: local.

The rule is not that locals are always better. Use variables for choices that should be supplied to the module, and locals for derived values or expressions that should be calculated and reused internally.
