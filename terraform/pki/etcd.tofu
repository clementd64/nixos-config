locals {
  etcd_members = {
    corneria = {
      dns_names    = ["corneria.k8s.as212625.net"]
      ip_addresses = ["2a0c:b641:2b0:101:fc28:4d9:5855:7fb6"]
    }
  }

  etcd_clients = toset(["kube-apiserver"])
}

# CA

resource "tls_private_key" "etcd_ca" {
  algorithm = "ED25519"
}

resource "tls_cert_request" "etcd_ca" {
  private_key_pem = tls_private_key.etcd_ca.private_key_pem

  subject {
    common_name  = "etcd"
    organization = "AS212625"
  }
}

resource "tls_locally_signed_cert" "etcd_ca" {
  cert_request_pem   = tls_cert_request.etcd_ca.cert_request_pem
  ca_private_key_pem = tls_private_key.root.private_key_pem
  ca_cert_pem        = tls_self_signed_cert.root.cert_pem

  is_ca_certificate     = true
  set_subject_key_id    = true
  validity_period_hours = 10 * 365 * 24
  allowed_uses          = ["cert_signing", "crl_signing", "digital_signature"]
}

# Peer

resource "tls_private_key" "etcd_peer_ca" {
  algorithm = "ED25519"
}

resource "tls_cert_request" "etcd_peer_ca" {
  private_key_pem = tls_private_key.etcd_peer_ca.private_key_pem

  subject {
    common_name  = "etcd peer"
    organization = "AS212625"
  }
}

resource "tls_locally_signed_cert" "etcd_peer_ca" {
  cert_request_pem   = tls_cert_request.etcd_peer_ca.cert_request_pem
  ca_private_key_pem = tls_private_key.etcd_ca.private_key_pem
  ca_cert_pem        = tls_locally_signed_cert.etcd_ca.cert_pem

  is_ca_certificate     = true
  set_subject_key_id    = true
  validity_period_hours = 5 * 365 * 24
  allowed_uses          = ["cert_signing", "crl_signing", "digital_signature"]
}

resource "tls_private_key" "etcd_peer" {
  for_each = local.etcd_members

  algorithm = "ED25519"
}

resource "tls_cert_request" "etcd_peer" {
  for_each = local.etcd_members

  private_key_pem = tls_private_key.etcd_peer[each.key].private_key_pem
  dns_names       = each.value.dns_names
  ip_addresses    = each.value.ip_addresses

  subject {
    common_name  = "etcd-${each.key}"
    organization = "AS212625"
  }
}

resource "tls_locally_signed_cert" "etcd_peer" {
  for_each = local.etcd_members

  cert_request_pem   = tls_cert_request.etcd_peer[each.key].cert_request_pem
  ca_private_key_pem = tls_private_key.etcd_peer_ca.private_key_pem
  ca_cert_pem        = tls_locally_signed_cert.etcd_peer_ca.cert_pem

  validity_period_hours = 365 * 24
  allowed_uses          = ["digital_signature", "server_auth", "client_auth"]
}

# API

resource "tls_private_key" "etcd_client_server_ca" {
  algorithm = "ED25519"
}

resource "tls_cert_request" "etcd_client_server_ca" {
  private_key_pem = tls_private_key.etcd_client_server_ca.private_key_pem

  subject {
    common_name  = "etcd api"
    organization = "AS212625"
  }
}

resource "tls_locally_signed_cert" "etcd_client_server_ca" {
  cert_request_pem   = tls_cert_request.etcd_client_server_ca.cert_request_pem
  ca_private_key_pem = tls_private_key.etcd_ca.private_key_pem
  ca_cert_pem        = tls_locally_signed_cert.etcd_ca.cert_pem

  is_ca_certificate     = true
  set_subject_key_id    = true
  validity_period_hours = 5 * 365 * 24
  allowed_uses          = ["cert_signing", "crl_signing", "digital_signature"]
}

resource "tls_private_key" "etcd_server" {
  for_each = local.etcd_members

  algorithm = "ED25519"
}

resource "tls_cert_request" "etcd_server" {
  for_each = local.etcd_members

  private_key_pem = tls_private_key.etcd_server[each.key].private_key_pem
  dns_names       = each.value.dns_names
  ip_addresses    = each.value.ip_addresses

  subject {
    common_name  = each.key
    organization = "AS212625"
  }
}

resource "tls_locally_signed_cert" "etcd_server" {
  for_each = local.etcd_members

  cert_request_pem   = tls_cert_request.etcd_server[each.key].cert_request_pem
  ca_private_key_pem = tls_private_key.etcd_client_server_ca.private_key_pem
  ca_cert_pem        = tls_locally_signed_cert.etcd_client_server_ca.cert_pem

  validity_period_hours = 365 * 24
  allowed_uses          = ["digital_signature", "server_auth"]
}

resource "tls_private_key" "etcd_client" {
  for_each = local.etcd_clients

  algorithm = "ED25519"
}

resource "tls_cert_request" "etcd_client" {
  for_each = local.etcd_clients

  private_key_pem = tls_private_key.etcd_client[each.key].private_key_pem

  subject {
    common_name  = each.key
    organization = "AS212625"
  }
}

resource "tls_locally_signed_cert" "etcd_client" {
  for_each = local.etcd_clients

  cert_request_pem   = tls_cert_request.etcd_client[each.key].cert_request_pem
  ca_private_key_pem = tls_private_key.etcd_client_server_ca.private_key_pem
  ca_cert_pem        = tls_locally_signed_cert.etcd_client_server_ca.cert_pem

  validity_period_hours = 365 * 24
  allowed_uses          = ["digital_signature", "client_auth"]
}
