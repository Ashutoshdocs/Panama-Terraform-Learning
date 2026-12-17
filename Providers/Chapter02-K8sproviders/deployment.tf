resource "kubernetes_deployment_v1" "web" {
  metadata {
    name      = var.app_name
    namespace = kubernetes_namespace_v1.demo.metadata[0].name
    labels    = local.labels
  }

  spec {
    replicas = var.replicas

    selector {
      match_labels = local.selector_labels
    }

    # Start a new pod before stopping an old one, so updates have no downtime.
    strategy {
      type = "RollingUpdate"

      rolling_update {
        max_surge       = 1
        max_unavailable = 0
      }
    }

    template {
      metadata {
        labels = local.labels

        # Changes whenever the page or nginx config changes, which triggers a rollout.
        annotations = {
          "checksum/config" = sha256(jsonencode(local.config_files))
        }
      }

      spec {
        automount_service_account_token = false

        security_context {
          run_as_non_root = true

          seccomp_profile {
            type = "RuntimeDefault"
          }
        }

        container {
          name  = "nginx"
          image = var.image

          port {
            name           = "http"
            container_port = local.container_port
          }

          resources {
            requests = {
              cpu    = "25m"
              memory = "32Mi"
            }
            limits = {
              cpu    = "200m"
              memory = "128Mi"
            }
          }

          # Not ready: the pod stops receiving traffic.
          readiness_probe {
            http_get {
              path = "/healthz"
              port = "http"
            }
            period_seconds = 5
          }

          # Not live: the container is restarted.
          liveness_probe {
            http_get {
              path = "/healthz"
              port = "http"
            }
            initial_delay_seconds = 5
            period_seconds        = 10
          }

          security_context {
            allow_privilege_escalation = false
            read_only_root_filesystem  = true

            capabilities {
              drop = ["ALL"]
            }
          }

          volume_mount {
            name       = "page"
            mount_path = "/usr/share/nginx/html"
            read_only  = true
          }

          volume_mount {
            name       = "server-config"
            mount_path = "/etc/nginx/conf.d"
            read_only  = true
          }

          # nginx needs somewhere to write its PID and temp files.
          volume_mount {
            name       = "tmp"
            mount_path = "/tmp"
          }
        }

        volume {
          name = "page"

          config_map {
            name = kubernetes_config_map_v1.web.metadata[0].name

            items {
              key  = "index.html"
              path = "index.html"
            }
          }
        }

        volume {
          name = "server-config"

          config_map {
            name = kubernetes_config_map_v1.web.metadata[0].name

            items {
              key  = "default.conf"
              path = "default.conf"
            }
          }
        }

        volume {
          name = "tmp"
          empty_dir {}
        }
      }
    }
  }

  timeouts {
    create = "3m"
    update = "3m"
  }
}
