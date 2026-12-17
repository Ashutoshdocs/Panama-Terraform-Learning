# ---------- Cluster connection ----------

variable "kubeconfig_path" {
  description = "Path to the kubeconfig file."
  type        = string
  default     = "~/.kube/config"
}

variable "kube_context" {
  description = "Kubeconfig context to deploy to. Leave null to use the current context."
  type        = string
  default     = null
}

# ---------- Application ----------

variable "namespace" {
  description = "Namespace to create for the demo."
  type        = string
  default     = "terraform-demo"
}

variable "app_name" {
  description = "Name used for the Deployment, and as a prefix for the Service and ConfigMap."
  type        = string
  default     = "nginx"

  validation {
    condition     = can(regex("^[a-z]([-a-z0-9]{0,38}[a-z0-9])?$", var.app_name))
    error_message = "app_name must be 1-40 characters: lowercase letters, digits and hyphens, starting with a letter."
  }
}

variable "image" {
  description = "Container image. It must serve on port 8080 as a non-root user."
  type        = string
  default     = "nginx/nginx-unprivileged:1.30-alpine"
}

variable "replicas" {
  description = "Number of pods to run."
  type        = number
  default     = 2

  validation {
    condition     = var.replicas >= 1 && var.replicas <= 10 && floor(var.replicas) == var.replicas
    error_message = "replicas must be a whole number from 1 to 10."
  }
}

variable "service_type" {
  description = "How to expose the app: ClusterIP or NodePort."
  type        = string
  default     = "NodePort"

  validation {
    condition     = contains(["ClusterIP", "NodePort"], var.service_type)
    error_message = "service_type must be ClusterIP or NodePort."
  }
}

# ---------- Web page ----------

variable "page_message" {
  description = "Message shown on the demo web page."
  type        = string
  default     = "Hello from Terraform!"
}

variable "page_color" {
  description = "Background colour of the demo web page, as a hex code."
  type        = string
  default     = "#326ce5"

  validation {
    condition     = can(regex("^#[0-9a-fA-F]{6}$", var.page_color))
    error_message = "page_color must be a six-digit hex code such as #326ce5."
  }
}
