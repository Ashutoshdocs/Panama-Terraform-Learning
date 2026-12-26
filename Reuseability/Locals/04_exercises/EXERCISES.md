# Student Exercises – Variables vs Locals

Complete these after Lab 3.

## Exercise 1 – Add a QA environment

Create `qa.tfvars` with:
- environment = "QA"
- application = "Payments"
- location = "Central India"
- location_code = "centralindia"
- owner = "qa-team"
- vnet_cidr = "10.80.0.0/16"
- subnet_newbits = 4

Run `terraform plan -var-file="qa.tfvars"`.

Question: Did you need to edit any resource block?

## Exercise 2 – Add a monitoring subnet

In `locals.subnet_cidrs`, add a fourth key named `monitoring` and calculate it with `cidrsubnet()` using subnet number 3.

Question: Why does the existing subnet resource automatically create the new subnet?

## Exercise 3 – Add a CostCenter tag

Add a `cost_center` input variable, then add it to `local.common_tags`.

Question: Why is it better to define the tag once in locals instead of repeating it in every resource?

## Exercise 4 – Add a naming suffix

Add a variable `name_suffix` and use it in the local Resource Group and VNet names.

Question: Which is the input and which is the derived value?

## Exercise 5 – Variable or local?

Classify these values:
1. Azure region selected by the deployment pipeline.
2. Lowercase version of the environment.
3. VNet CIDR supplied by the network team.
4. A map of standard tags assembled from environment and application inputs.
5. A subnet CIDR calculated from the VNet CIDR.

Suggested answers are in `SOLUTIONS.md`.
