resource "local_file" "demo" {
  filename = var.filename
  content  = var.content
}
