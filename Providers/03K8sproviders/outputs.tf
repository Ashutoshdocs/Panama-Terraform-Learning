output "namespace" {
  description = "Namespace that holds the demo."
  value       = kubernetes_namespace_v1.demo.metadata[0].name
}

output "deployment_name" {
  description = "Name of the Deployment."
  value       = kubernetes_deployment_v1.web.metadata[0].name
}

output "service_name" {
  description = "Name of the Service."
  value       = kubernetes_service_v1.web.metadata[0].name
}

output "node_port" {
  description = "Port opened on every node (null when service_type is ClusterIP)."
  value       = var.service_type == "NodePort" ? kubernetes_service_v1.web.spec[0].port[0].node_port : null
}

output "port_forward_command" {
  description = "Run this, then open http://localhost:8080."
  value       = "kubectl port-forward -n ${kubernetes_namespace_v1.demo.metadata[0].name} service/${kubernetes_service_v1.web.metadata[0].name} 8080:80"
}
