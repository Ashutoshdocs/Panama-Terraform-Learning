locals {
  container_port = 8080

  # Labels that tie the Service and Deployment to the pods.
  selector_labels = {
    "app.kubernetes.io/name" = var.app_name
  }

  # Labels put on every object.
  labels = merge(local.selector_labels, {
    "app.kubernetes.io/part-of"    = "k8s-provider-demo"
    "app.kubernetes.io/managed-by" = "terraform"
  })

  # Files mounted into the nginx container.
  config_files = {
    "index.html" = templatefile("${path.module}/templates/index.html.tftpl", {
      message = var.page_message
      color   = var.page_color
    })
    "default.conf" = templatefile("${path.module}/templates/default.conf.tftpl", {
      port = local.container_port
    })
  }
}
