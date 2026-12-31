{ config, pkgs, lib, ... }:
{
  imports = [ ./k8s.nix ];

  clement.profile.server.enable = true;
  boot.loader.systemd-boot.enable = true;

  systemd.network = {
    networks."10-enp3s0f0" = {
      matchConfig.Name = "enp3s0f0";
      networkConfig = {
        Address = [
          "62.3.50.47/32"
          "${pkgs.net.genIPv6Addr "2a0c:b641:2b0:101:" "corneria"}/64"
          "${pkgs.net.genLinkLocal "corneria"}/64"
        ];
        IPv6AcceptRA = false;
        Gateway = pkgs.net.genLinkLocal "pepper";
      };

      routes = [
        {
          Destination = "0.0.0.0/0";
          Gateway = pkgs.net.genLinkLocal "pepper";
        }
      ];
    };
  };

  clement.credentials.postgresql = {
    file = ./secrets/postgresql.json;
    service = "postgresql";
    secrets = {
      "ca".extract = ''["ca"]'';
      "cert".extract = ''["cert"]'';
      "key".extract = ''["key"]'';
    };
  };

  services.postgresql = {
    enable = true;
    enableTCPIP = true;
    package = pkgs.postgresql_19;
    authentication = lib.mkOverride 10 ''
      #type    database  DBuser    address                   auth-method
      local    all       postgres                            peer
      hostssl  sameuser  all       2a0c:b641:2b0:101:1::/80  cert
    '';
    settings = {
      ssl = true;
      ssl_ca_file = config.clement.credentials.postgresql.secrets.ca.credential;
      ssl_cert_file = config.clement.credentials.postgresql.secrets.cert.credential;
      ssl_key_file = config.clement.credentials.postgresql.secrets.key.credential;
      ssl_min_protocol_version = "TLSv1.3";
    };
  };

  clement.firewall.src."tcp:5432" = [
    "2a0c:b641:2b0:101:1::/80"
  ];

  clement.restic = {
    secrets = {
      file = ./secrets/restic.json;
      extract = ''["restic"]'';
    };
    postgresql.databases = {
      miniflux = {};
      pocketid = {};
    };
  };

  system.stateVersion = "26.11";
}
