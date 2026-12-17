resource "local_file" "welcome" {
  filename = "${path.module}/output/welcome.txt"
  content  = var.welcome_message
}

data "local_file" "input" {
  filename = "${path.module}/sample-input.txt"
}

resource "local_sensitive_file" "private_note" {
  filename        = "${path.module}/output/private-note.txt"
  content         = var.private_note
  file_permission = "0600"
}
