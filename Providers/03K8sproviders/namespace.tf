resource "kubernetes_namespace_v1" "demo" {
  metadata {
    name   = var.namespace
    labels = local.labels
  }
}
