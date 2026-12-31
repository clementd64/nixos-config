# CA

resource "tls_private_key" "postgresql_ca" {
  algorithm = "ED25519"
}

resource "tls_self_signed_cert" "postgresql_ca" {
  private_key_pem = tls_private_key.postgresql_ca.private_key_pem

  subject {
    common_name  = "PostgreSQL"
    organization = "AS212625"
  }

  is_ca_certificate     = true
  validity_period_hours = 10 * 365 * 24
  allowed_uses          = ["cert_signing", "crl_signing", "digital_signature"]
}

# Clients

resource "tls_private_key" "postgresql_client_ca" {
  algorithm = "ED25519"
}

resource "tls_cert_request" "postgresql_client_ca" {
  private_key_pem = tls_private_key.postgresql_client_ca.private_key_pem

  subject {
    common_name  = "PostgreSQL Clients"
    organization = "AS212625"
  }
}

resource "tls_locally_signed_cert" "postgresql_client_ca" {
  cert_request_pem   = tls_cert_request.postgresql_client_ca.cert_request_pem
  ca_private_key_pem = tls_private_key.postgresql_ca.private_key_pem
  ca_cert_pem        = tls_self_signed_cert.postgresql_ca.cert_pem

  is_ca_certificate     = true
  set_subject_key_id    = true
  validity_period_hours = 365 * 24
  allowed_uses          = ["cert_signing", "crl_signing", "digital_signature"]
}

# Server

resource "tls_private_key" "postgresql_server" {
  algorithm = "ED25519"
}

resource "tls_cert_request" "postgresql_server" {
  private_key_pem = tls_private_key.postgresql_server.private_key_pem
  dns_names       = ["db.as212625.net"]

  subject {
    common_name  = "db.as212625.net"
    organization = "AS212625"
  }
}

resource "tls_locally_signed_cert" "postgresql_server" {
  cert_request_pem   = tls_cert_request.postgresql_server.cert_request_pem
  ca_private_key_pem = tls_private_key.postgresql_ca.private_key_pem
  ca_cert_pem        = tls_self_signed_cert.postgresql_ca.cert_pem

  validity_period_hours = 365 * 24
  allowed_uses          = ["digital_signature", "server_auth"]
}

module "postgresql_secret" {
  source   = "../modules/sops-file"
  filename = "${path.module}/../../hosts/corneria/secrets/postgresql.json"
  content = {
    ca   = tls_self_signed_cert.postgresql_ca.cert_pem
    cert = tls_locally_signed_cert.postgresql_server.cert_pem
    key  = tls_private_key.postgresql_server.private_key_pem
  }
}

module "postgresql_ca_secret" {
  source   = "../modules/sops-file"
  filename = "${path.module}/../../clusters/corneria/manifests/cert-manager/postgresql.enc.yaml"
  content = [
    {
      apiVersion = "cert-manager.io/v1"
      kind       = "ClusterIssuer"
      metadata = {
        name = "postgresql"
      }
      spec = {
        ca = {
          secretName = "postgresql-ca"
        }
      }
    },
    {
      apiVersion = "v1"
      kind       = "Secret"
      metadata = {
        name = "postgresql-ca"
      }
      type = "kubernetes.io/tls"
      data = {
        "tls.crt" = base64encode("${tls_locally_signed_cert.postgresql_client_ca.cert_pem}${tls_self_signed_cert.postgresql_ca.cert_pem}")
        "tls.key" = base64encode(tls_private_key.postgresql_client_ca.private_key_pem)
      }
    }
  ]
}
