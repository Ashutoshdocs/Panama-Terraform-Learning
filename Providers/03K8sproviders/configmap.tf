resource "kubernetes_config_map_v1" "web" {
  metadata {
    name      = "${var.app_name}-config"
    namespace = kubernetes_namespace_v1.demo.metadata[0].name
    labels    = local.labels
  }

  data = local.config_files
}
