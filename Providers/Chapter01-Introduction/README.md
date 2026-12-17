# Introduction to Terraform Providers

## 1. What is a Terraform provider?

A Terraform provider is a plugin that allows Terraform to communicate with an external platform or service.

Terraform itself does not directly know how to create an Azure Virtual Machine, an AWS EC2 instance, or a Kubernetes Deployment. It uses the relevant provider to communicate with that platform's API.

Examples:

| Provider | Used for |
|---|---|
| `hashicorp/azurerm` | Microsoft Azure |
| `hashicorp/aws` | Amazon Web Services |
| `hashicorp/google` | Google Cloud |
| `hashicorp/kubernetes` | Kubernetes |

## 2. How does a provider work?

When you write Terraform configuration, Terraform reads what you want to create. The provider translates the requested operations into API calls to the target platform.

```text
Terraform configuration (main.tf)
              |
              v
         Terraform CLI
              |
              v
       AzureRM provider
              |
              v
          Azure API
              |
              v
     Azure resources
```

For example, when you define an Azure Resource Group using `azurerm`, Terraform uses the AzureRM provider to communicate with Azure.

## 3. Where do we get providers?

Terraform downloads providers from the Terraform Registry:

https://registry.terraform.io/

You can search the Registry for providers such as AzureRM, AWS, Google and Kubernetes.

A provider source address normally follows this format:

```text
namespace/provider-type
```

Example:

```hcl
source = "hashicorp/azurerm"
```

Here:
- `hashicorp` is the publisher namespace.
- `azurerm` is the provider type.

## 4. How do we declare a provider?

Create a file named `main.tf` or `versions.tf`:

```hcl
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
}
```

Understand the two blocks:

### `required_providers`

This block tells Terraform:
- Which provider the project needs.
- Where the provider comes from.
- Which provider versions are acceptable.

### `provider`

This block configures the provider. For AzureRM, `features {}` is a required configuration block.

**Remember:** The version constraint belongs inside `required_providers`, not inside the `provider` block.

## 5. What happens when we run terraform init?

Run:

```bash
terraform init
```

Terraform:
1. Reads the configuration.
2. Finds the required providers.
3. Selects a provider version that satisfies the version constraint.
4. Downloads the provider.
5. Creates or updates `.terraform.lock.hcl`.

The downloaded provider files are stored under `.terraform/`.

## 6. Why do providers have versions?

Providers are updated over time. New releases can contain:
- New resources and features.
- Bug fixes.
- Changes to arguments or behavior.
- Breaking changes in major releases.

A version constraint helps control which releases Terraform is allowed to select.

Example:

```hcl
version = "~> 4.0"
```

This allows compatible versions in the 4.x series, but excludes 5.x.

## 7. What is the provider lock file?

When Terraform initializes a project, it creates:

```text
.terraform.lock.hcl
```

The lock file records the exact provider version selected and checksums used to verify the provider package.

For example:

```text
Version constraint: ~> 4.0
Selected version:   4.x.x
```

The constraint describes the versions allowed. The lock file records the version selected for this project.

Important:
- Commit `.terraform.lock.hcl` to Git.
- Do not commit `.terraform/`.
- Do not edit the lock file manually.

## 8. Useful commands

| Command | Purpose |
|---|---|
| `terraform version` | Displays Terraform and selected provider versions |
| `terraform init` | Initializes the project and downloads required providers |
| `terraform providers` | Shows provider requirements |
| `terraform init -upgrade` | Re-selects providers within the configured constraints and updates the lock file |
| `terraform validate` | Checks the Terraform configuration |

## 9. Hands-on practical

After understanding the theory, open the folder:

```text
Provider-Lock-Demo/
```

Follow the README inside that folder. It demonstrates:
1. Initializing the AzureRM provider.
2. Creating and inspecting the lock file.
3. Changing the required provider version.
4. Understanding the lock-file mismatch.
5. Fixing it with `terraform init -upgrade`.
6. Selecting the earlier version again.

The practical does not create Azure resources and does not require an Azure subscription.

## Key takeaway

A provider is the plugin Terraform uses to communicate with a platform. The `required_providers` block declares the provider and its acceptable versions. The lock file records the exact version selected. Use `terraform init -upgrade` when you intentionally need Terraform to re-select provider versions.
