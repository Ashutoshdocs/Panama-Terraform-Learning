resource "kubernetes_service_v1" "web" {
  metadata {
    name      = "${var.app_name}-service"
    namespace = kubernetes_namespace_v1.demo.metadata[0].name
    labels    = local.labels
  }

  spec {
    type     = var.service_type
    selector = local.selector_labels

    port {
      name        = "http"
      port        = 80
      target_port = "http"
    }
  }
}
