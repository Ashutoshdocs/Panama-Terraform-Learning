# Terraform Kubernetes Provider Demo

Deploy a small web app to a Kubernetes cluster using only Terraform. Then change it, break it, and watch Terraform and Kubernetes each do their part.

**What you will see:**

- Terraform creating Kubernetes objects and linking them together
- A rolling update with no downtime
- Load balancing across pods
- Terraform finding and undoing a manual change (drift)
- Kubernetes replacing a deleted pod by itself

## Architecture

```text
 You ── terraform apply ──► Kubernetes API
                                │ creates
 ┌──────────── namespace: terraform-demo ──────────────┐
 │                                                     │
 │  Service                 Deployment                 │
 │  nginx-service ────────► nginx                      │
 │  port 80                  ├─ pod (port 8080)        │
 │                           └─ pod (port 8080)        │
 │                                  ▲ mounted as files │
 │                          ConfigMap nginx-config     │
 │                          (web page + nginx config)  │
 └─────────────────────────────────────────────────────┘
```

## Prerequisites

| Tool | Version | Check |
|---|---|---|
| [Terraform](https://developer.hashicorp.com/terraform/install) | 1.3 or newer | `terraform version` |
| [kubectl](https://kubernetes.io/docs/tasks/tools/) | close to your cluster's version | `kubectl version --client` |
| A Kubernetes cluster | any | `kubectl get nodes` |

No cluster yet? With Docker running, create a local one with [kind](https://kind.sigs.k8s.io/):

```bash
kind create cluster --name tf-demo
```

## Quick start

**1. Check which cluster you are pointing at.** Terraform deploys to kubectl's current context unless you set `kube_context`.

```bash
kubectl config current-context
```

**2. Deploy.** Review the plan, then type `yes`. It should say `4 to add`.

```bash
terraform init
terraform apply
```

**3. Verify.** Both pods should be `Running` and `1/1` ready.

```bash
kubectl get all,configmap -n terraform-demo
```

**4. Open the app.** Leave this running and browse to <http://localhost:8080>.

```bash
kubectl port-forward -n terraform-demo service/nginx-service 8080:80
```

Use a second terminal for the walkthrough below.

## Demo walkthrough

The `-var` values below apply to one command only. The next `apply` without them goes back to the defaults. To keep a change, put it in `terraform.tfvars`.

### 1. Change the page with a rolling update

```bash
terraform apply -var='page_message=Version 2 is live' -var='page_color=#0f766e'
```

Terraform updates the ConfigMap and the Deployment. Kubernetes starts each new pod before it stops an old one. To watch, run this in another terminal before you type `yes`:

```bash
kubectl get pods -n terraform-demo --watch
```

Restart the `port-forward` command before you refresh the page, because the pod it was connected to has been replaced.

### 2. Scale up and see load balancing

```bash
terraform apply -var='replicas=4'
```

Send 10 requests from inside the cluster. Each line is the name of the pod that answered:

```bash
kubectl run load-test -n terraform-demo --rm -i --restart=Never --image=busybox:1.36 -- \
  sh -c 'for i in $(seq 10); do wget -qO- http://nginx-service/pod; done'
```

You should see several pod names. `port-forward` can't show this, because it stays connected to a single pod.

### 3. Detect and fix drift

Return to the defaults, then change the cluster without telling Terraform:

```bash
terraform apply
kubectl scale deployment nginx -n terraform-demo --replicas=5
```

Ask Terraform to compare the real cluster with the code:

```bash
terraform plan
```

The plan shows `replicas` going from `5` back to `2`. Run `terraform apply` to fix it.

### 4. Delete a pod

```bash
kubectl delete pod -n terraform-demo -l app.kubernetes.io/name=nginx --wait=false
kubectl get pods -n terraform-demo
```

New pods appear without running Terraform. Terraform manages the Deployment, and Kubernetes keeps the Deployment's pods running.

## Clean up

```bash
terraform destroy
```

This deletes the namespace and everything in it, including anything you added there by hand. If you created the kind cluster for this demo, remove it too:

```bash
kind delete cluster --name tf-demo
```

## Configuration

Every variable is optional. To change some, copy the example file and edit it:

```bash
cp terraform.tfvars.example terraform.tfvars
```

| Variable | Default | Description |
|---|---|---|
| `kubeconfig_path` | `~/.kube/config` | Path to the kubeconfig file |
| `kube_context` | `null` | Context to deploy to. `null` uses the current one |
| `namespace` | `terraform-demo` | Namespace to create |
| `app_name` | `nginx` | Deployment name, and prefix for the Service and ConfigMap |
| `image` | `nginx/nginx-unprivileged:1.30-alpine` | Must serve on port 8080 as a non-root user |
| `replicas` | `2` | Number of pods, 1 to 10 |
| `service_type` | `NodePort` | `NodePort` or `ClusterIP` |
| `page_message` | `Hello from Terraform!` | Message on the web page |
| `page_color` | `#326ce5` | Page background, as a six-digit hex code |

The commands in this README use the default names. If you change `namespace` or `app_name`, adjust them to match.

### Outputs

| Output | Description |
|---|---|
| `namespace` | Namespace that holds the demo |
| `deployment_name` | Name of the Deployment |
| `service_name` | Name of the Service |
| `node_port` | Port opened on every node (`null` for `ClusterIP`) |
| `port_forward_command` | Ready-to-run command to open the app |

## Project files

| File | Purpose |
|---|---|
| `versions.tf` | Terraform and provider versions |
| `providers.tf` | Connection to the cluster |
| `variables.tf` | Inputs, with validation |
| `locals.tf` | Shared labels and rendered config files |
| `namespace.tf`, `configmap.tf`, `deployment.tf`, `service.tf` | One Kubernetes object each |
| `outputs.tf` | Values printed after `apply` |
| `templates/` | Web page and nginx config |
| `terraform.tfvars.example` | Sample settings |

## How it works

- **Creation order.** Objects refer to each other, for example `kubernetes_namespace_v1.demo.metadata[0].name`. Terraform uses these references to create the namespace first, so no `depends_on` is needed.
- **Config changes trigger a rollout.** Kubernetes does not restart pods when a ConfigMap changes. The pod template carries a checksum of the config, so a new page means a new checksum, and that starts a rolling update.
- **Health checks.** `terraform apply` waits until the new pods pass their readiness probe. A bad image makes `apply` fail instead of appearing to work.
- **Locked-down container.** nginx runs as a non-root user with a read-only filesystem, no Linux capabilities and no Kubernetes API token.

## Troubleshooting

| Problem | What to do |
|---|---|
| `connection refused` on `localhost:80`, or `context does not exist` | Terraform can't find your cluster. Check `kubeconfig_path` and `kube_context`, then run `kubectl get nodes` |
| `namespaces "terraform-demo" already exists` | Something else created it. Set a different `namespace`, or destroy the older demo first |
| `apply` times out waiting for the rollout | Run `kubectl describe pods -n terraform-demo` and read the events. The usual cause is an image that can't be pulled |
| `port-forward` says the address is already in use | Use another local port, such as `9090:80`, and open <http://localhost:9090> |
| The NodePort does not open in a browser | Expected on kind and on Docker-based minikube, where nodes sit inside Docker. Use `port-forward` |

## Before using this for real work

This demo keeps its state in a local `terraform.tfstate` file. For a team, use a [remote backend](https://developer.hashicorp.com/terraform/language/backend) with locking. Never commit state files, because they can contain secrets.

## Learn more

- [Kubernetes provider documentation](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs)
- [Terraform tutorials for Kubernetes](https://developer.hashicorp.com/terraform/tutorials/kubernetes)
