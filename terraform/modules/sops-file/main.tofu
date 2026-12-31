variable "filename" {
  type        = string
}

variable "content" {
  type        = any
  sensitive   = true
}


locals {
  filename = abspath(var.filename)
  content = join("---\n", can(keys(var.content)) ? [yamlencode(var.content)] : [
    for document in var.content : yamlencode(document)
  ])
}

resource "terraform_data" "file" {
  triggers_replace = {
    content     = sha256(local.content)
    filename    = local.filename
    sops_config = filesha256("${path.module}/../../../.sops.yaml")
  }

  provisioner "local-exec" {
    environment = {
      SECRET      = local.content
      DESTINATION = local.filename
    }

    command = <<-EOT
      set -eu
      umask 077
      encrypted=$(mktemp "$DESTINATION.XXXXXX")
      trap 'rm -f "$encrypted"' EXIT
      printf '%s' "$SECRET" | sops --encrypt \
        --filename-override "$DESTINATION" \
        --input-type yaml --output-type yaml /dev/stdin > "$encrypted"
      mv "$encrypted" "$DESTINATION"
    EOT
  }
}
