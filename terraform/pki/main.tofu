variable "passphrase" {
  type      = string
  sensitive = true
}

terraform {
  encryption {
    key_provider "pbkdf2" "sops" {
      passphrase = var.passphrase
    }
    method "aes_gcm" "crypto" {
      keys = key_provider.pbkdf2.sops
    }
    state {
      method   = method.aes_gcm.crypto
      enforced = true
    }
    plan {
      method   = method.aes_gcm.crypto
      enforced = true
    }
  }

  required_providers {
    random = {
      source  = "opentofu/random"
      version = "~> 3.0"
    }
    tls = {
      source  = "opentofu/tls"
      version = "~> 4.0"
    }
  }
}

resource "tls_private_key" "root" {
  algorithm = "ED25519"
}

resource "tls_self_signed_cert" "root" {
  private_key_pem = tls_private_key.root.private_key_pem

  is_ca_certificate     = true
  validity_period_hours = 10 * 365 * 24

  subject {
    common_name  = "AS212625 Root"
    organization = "AS212625"
  }

  allowed_uses = [
    "cert_signing",
    "crl_signing",
    "digital_signature",
  ]
}

output "hosts" {
  value = {
    for host in keys(local.kubernetes_nodes) : host => {
      etcd = {
        server = {
          ca   = tls_locally_signed_cert.etcd_client_server_ca.cert_pem
          cert = tls_locally_signed_cert.etcd_server[host].cert_pem
          key  = tls_private_key.etcd_server[host].private_key_pem
        }
        peer = {
          ca   = tls_locally_signed_cert.etcd_peer_ca.cert_pem
          cert = tls_locally_signed_cert.etcd_peer[host].cert_pem
          key  = tls_private_key.etcd_peer[host].private_key_pem
        }
      }
      kubernetes = {
        encryption-config = {
          apiVersion = "apiserver.config.k8s.io/v1"
          kind       = "EncryptionConfiguration"
          resources = [{
            resources = ["secrets"]
            providers = [
              { secretbox = { keys = [{ name = "key1", secret = random_bytes.kubernetes_encryption.base64 }] } },
              { identity = {} },
            ]
          }]
        }
        ca = {
          cert = tls_locally_signed_cert.kubernetes_ca.cert_pem
          key  = tls_private_key.kubernetes_ca.private_key_pem
        }
        kubelet = {
          ca   = tls_locally_signed_cert.kubernetes_ca.cert_pem
          cert = tls_locally_signed_cert.kubernetes["kubelet-${host}"].cert_pem
          key  = tls_private_key.kubernetes["kubelet-${host}"].private_key_pem
        }
        kube-api-server = {
          ca   = tls_locally_signed_cert.kubernetes_ca.cert_pem
          cert = tls_locally_signed_cert.kubernetes["kube-api-server"].cert_pem
          key  = tls_private_key.kubernetes["kube-api-server"].private_key_pem
        }
        kube-api-server-kubelet-client = {
          ca   = tls_locally_signed_cert.kubernetes_ca.cert_pem
          cert = tls_locally_signed_cert.kubernetes["kube-api-server-kubelet-client"].cert_pem
          key  = tls_private_key.kubernetes["kube-api-server-kubelet-client"].private_key_pem
        }
        kube-api-server-etcd-client = {
          ca   = tls_locally_signed_cert.etcd_client_server_ca.cert_pem
          cert = tls_locally_signed_cert.etcd_client["kube-apiserver"].cert_pem
          key  = tls_private_key.etcd_client["kube-apiserver"].private_key_pem
        }
        kube-controller-manager = {
          ca   = tls_locally_signed_cert.kubernetes_ca.cert_pem
          cert = tls_locally_signed_cert.kubernetes["kube-controller-manager"].cert_pem
          key  = tls_private_key.kubernetes["kube-controller-manager"].private_key_pem
        }
        kube-scheduler = {
          ca   = tls_locally_signed_cert.kubernetes_ca.cert_pem
          cert = tls_locally_signed_cert.kubernetes["kube-scheduler"].cert_pem
          key  = tls_private_key.kubernetes["kube-scheduler"].private_key_pem
        }
        kube-proxy = {
          ca   = tls_locally_signed_cert.kubernetes_ca.cert_pem
          cert = tls_locally_signed_cert.kubernetes["kube-proxy"].cert_pem
          key  = tls_private_key.kubernetes["kube-proxy"].private_key_pem
        }
        service-accounts = {
          key        = tls_private_key.kubernetes_service_accounts.private_key_pem
          public_key = tls_private_key.kubernetes_service_accounts.public_key_pem
        }
      },
      postgresql = {
        ca   = tls_self_signed_cert.postgresql_ca.cert_pem
        cert = tls_locally_signed_cert.postgresql_server.cert_pem
        key  = tls_private_key.postgresql_server.private_key_pem
      }
    }
  }
  sensitive = true
}

output "coredns" {
  value = {
    ca   = tls_locally_signed_cert.kubernetes_ca.cert_pem
    cert = tls_locally_signed_cert.kubernetes["external-coredns"].cert_pem
    key  = tls_private_key.kubernetes["external-coredns"].private_key_pem
  }
  sensitive = true
}
