# Terraform Graph & Order Semantics Demo (Azure)

This demo teaches **how Terraform decides the order in which it creates and destroys resources**, and how to **see** that order with `terraform graph`.

The key lesson: **the order you write code in does not matter.** Terraform works out the order from the references between resources.

## Project structure

```
graph-demo/
├── main.tf              # RG, VNet, Subnet, written in the "wrong" order on purpose
├── graph-commands.ps1   # Graph commands for Windows PowerShell
├── graph-commands.sh    # Graph commands for Linux / macOS / Git Bash
└── README.md
```

---

# Part 1: Theory

## 1.1 Terraform is declarative

You describe **what** you want (a resource group, a VNet, a subnet), not **the steps** to build it. Working out the steps, and their order, is Terraform's job.

## 1.2 Order of blocks and files is ignored

Terraform loads **every `.tf` file in the folder** and merges them into one configuration. It doesn't matter:

- which file a resource is in,
- whether a resource is near the top or bottom of a file,
- whether you use a resource before you define it.

In `main.tf`, the subnet is written **first**, even though it needs the VNet and resource group to exist. Terraform still builds it **last**.

## 1.3 The dependency graph (DAG)

Before doing anything, Terraform builds a **dependency graph**: a **Directed Acyclic Graph (DAG)**.

| Term | Meaning in Terraform |
|---|---|
| **Node** | A resource, data source, provider, variable, output, etc. |
| **Edge** (arrow) | "This node depends on that node" |
| **Directed** | Arrows have a direction: A depends on B, not the other way round |
| **Acyclic** | No loops. A can't depend on B if B already depends on A. A loop gives a `Cycle` error |

## 1.4 Where edges come from

| Source | Example | Type |
|---|---|---|
| **A reference** to another resource's attribute | `resource_group_name = azurerm_resource_group.rg.name` | **Implicit** dependency (preferred) |
| A **`depends_on`** list | `depends_on = [azurerm_resource_group.rg]` | **Explicit** dependency (only for hidden relationships) |

For this demo:

```
azurerm_subnet.app_subnet
   ├──> azurerm_virtual_network.vnet   (uses vnet.name)
   └──> azurerm_resource_group.rg      (uses rg.name)

azurerm_virtual_network.vnet
   └──> azurerm_resource_group.rg      (uses rg.name, rg.location)

azurerm_resource_group.rg
   (no dependencies: a root node)
```

## 1.5 Walking the graph: create order

Terraform walks the graph so that **nothing is created before the things it depends on**. This is called a *topological sort*.

```
Step 1:  Resource Group      (depends on nothing)
Step 2:  Virtual Network     (waits for RG)
Step 3:  Subnet              (waits for VNet and RG)
```

## 1.6 Parallelism

Resources that **don't depend on each other** are created **at the same time**. By default Terraform runs up to **10** operations in parallel. You can change this:

```bash
terraform apply -parallelism=1   # one at a time
```

In this demo every resource depends on the one before, so it's a straight chain and nothing runs in parallel. Exercise 3 below adds a second, independent branch so students can see parallelism.

## 1.7 Destroy order is the reverse

When destroying, Terraform **reverses** the edges: a resource is only deleted after everything that depends on it is gone.

```
Step 1:  Subnet
Step 2:  Virtual Network
Step 3:  Resource Group
```

## 1.8 `terraform graph`

`terraform graph` prints the dependency graph in **DOT** format, a text language for describing graphs. **Graphviz** (the `dot` tool) turns DOT text into a picture.

| Command | Shows |
|---|---|
| `terraform graph` | Resources and how they depend on each other (simplified view in recent Terraform versions) |
| `terraform graph -type=plan` | Full plan graph, including providers and internal nodes |
| `terraform graph -type=plan-destroy` | The destroy graph |

**Reading the picture:** each box is a node. An arrow from **A to B** means **A depends on B**, so B is created first.

---

# Part 2: Practical

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) 1.x
- [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli)
- [Graphviz](https://graphviz.org/download/) for the image step
  - Windows: `winget install graphviz` (then open a new terminal)
  - Ubuntu/Debian: `sudo apt install graphviz`
  - macOS: `brew install graphviz`

## Step 1: Log in and set your subscription

```powershell
az login
$env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)
```

```bash
az login
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
```

The azurerm provider v4.x needs a subscription ID. You can instead uncomment `subscription_id` in `main.tf`.

## Step 2: Read the code first

Open `main.tf` and ask the class:

> "The subnet is written first. Will Terraform try to create it first?"

Let them predict, then prove it in the next steps.

## Step 3: Initialise

```bash
terraform init
```

The graph needs `init` first, because Terraform must download the provider to understand the resource types.

## Step 4: Generate the graph

**Windows PowerShell** (or run `.\graph-commands.ps1`):

```powershell
terraform graph

terraform graph | Out-File graph.dot -Encoding ascii

Get-Item graph.dot

Get-Content graph.dot -First 5

dot -Tpng graph.dot -o graph.png
```

**Linux / macOS / Git Bash** (or run `bash graph-commands.sh`):

```bash
terraform graph > graph.dot
head -5 graph.dot
dot -Tpng graph.dot -o graph.png
```

> **Why `-Encoding ascii`?** Windows PowerShell 5.1 saves files as UTF-16 by default when you use `Out-File` or `>`. Graphviz can't read UTF-16 and fails with a syntax error. Saving as ASCII fixes it.

The first lines of `graph.dot` look similar to:

```
digraph G {
  rankdir = "RL";
  node [shape = rect, fontname = "sans-serif"];
  "azurerm_resource_group.rg" [label="azurerm_resource_group.rg"];
  ...
```

Open `graph.png`. You should see arrows from the **subnet** to the **VNet** and the **resource group**, and from the **VNet** to the **resource group**.

## Step 5: Prove the create order with `apply`

```bash
terraform apply
```

Point out the order in the log, which matches the graph rather than the file:

```
azurerm_resource_group.rg: Creating...
azurerm_resource_group.rg: Creation complete after ...
azurerm_virtual_network.vnet: Creating...
azurerm_virtual_network.vnet: Creation complete after ...
azurerm_subnet.app_subnet: Creating...
azurerm_subnet.app_subnet: Creation complete after ...
```

## Step 6: Prove the destroy order

Optionally render the destroy graph first:

```powershell
terraform graph -type=plan-destroy | Out-File graph-destroy.dot -Encoding ascii
dot -Tpng graph-destroy.dot -o graph-destroy.png
```

Then:

```bash
terraform destroy
```

The log shows the reverse order: **Subnet, then VNet, then Resource Group.**

---

# Part 3: Exercises

### Exercise 1: Shuffle the code

Move the three resource blocks into any order, or split them into `rg.tf`, `vnet.tf` and `subnet.tf`. Regenerate the graph.

**Expected:** the graph is identical. File layout and block order don't matter.

### Exercise 2: Break a reference

In the subnet, replace `azurerm_virtual_network.vnet.name` with the plain string `"demo-vnet"`. Regenerate the graph.

**Expected:** the arrow from subnet to VNet **disappears**. On a fresh `apply`, Terraform may try to create the subnet at the same time as the VNet and fail because the VNet doesn't exist yet. Fix it by putting the reference back (best) or adding `depends_on = [azurerm_virtual_network.vnet]`.

**Lesson:** the graph only knows about relationships you express through references or `depends_on`.

### Exercise 3: See parallelism

Add a second subnet that depends only on the VNet:

```hcl
resource "azurerm_subnet" "db_subnet" {
  name                 = "db-subnet"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.2.0/24"]
}
```

Regenerate the graph: both subnets now hang off the VNet as **siblings**. Run `terraform apply` and both subnets start `Creating...` at about the same time. Then try `terraform destroy` followed by `terraform apply -parallelism=1` and compare.

### Exercise 4: Create a cycle

Add `depends_on = [azurerm_subnet.app_subnet]` to the **resource group** and run `terraform validate` or `terraform plan`.

**Expected:** a `Cycle:` error. The RG now depends on the subnet, which already depends on the RG. A DAG can't have loops. Remove the line afterwards.

---

## Quick reference

| Concept | One-line summary |
|---|---|
| Declarative | You say *what*, Terraform works out *how* and *in what order* |
| Code order | Ignored. All `.tf` files in a folder are merged |
| Dependency graph | A DAG of nodes (resources) and edges (dependencies) |
| Implicit dependency | Created by referencing another resource's attribute |
| Explicit dependency | Created by `depends_on`, for hidden relationships only |
| Create order | Dependencies first (topological order) |
| Destroy order | Reverse of create order |
| Parallelism | Independent resources run together, up to 10 by default |
| `terraform graph` | Prints the graph in DOT format; Graphviz renders it |

## Troubleshooting

| Problem | Fix |
|---|---|
| `dot` not recognised | Install Graphviz and open a new terminal so `PATH` updates |
| `syntax error in line 1 near 'ÿþ'` from `dot` | File saved as UTF-16. Use `Out-File graph.dot -Encoding ascii` |
| `terraform graph` errors about providers | Run `terraform init` first |
| `subscription ID could not be determined` | Set `ARM_SUBSCRIPTION_ID` (Step 1) |
| `Cycle:` error | Two resources depend on each other. Remove one of the dependencies |
| `terraform init` can't find provider version `4.78.0` | Change `version` in `main.tf` to `"~> 4.0"` |
