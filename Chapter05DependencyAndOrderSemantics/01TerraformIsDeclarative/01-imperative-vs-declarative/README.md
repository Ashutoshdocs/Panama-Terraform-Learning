# Part 1 - Imperative vs declarative (5 minutes)

## The imperative way (a script of steps)

```bash
cd 01-imperative-vs-declarative
chmod +x imperative.sh
./imperative.sh 3     # 3 files created
./imperative.sh 3     # run again: every file now has DUPLICATE lines
./imperative.sh 2     # ask for 2: server-3.txt is STILL there
rm -rf output         # clean up
```

Ask the class:

- Why did running the same script twice give a different result?
- Who is supposed to delete `server-3.txt`?
- How much extra code would make this script safe to re-run?

## The declarative way (describe the end state)

```hcl
resource "local_file" "server" {
  count    = var.server_count       # "there should be N files"
  filename = "output/server-${count.index + 1}.txt"
  content  = "..."
}
```

| | Imperative (script) | Declarative (Terraform) |
|---|---|---|
| You write | Steps: create, check, delete | End state: "3 files like this" |
| Run it twice | Duplicates or errors | "No changes" (idempotent) |
| Reduce 3 → 2 | You write delete logic | Terraform deletes 1 file |
| Someone edits a file by hand | Nobody notices | `plan` detects drift and fixes it |
| Memory of what exists | None | `terraform.tfstate` |

Next: `../02-workflow` proves each row of this table.
