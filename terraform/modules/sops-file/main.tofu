variable "filename" {
  type = string

  validation {
    condition     = can(regex("\\.(json|ya?ml)$", lower(var.filename)))
    error_message = "filename must end in .json, .yaml, or .yml."
  }
}

variable "content" {
  type      = any
  sensitive = true
}

locals {
  filename    = abspath(var.filename)
  output_type = endswith(lower(var.filename), ".json") ? "json" : "yaml"
  content = (
    local.output_type == "json"
    ? jsonencode(var.content)
    : join(
      "---\n",
      can(keys(var.content))
      ? [yamlencode(var.content)]
      : [for document in var.content : yamlencode(document)]
    )
  )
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
      OUTPUT_TYPE = local.output_type
    }

    command = <<-EOT
      set -eu
      umask 077
      encrypted=$(mktemp "$DESTINATION.XXXXXX")
      trap 'rm -f "$encrypted"' EXIT
      printf '%s' "$SECRET" | sops --encrypt \
        --filename-override "$DESTINATION" \
        --input-type "$OUTPUT_TYPE" --output-type "$OUTPUT_TYPE" /dev/stdin > "$encrypted"
      mv "$encrypted" "$DESTINATION"
    EOT
  }
}
