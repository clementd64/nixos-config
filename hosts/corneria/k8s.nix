{ config, lib, pkgs, ... }:
let
  podIPv6CIDR = "2a0c:b641:2b0:101:1::/80";
  podIPv4CIDR = "172.16.0.0/24";
  nodeIPv6 = "2a0c:b641:2b0:101:fc28:4d9:5855:7fb6";
  nodeIPv4 = "62.3.50.47";

  mkKubeconfig = name: pkgs.mkKubeconfig {
    inherit name;
    user = {
      kubelet = "system:node:${config.networking.hostName}";
      kube-controller-manager = "system:kube-controller-manager";
      kube-scheduler = "system:kube-scheduler";
      kube-proxy = "system:kube-proxy";
    }.${name};
    server = "https://corneria.k8s.as212625.net:6443";
    caFile = config.clement.credentials.${name}.secrets.ca.credential;
    certFile = config.clement.credentials.${name}.secrets.cert.credential;
    keyFile = config.clement.credentials.${name}.secrets.key.credential;
  };
in {
  networking.firewall.allowedTCPPorts = [ 80 443 6443 ];

  # etcd

  clement.etcd = {
    enable = true;
    secretsFile = ./secrets/kubernetes.json;
    advertiseHost = "corneria.k8s.as212625.net";
    initialCluster = ["corneria=https://[2a0c:b641:2b0:101:fc28:4d9:5855:7fb6]:2380"];
  };

  # containerd

  virtualisation.containerd.enable = true;
  virtualisation.containerd.settings.plugins."io.containerd.grpc.v1.cri".containerd.runtimes.runc.options.SystemdCgroup = true;
  virtualisation.containerd.settings.plugins."io.containerd.grpc.v1.cri".cni.conf_dir = "/etc/cni/net.d";
  systemd.services.containerd.unitConfig.RequiresMountsFor = "/var/lib/containerd /var/lib/kubelet";

  # CNI

  environment.etc."cni/net.d/10-kubernetes.conflist".text = builtins.toJSON {
    cniVersion = "1.0.0";
    name = "kubernetes";
    plugins = [{
      type = "ptp";
      ipMasq = false;
      ipam = {
        type = "host-local";
        dataDir = "/var/lib/kubelet/cni";
        ranges = [
          [{ subnet = podIPv6CIDR; }]
          [{ subnet = podIPv4CIDR; }]
        ];
        routes = [
          { dst = "::/0"; }
          { dst = "0.0.0.0/0"; }
        ];
      };
    }];
  };

  boot.kernel.sysctl = {
    "net.ipv4.conf.all.forwarding" = true;
    "net.ipv4.conf.default.forwarding" = true;
    "net.ipv6.conf.all.forwarding" = true;
    "net.ipv6.conf.default.forwarding" = true;
    "net.ipv4.ip_unprivileged_port_start" = 0; # Allow host network privileged port binding for ingress.
  };

  systemd.network.config.networkConfig.ManageForeignRoutes = false;

  networking.nat = {
    enable = true;
    enableIPv6 = false;
    externalInterface = "enp3s0f0";
    internalIPs = [ podIPv4CIDR ];
    extraCommands = ''
      iptables -w -A nixos-filter-forward -i ${config.networking.nat.externalInterface} -d ${podIPv4CIDR} -m conntrack ! --ctstate ESTABLISHED,RELATED -j DROP
      ip6tables -w -A nixos-filter-forward -i ${config.networking.nat.externalInterface} -d ${podIPv6CIDR} ! -p ipv6-icmp -m conntrack ! --ctstate ESTABLISHED,RELATED -j DROP
    '';
  };

  clement.local.resolver = {
    allowedPrefixes = [ podIPv4CIDR podIPv6CIDR ];
  };

  # Kubelet

  clement.credentials.kubelet = {
    file = ./secrets/kubernetes.json;
    service = "kubelet";
    secrets = {
      ca.extract = ''["kubernetes"]["kubelet"]["ca"]'';
      cert.extract = ''["kubernetes"]["kubelet"]["cert"]'';
      key.extract = ''["kubernetes"]["kubelet"]["key"]'';
    };
  };

  systemd.services.kubelet = let
    format = pkgs.formats.yaml {};
    kubeconfig = mkKubeconfig "kubelet";
    credentials = config.clement.credentials.kubelet.secrets;
    kubeletConfig = format.generate "kubelet.yaml" {
      apiVersion = "kubelet.config.k8s.io/v1beta1";
      kind = "KubeletConfiguration";
      authentication = {
        anonymous.enabled = false;
        webhook.enabled = true;
        x509.clientCAFile = credentials.ca.credential;
      };
      authorization.mode = "Webhook";
      enableServer = true;
      registerNode = true;
      tlsCertFile = credentials.cert.credential;
      tlsPrivateKeyFile = credentials.key.credential;
      logging.format = "text";
      address = "::";
      port = 10250;
      readOnlyPort = 0;
      healthzPort = 10248;
      healthzBindAddress = "::1";
      clusterDomain = "cluster.local";
      clusterDNS = [ "fd87:bc31:ed00:c870::a" "172.17.0.10" ];
      resolvConf = "${config.clement.local.resolver.resolvConf}";
      containerRuntimeEndpoint = "unix:///run/containerd/containerd.sock";
      cgroupDriver = "systemd";
    };
  in {
    description = "Kubelet";
    path = with pkgs; [ util-linuxMinimal iptables ];
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" "containerd.service" "kube-apiserver.service" "systemd-resolved.service" ];
    after = [ "network-online.target" "containerd.service" "kube-apiserver.service" "systemd-resolved.service" ];
    serviceConfig = {
      Restart = "on-failure";
      RestartSec = "1000ms";
      StateDirectory = "kubelet";
      Delegate = true;
      ExecStart = lib.concatStringsSep " " [
        "${pkgs.kubelet}/bin/kubelet"
        "--config=${kubeletConfig}"
        "--kubeconfig=${kubeconfig}"
        "--hostname-override=${config.networking.hostName}"
        "--node-ip=${nodeIPv6},${nodeIPv4}"
      ];
    };
    unitConfig = {
      StartLimitIntervalSec = 0;
      RequiresMountsFor = "/var/lib/kubelet";
    };
  };

  clement.firewall.src."tcp:10250" = [ nodeIPv6 nodeIPv4 ];

  # kube-proxy

  clement.credentials.kube-proxy = {
    file = ./secrets/kubernetes.json;
    service = "kube-proxy";
    secrets = {
      ca.extract = ''["kubernetes"]["kube-proxy"]["ca"]'';
      cert.extract = ''["kubernetes"]["kube-proxy"]["cert"]'';
      key.extract = ''["kubernetes"]["kube-proxy"]["key"]'';
    };
  };

  systemd.services.kube-proxy = let
    kubeconfig = mkKubeconfig "kube-proxy";
  in {
    description = "Kubernetes network proxy";
    path = with pkgs; [ iptables nftables kmod ];
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" "kube-apiserver.service" ];
    after = [ "network-online.target" "kube-apiserver.service" ];

    serviceConfig = {
      ExecStart = lib.concatStringsSep " " [
        "${pkgs.kube-proxy}/bin/kube-proxy"
        "--kubeconfig=${kubeconfig}"
        "--proxy-mode=nftables"
        "--hostname-override=${config.networking.hostName}"
        "--bind-address=${nodeIPv6}"
        "--healthz-bind-address=[::1]:10256"
        "--metrics-bind-address=[::1]:10249"
        "--detect-local-mode=InterfaceNamePrefix"
        "--pod-interface-name-prefix=veth"
      ];
      Restart = "on-failure";
      RestartSec = "5s";
    };
  };

  # kube-apiserver

  clement.credentials.kube-apiserver = {
    file = ./secrets/kubernetes.json;
    service = "kube-apiserver";
    secrets = {
      "ca.crt".extract = ''["kubernetes"]["kube-api-server"]["ca"]'';
      "apiserver.crt".extract = ''["kubernetes"]["kube-api-server"]["cert"]'';
      "apiserver.key".extract = ''["kubernetes"]["kube-api-server"]["key"]'';
      "kubelet-client.crt".extract = ''["kubernetes"]["kube-api-server-kubelet-client"]["cert"]'';
      "kubelet-client.key".extract = ''["kubernetes"]["kube-api-server-kubelet-client"]["key"]'';
      "etcd-ca.crt".extract = ''["kubernetes"]["kube-api-server-etcd-client"]["ca"]'';
      "etcd-client.crt".extract = ''["kubernetes"]["kube-api-server-etcd-client"]["cert"]'';
      "etcd-client.key".extract = ''["kubernetes"]["kube-api-server-etcd-client"]["key"]'';
      "service-account.key".extract = ''["kubernetes"]["service-accounts"]["key"]'';
      "service-account.pub".extract = ''["kubernetes"]["service-accounts"]["public_key"]'';
      "encryption-config.yaml" = {
        extract = ''["kubernetes"]["encryption-config"]'';
        format = "yaml";
      };
    };
  };

  systemd.services.kube-apiserver = let
    credentials = config.clement.credentials.kube-apiserver.secrets;
    authorizationConfig = pkgs.writeText "kube-apiserver-authorization.json" (builtins.toJSON {
      apiVersion = "apiserver.config.k8s.io/v1";
      kind = "AuthorizationConfiguration";
      authorizers = [
        { type = "Node"; name = "node"; }
        { type = "RBAC"; name = "rbac"; }
      ];
    });
  in {
    description = "Kubernetes API server";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" "etcd.service" ];
    after = [ "network-online.target" "etcd.service" ];

    protect.enable = true;

    serviceConfig = {
      User = "kube-apiserver";
      ExecStart = lib.concatStringsSep " " [
        "${pkgs.kube-apiserver}/bin/kube-apiserver"
        "--advertise-address=${nodeIPv6}"
        "--bind-address=::"
        "--secure-port=6443"
        "--allow-privileged=true"
        "--authorization-config=${authorizationConfig}"
        "--enable-admission-plugins=NodeRestriction"
        "--client-ca-file=${credentials."ca.crt".credential}"
        "--tls-cert-file=${credentials."apiserver.crt".credential}"
        "--tls-private-key-file=${credentials."apiserver.key".credential}"
        "--kubelet-certificate-authority=${credentials."ca.crt".credential}"
        "--kubelet-client-certificate=${credentials."kubelet-client.crt".credential}"
        "--kubelet-client-key=${credentials."kubelet-client.key".credential}"
        "--kubelet-preferred-address-types=InternalIP,InternalDNS,Hostname,ExternalDNS,ExternalIP"
        "--etcd-servers=https://${config.clement.etcd.advertiseHost}:2379"
        "--etcd-cafile=${credentials."etcd-ca.crt".credential}"
        "--etcd-certfile=${credentials."etcd-client.crt".credential}"
        "--etcd-keyfile=${credentials."etcd-client.key".credential}"
        "--service-account-issuer=https://kubernetes.default.svc.cluster.local"
        "--service-account-key-file=${credentials."service-account.pub".credential}"
        "--service-account-signing-key-file=${credentials."service-account.key".credential}"
        "--service-cluster-ip-range=fd87:bc31:ed00:c870::/64,172.17.0.0/16"
        "--encryption-provider-config=${credentials."encryption-config.yaml".credential}"
        "--event-ttl=1h"
        "--v=2"
      ];
      Restart = "on-failure";
      RestartSec = "5s";
      CapabilityBoundingSet = "";
    };
  };

  # kube-controller-manager

  clement.credentials.kube-controller-manager = {
    file = ./secrets/kubernetes.json;
    service = "kube-controller-manager";
    secrets = {
      ca.extract = ''["kubernetes"]["kube-controller-manager"]["ca"]'';
      cert.extract = ''["kubernetes"]["kube-controller-manager"]["cert"]'';
      key.extract = ''["kubernetes"]["kube-controller-manager"]["key"]'';
      "service-account.key".extract = ''["kubernetes"]["service-accounts"]["key"]'';
    };
  };

  systemd.services.kube-controller-manager = let
    kubeconfig = mkKubeconfig "kube-controller-manager";
    credentials = config.clement.credentials.kube-controller-manager.secrets;
  in {
    description = "Kubernetes controller manager";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" "kube-apiserver.service" ];
    after = [ "network-online.target" "kube-apiserver.service" ];

    protect.enable = true;

    serviceConfig = {
      User = "kube-controller-manager";
      RuntimeDirectory = "kube-controller-manager";
      ExecStart = lib.concatStringsSep " " [
        "${pkgs.kube-controller-manager}/bin/kube-controller-manager"
        "--kubeconfig=${kubeconfig}"
        "--authentication-kubeconfig=${kubeconfig}"
        "--authentication-skip-lookup=true"
        "--authorization-kubeconfig=${kubeconfig}"
        "--bind-address=::1"
        "--cert-dir=%t/kube-controller-manager"
        "--client-ca-file=${credentials.ca.credential}"
        "--root-ca-file=${credentials.ca.credential}"
        "--service-account-private-key-file=${credentials."service-account.key".credential}"
        "--use-service-account-credentials=true"
        "--allocate-node-cidrs=false"
        "--leader-elect=true"
      ];
      Restart = "on-failure";
      RestartSec = "5s";
      CapabilityBoundingSet = "";
    };
  };

  # kube-scheduler

  clement.credentials.kube-scheduler = {
    file = ./secrets/kubernetes.json;
    service = "kube-scheduler";
    secrets = {
      ca.extract = ''["kubernetes"]["kube-scheduler"]["ca"]'';
      cert.extract = ''["kubernetes"]["kube-scheduler"]["cert"]'';
      key.extract = ''["kubernetes"]["kube-scheduler"]["key"]'';
    };
  };

  systemd.services.kube-scheduler = let
    kubeconfig = mkKubeconfig "kube-scheduler";
    schedulerConfig = (pkgs.formats.yaml {}).generate "kube-scheduler.yaml" {
      apiVersion = "kubescheduler.config.k8s.io/v1";
      kind = "KubeSchedulerConfiguration";
      clientConnection.kubeconfig = kubeconfig;
      leaderElection.leaderElect = true;
    };
    credentials = config.clement.credentials.kube-scheduler.secrets;
  in {
    description = "Kubernetes scheduler";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" "kube-apiserver.service" ];
    after = [ "network-online.target" "kube-apiserver.service" ];

    protect.enable = true;

    serviceConfig = {
      User = "kube-scheduler";
      RuntimeDirectory = "kube-scheduler";
      ExecStart = lib.concatStringsSep " " [
        "${pkgs.kube-scheduler}/bin/kube-scheduler"
        "--config=${schedulerConfig}"
        "--authentication-kubeconfig=${kubeconfig}"
        "--authentication-skip-lookup=true"
        "--authorization-kubeconfig=${kubeconfig}"
        "--bind-address=::1"
        "--cert-dir=%t/kube-scheduler"
        "--client-ca-file=${credentials.ca.credential}"
      ];
      Restart = "on-failure";
      RestartSec = "5s";
      CapabilityBoundingSet = "";
    };
  };
}
