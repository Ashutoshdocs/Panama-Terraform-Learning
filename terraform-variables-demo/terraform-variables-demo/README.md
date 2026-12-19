# Terraform Demo: Ways to Provide Variable Values (and Which One Wins)

Two hands-on parts, run entirely on your laptop. They use no providers and no
cloud account, only variables and outputs.

| Part | Folder | Proves |
|---|---|---|
| 1 | `01-each-method/` | All 8 ways to give a variable a value, plus complex types and secrets |
| 2 | `02-precedence/` | When several sources set the same variable, which one wins |

## Quick start

```bash
unzip terraform-variables-demo.zip
cd terraform-variables-demo
chmod +x scripts/*.sh

./scripts/methods-demo.sh        # Part 1 (asks you to type one value)
./scripts/precedence-demo.sh     # Part 2
./scripts/cleanup.sh             # reset

# Non-stop versions:
AUTO=1 ./scripts/methods-demo.sh
AUTO=1 ./scripts/precedence-demo.sh
```

You need Terraform 1.5+ and bash (macOS, Linux, WSL or Git Bash). For
PowerShell, see the syntax table below and run the commands by hand.

```
terraform-variables-demo/
├── 01-each-method/
│   ├── variables.tf          ← 10 variables, one per method
│   ├── main.tf               ← outputs show each value + where it came from
│   ├── terraform.tfvars      ← auto-loaded
│   ├── terraform.tfvars.json ← auto-loaded (JSON)
│   ├── extra.auto.tfvars     ← auto-loaded (*.auto.tfvars)
│   └── custom.tfvars         ← only with -var-file
├── 02-precedence/
│   ├── main.tf               ← ONE variable "color"
│   └── sources/              ← the same variable set in 5 different files
└── scripts/
    ├── methods-demo.sh
    ├── precedence-demo.sh
    └── cleanup.sh
```

---

# Theory

## 1. Declaring vs assigning

**Declaring** a variable (in a `.tf` file) creates an input to your configuration:

```hcl
variable "server_name" {
  type        = string
  description = "Name of the server"
  default     = "web-01"      # optional
  sensitive   = false         # optional: hide in CLI output
  validation {                # optional: reject bad values
    condition     = length(var.server_name) > 3
    error_message = "Name must be longer than 3 characters."
  }
}
```

**Assigning** a value is done from *outside* the code, and there are 8 ways
to do it. Use the variable in code as `var.server_name`.

## 2. The 8 ways to assign a value

| # | Method | Example | Loaded |
|---|---|---|---|
| 1 | `default` in the variable block | `default = "web-01"` | Always (fallback) |
| 2 | `terraform.tfvars` | `server_name = "web-02"` | Automatically |
| 3 | `terraform.tfvars.json` | `{"server_name": "web-03"}` | Automatically |
| 4 | `*.auto.tfvars` / `*.auto.tfvars.json` | `prod.auto.tfvars` | Automatically, alphabetical order |
| 5 | `-var-file=FILE` | `terraform apply -var-file=prod.tfvars` | Only when passed |
| 6 | `-var 'NAME=VALUE'` | `terraform apply -var 'server_name=web-06'` | Only when passed |
| 7 | Environment variable `TF_VAR_<name>` | `export TF_VAR_server_name=web-07` | Automatically, if set in the shell |
| 8 | Interactive prompt | Terraform asks `var.server_name  Enter a value:` | Only if no other value exists and input is allowed |

**File naming matters.** Only the exact names `terraform.tfvars` /
`terraform.tfvars.json` and names ending in `.auto.tfvars` /
`.auto.tfvars.json` load on their own. Any other name, such as `dev.tfvars`
or `custom.tfvars`, needs `-var-file`.

## 3. Precedence: who wins? (Part 2 proves this)

When the same variable is set in several places, Terraform loads them in this
order, and **later sources override earlier ones**:

```
 lowest ┌─────────────────────────────────────────────┐
        │ 1. default in the variable block             │
        │ 2. TF_VAR_<name> environment variable        │
        │ 3. terraform.tfvars                          │
        │ 4. terraform.tfvars.json                     │
        │ 5. *.auto.tfvars / *.auto.tfvars.json        │  (alphabetical: z beats a)
        │ 6. -var and -var-file on the command line    │  (in the order typed: last wins)
highest └─────────────────────────────────────────────┘
```

Two surprises students usually get wrong:

- **An environment variable is *weaker* than `terraform.tfvars`.** If a value
  in `TF_VAR_` seems "ignored", check the tfvars files.
- **`-var` does not automatically beat `-var-file`.** They are equal, so
  the one typed **last** wins (Part 2, steps 8 and 9).

The interactive prompt never competes. It only appears when **no** source gave a value.

## 4. Environment variables in detail

Terraform reads two kinds of environment variables:

**a) `TF_VAR_<name>`** sets a *variable value*:

| Shell | Syntax |
|---|---|
| bash / zsh | `export TF_VAR_server_name="web-01"` |
| PowerShell | `$env:TF_VAR_server_name = "web-01"` |
| Windows cmd | `set TF_VAR_server_name=web-01` |
| Remove it (bash) | `unset TF_VAR_server_name` |

- The part after `TF_VAR_` must match the variable name **exactly**, including case.
- Complex types use HCL syntax inside the string:
  ```bash
  export TF_VAR_tags='{ team = "devops", owner = "student" }'   # map
  export TF_VAR_zones='["a", "b", "c"]'                          # list
  ```
- This is the usual way to pass **secrets** (passwords, tokens), so they never
  sit in a `.tf` or `.tfvars` file that could be committed to Git.

**b) Settings that change how the Terraform CLI behaves** (not variable values):

| Variable | Purpose | Example |
|---|---|---|
| `TF_LOG` | Debug logging level: `TRACE`, `DEBUG`, `INFO`, `WARN`, `ERROR` | `export TF_LOG=DEBUG` |
| `TF_LOG_PATH` | Write the log to a file | `export TF_LOG_PATH=./terraform.log` |
| `TF_INPUT` | `0` turns off interactive prompts (like `-input=false`) | `export TF_INPUT=0` |
| `TF_CLI_ARGS` / `TF_CLI_ARGS_<command>` | Add default flags to commands | `export TF_CLI_ARGS_plan="-var-file=dev.tfvars"` |

**c) Provider credentials** are read by the *provider*, not by Terraform itself,
for example `AWS_ACCESS_KEY_ID`, `ARM_CLIENT_ID` or `GOOGLE_APPLICATION_CREDENTIALS`.
Same benefit: no credentials in code.

## 5. Sensitive values: hidden is not encrypted

`sensitive = true` only hides the value in `plan`/`apply` output. The value
is still readable with `terraform output -raw NAME`, and it is stored in
**plain text in the state file** whenever a resource or output uses it.
Part 1, step 7 proves this. Protect state with a remote, encrypted backend.

## 6. Common errors

| Message | Cause |
|---|---|
| `No value for required variable` | No default, no source set it, and prompts are off (`-input=false` / `TF_INPUT=0` / CI) |
| `Value for undeclared variable` | `-var` set a name with no `variable` block. A tfvars file only gives a **warning** for this |
| `Invalid value for input variable` | Wrong type, e.g. a string passed to a `map(string)` |

---

# Workflow

## Part 1: each method (`01-each-method/`)

```bash
cd 01-each-method
terraform init

# Only automatic sources, prompts off -> errors list what is still missing
terraform plan -input=false

# Environment variables (methods 7, 9, 10)
export TF_VAR_from_env="I came from the TF_VAR_from_env environment variable"
export TF_VAR_tags='{ team = "devops", owner = "student" }'
export TF_VAR_db_password='S3cr3t-Passw0rd'

# Command-line methods (5 and 6); Terraform PROMPTS for from_prompt (8)
terraform apply -auto-approve \
  -var-file=custom.tfvars \
  -var 'from_cli_var=I came from -var on the command line'

terraform output                    # each value names its source
terraform output -raw db_password   # sensitive, but readable on purpose
```

Expected `terraform output` (layout may differ slightly):

```
db_password = <sensitive>
values = {
  "1_default"          = "I came from the DEFAULT in variables.tf"
  "2_terraform_tfvars" = "I came from terraform.tfvars (auto-loaded)"
  "3_tfvars_json"      = "I came from terraform.tfvars.json (auto-loaded, JSON syntax)"
  "4_auto_tfvars"      = "I came from extra.auto.tfvars (auto-loaded)"
  "5_var_file_flag"    = "I came from custom.tfvars via -var-file"
  "6_var_flag"         = "I came from -var on the command line"
  "7_TF_VAR_env"       = "I came from the TF_VAR_from_env environment variable"
  "8_prompt"           = "<whatever you typed>"
  "9_map_from_env"     = { "owner" = "student", "team" = "devops" }
}
```

## Part 2: precedence (`02-precedence/`)

The script reads the value with `terraform console`, which loads variables
exactly like `plan` and `apply` but needs no state:

```bash
echo 'var.color' | terraform console
```

| Step | Sources present | Winner |
|---|---|---|
| 1 | default | `1 - default in variables block` |
| 2 | + `TF_VAR_color` | `2 - TF_VAR_color environment variable` |
| 3 | + `terraform.tfvars` | `3 - terraform.tfvars` |
| 4 | + `terraform.tfvars.json` | `4 - terraform.tfvars.json` |
| 5 | + `a.auto.tfvars` | `5 - a.auto.tfvars` |
| 6 | + `z.auto.tfvars` | `6 - z.auto.tfvars` |
| 7 | + `-var-file=sources/custom.tfvars` | `7 - custom.tfvars via -var-file` |
| 8 | `-var-file=... -var 'color=...'` | `8 - -var on the command line` |
| 9 | `-var 'color=...' -var-file=...` | `7 - custom.tfvars via -var-file` |

## Which method should I use?

| Situation | Recommended |
|---|---|
| A sensible value for everyone | `default` |
| Values for this one project | `terraform.tfvars` |
| One file per environment | `dev.tfvars`, `prod.tfvars` + `-var-file` |
| Secrets and credentials | `TF_VAR_` environment variables, or a secrets manager in CI |
| Quick one-off override | `-var` |
| Values generated by other tools | `*.auto.tfvars.json` |
| CI/CD pipelines | `-var-file` / `TF_VAR_`, with `-input=false` so nothing waits for a prompt |

## Classroom questions

1. You set `TF_VAR_region=us-east-1`, but Terraform uses `eu-west-1`. Where would you look first?
2. Why is `dev.tfvars` not loaded unless you pass `-var-file`?
3. Which wins, `-var` or `-var-file`?
4. Is a `sensitive` variable safe in the state file?
5. Why should CI pipelines use `-input=false`?
