# Terraform Demo: Parallelism (default 10) and How to Change It

**Claim to prove:** by default, Terraform walks the resource graph and runs up
to **10 operations at the same time**. The `-parallelism=N` flag changes that.

The demo uses 20 independent resources that each take 4 seconds to create.
It logs the second each one starts and ends, then calculates the
**peak number running at once**. The demo runs entirely on your laptop with
Terraform's built-in `terraform_data` resource, so you need no provider
download and no cloud account.

## Files

```
terraform-parallelism-demo/
├── main.tf               ← 20 x terraform_data, each runs "sleep 4" via local-exec
├── variables.tf          ← job_count = 20, sleep_seconds = 4
├── .gitignore
└── scripts/
    ├── run-demo.sh       ← runs 4 cases and prints a summary
    ├── analyze.sh        ← reads run.log → peak concurrency + total time
    ├── monitor.sh        ← live "how many are running now" view (second terminal)
    └── cleanup.sh        ← reset
```

**Requirements:** Terraform 1.4+ and a bash shell (macOS, Linux or WSL).
The jobs use `sleep` and `date`, so native Windows `cmd`/PowerShell won't run them.

## Quick start

```bash
unzip terraform-parallelism-demo.zip
cd terraform-parallelism-demo
chmod +x scripts/*.sh

./scripts/run-demo.sh            # pauses before each case
AUTO=1 ./scripts/run-demo.sh     # no pauses (about 1 minute)

# Optional, in a SECOND terminal, while the demo runs:
./scripts/monitor.sh
```

## Expected results

| Case | Command | Peak at once | Time for 20 jobs |
|---|---|---|---|
| A | `terraform apply` (default) | **10** | ~8 s (2 rounds × 4 s) |
| B | `terraform apply -parallelism=5` | 5 | ~16 s (4 rounds) |
| C | `terraform apply -parallelism=20` | 20 | ~4 s (1 round) |
| D | `TF_CLI_ARGS_apply="-parallelism=20" terraform apply` | 20 | ~4 s |

Case A proves the default is 10: twenty jobs could run, but never more than
10 run together. Cases B and C show the flag decreasing and increasing it.

The live monitor during case A shows something like this:

```
15:40:01  running: 10  ##########
15:40:02  running: 10  ##########
15:40:03  running: 10  ##########
15:40:05  running: 10  ##########
15:40:06  running: 10  ##########
15:40:09  running:  0
```

---

## Theory

### What "parallelism" means

Terraform builds a **dependency graph** of all resources. Any node whose
dependencies are finished can start. Parallelism is the **maximum number of
nodes Terraform will work on at the same time**. Think of it as 10 worker
slots: when one job finishes, the next waiting job takes its slot.

- Default: **10**
- It is a **maximum**, not a target. Dependencies still come first: a chain
  `A → B → C` runs one at a time whatever the setting.
- It applies to `plan` (refreshing state), `apply` and `destroy`.

### How to change it

| Method | Example | Scope |
|---|---|---|
| CLI flag | `terraform apply -parallelism=20` | One command |
| Same flag on plan / destroy | `terraform plan -parallelism=20`, `terraform destroy -parallelism=20` | One command |
| Environment variable for one command | `export TF_CLI_ARGS_apply="-parallelism=20"` | Every `apply` in that shell |
| Environment variable for all commands | `export TF_CLI_ARGS="-parallelism=20"` | Adds the flag to *every* command, so use with care (`init` and `fmt` don't accept it) |
| HCP Terraform / Terraform Enterprise | Workspace env var `TFE_PARALLELISM=20` | Remote runs in that workspace |

You **cannot** set parallelism in `.tf` code. It is a run-time option only.

A saved plan works too: `terraform apply -parallelism=20 tfplan`.

### Making it smaller (`-parallelism=1`)

Running with `-parallelism=1` makes Terraform do one thing at a time:

- useful for **debugging** (logs are no longer interleaved)
- useful when an API has strict **rate limits** or a resource type has problems with concurrent changes

The cost is speed. In this demo `-parallelism=1` takes about 80 s instead of 8 s.

### Making it bigger: is more always faster?

Only up to a point.

- Cloud APIs enforce **rate limits**. Too many calls at once cause throttling
  errors (for example HTTP 429) and retries, which can make the run **slower**.
- Speed is also limited by your **graph shape**. If most resources depend on
  each other, a higher number doesn't help.
- Each operation uses CPU and memory on the machine running Terraform.

In practice, people raise it (20–50) for large, flat configurations, such as
many independent DNS records or IAM bindings, and lower it when throttling
appears.

---

## Run it by hand

```bash
terraform init

rm -f run.log
time terraform apply -auto-approve                       # default
./scripts/analyze.sh                                     # PEAK running at once: 10

terraform destroy -auto-approve && rm -f run.log
time terraform apply -auto-approve -parallelism=20
./scripts/analyze.sh                                     # PEAK running at once: 20

terraform destroy -auto-approve && rm -f run.log
TF_CLI_ARGS_apply="-parallelism=5" terraform apply -auto-approve
./scripts/analyze.sh                                     # PEAK running at once: 5
```

Why `destroy` between runs? The provisioner runs only when a resource is
**created**. Once the resources exist, a second apply has nothing to do
(declarative!), so we destroy first to make Terraform create all 20 again.

Try different numbers with variables, for example
`terraform apply -auto-approve -var job_count=30 -var sleep_seconds=2`.

## How `analyze.sh` measures the peak

Every job writes `START <time>` and `END <time>` to `run.log`. The script
sorts all events by time, adds 1 for each START and subtracts 1 for each END,
and reports the highest count reached. That count is the largest number of
jobs running at the same moment.

## Classroom questions

1. With 20 jobs and the default setting, why does it take ~8 s and not ~4 s or ~80 s?
2. If the 20 resources depended on each other in a chain, what would `-parallelism=20` change?
3. Why might `-parallelism=100` be *slower* against a real cloud API?
4. Why can't parallelism be set inside a `.tf` file?
