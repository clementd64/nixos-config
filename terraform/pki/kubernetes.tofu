locals {
  kubernetes_nodes = {
    corneria = {
      dns_names    = ["corneria.k8s.as212625.net"]
      ip_addresses = ["2a0c:b641:2b0:101:fc28:4d9:5855:7fb6", "62.3.50.47"]
    }
  }

  # Include every DNS name/IP used to reach the API server.
  kubernetes_api_dns_names  = ["corneria.k8s.as212625.net"]
  kubernetes_service_ips    = ["fd87:bc31:ed00:c870::1", "172.17.0.1"]
  kubernetes_cluster_domain = "cluster.local"
}

locals {
  kubernetes_certificates = merge({
    admin = {
      common_name  = "admin"
      organization = "system:masters"
      allowed_uses = ["client_auth"]
    }
    k8s_gateway = {
      common_name  = "k8s_gateway"
      organization = "AS212625"
      allowed_uses = ["client_auth"]
    }
    kube-controller-manager = {
      common_name  = "system:kube-controller-manager"
      organization = "system:kube-controller-manager"
      allowed_uses = ["client_auth"]
    }
    kube-scheduler = {
      common_name  = "system:kube-scheduler"
      organization = "system:kube-scheduler"
      allowed_uses = ["client_auth"]
    }
    kube-proxy = {
      common_name  = "system:kube-proxy"
      organization = "system:node-proxier"
      allowed_uses = ["client_auth"]
    }
    kube-api-server = {
      common_name  = "kubernetes"
      organization = "Kubernetes"
      allowed_uses = ["server_auth"]
      dns_names = distinct(concat([
        "localhost",
        "kubernetes",
        "kubernetes.default",
        "kubernetes.default.svc",
        "kubernetes.default.svc.${local.kubernetes_cluster_domain}",
      ], local.kubernetes_api_dns_names))
      ip_addresses = distinct(concat(["127.0.0.1", "::1"], local.kubernetes_service_ips))
    }
    kube-api-server-kubelet-client = {
      common_name  = "system:kubelet-api-client"
      organization = "system:kubelet-api-client"
      allowed_uses = ["client_auth"]
    }
    }, {
    for name, node in local.kubernetes_nodes : "kubelet-${name}" => {
      common_name  = "system:node:${name}"
      organization = "system:nodes"
      allowed_uses = ["client_auth", "server_auth"]
      dns_names    = node.dns_names
      ip_addresses = node.ip_addresses
    }
  })
}

# CA

resource "tls_private_key" "kubernetes_ca" {
  algorithm = "ED25519"
}

resource "tls_cert_request" "kubernetes_ca" {
  private_key_pem = tls_private_key.kubernetes_ca.private_key_pem

  subject {
    common_name  = "Kubernetes"
    organization = "AS212625"
  }
}

resource "tls_locally_signed_cert" "kubernetes_ca" {
  cert_request_pem   = tls_cert_request.kubernetes_ca.cert_request_pem
  ca_private_key_pem = tls_private_key.root.private_key_pem
  ca_cert_pem        = tls_self_signed_cert.root.cert_pem

  is_ca_certificate     = true
  set_subject_key_id    = true
  validity_period_hours = 5 * 365 * 24
  allowed_uses          = ["cert_signing", "crl_signing", "digital_signature"]
}

# Certificates

resource "tls_private_key" "kubernetes" {
  for_each = local.kubernetes_certificates

  algorithm = "ED25519"
}

resource "tls_cert_request" "kubernetes" {
  for_each = local.kubernetes_certificates

  private_key_pem = tls_private_key.kubernetes[each.key].private_key_pem
  dns_names       = try(each.value.dns_names, [])
  ip_addresses    = try(each.value.ip_addresses, [])

  subject {
    common_name  = each.value.common_name
    organization = each.value.organization
  }
}

resource "tls_locally_signed_cert" "kubernetes" {
  for_each = local.kubernetes_certificates

  cert_request_pem   = tls_cert_request.kubernetes[each.key].cert_request_pem
  ca_private_key_pem = tls_private_key.kubernetes_ca.private_key_pem
  ca_cert_pem        = tls_locally_signed_cert.kubernetes_ca.cert_pem

  validity_period_hours = 365 * 24
  allowed_uses          = concat(["digital_signature"], each.value.allowed_uses)
}

# Service accounts

resource "tls_private_key" "kubernetes_service_accounts" {
  algorithm   = "ECDSA"
  ecdsa_curve = "P384"
}

# Data encryption at rest

resource "random_bytes" "kubernetes_encryption" {
  length = 32
}

# Admin kubeconfig

output "kubernetes_admin_kubeconfig" {
  sensitive = true
  value = yamlencode({
    apiVersion = "v1"
    kind       = "Config"
    clusters = [{
      name = split(".", local.kubernetes_api_dns_names[0])[0]
      cluster = {
        server                     = "https://${local.kubernetes_api_dns_names[0]}:6443"
        certificate-authority-data = base64encode(tls_locally_signed_cert.kubernetes_ca.cert_pem)
      }
    }]
    users = [{
      name = "admin-${split(".", local.kubernetes_api_dns_names[0])[0]}"
      user = {
        client-certificate-data = base64encode("${tls_locally_signed_cert.kubernetes["admin"].cert_pem}${tls_locally_signed_cert.kubernetes_ca.cert_pem}")
        client-key-data         = base64encode(tls_private_key.kubernetes["admin"].private_key_pem)
      }
    }]
    contexts = [{
      name = "admin@${split(".", local.kubernetes_api_dns_names[0])[0]}"
      context = {
        cluster = split(".", local.kubernetes_api_dns_names[0])[0]
        user    = "admin-${split(".", local.kubernetes_api_dns_names[0])[0]}"
      }
    }]
    current-context = "admin@${split(".", local.kubernetes_api_dns_names[0])[0]}"
  })
}

# secrets files

module "kubernetes_secret" {
  source   = "../modules/sops-file"
  filename = "${path.module}/../../hosts/corneria/secrets/kubernetes.json"
  content = {
    etcd = {
      server = {
        ca   = tls_locally_signed_cert.etcd_client_server_ca.cert_pem
        cert = tls_locally_signed_cert.etcd_server["corneria"].cert_pem
        key  = tls_private_key.etcd_server["corneria"].private_key_pem
      }
      peer = {
        ca   = tls_locally_signed_cert.etcd_peer_ca.cert_pem
        cert = tls_locally_signed_cert.etcd_peer["corneria"].cert_pem
        key  = tls_private_key.etcd_peer["corneria"].private_key_pem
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
        cert = tls_locally_signed_cert.kubernetes["kubelet-corneria"].cert_pem
        key  = tls_private_key.kubernetes["kubelet-corneria"].private_key_pem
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
    }
  }
}

module "coredns_secret" {
  source   = "../modules/sops-file"
  filename = "${path.module}/../../modules/profiles/as212625/coredns.json"
  content = {
    ca   = tls_locally_signed_cert.kubernetes_ca.cert_pem
    cert = tls_locally_signed_cert.kubernetes["k8s_gateway"].cert_pem
    key  = tls_private_key.kubernetes["k8s_gateway"].private_key_pem
  }
}
