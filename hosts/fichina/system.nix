{ pkgs, lib, ... }:
{
  imports = [ ./k8s.nix ];

  clement.profile.server.enable = true;
  boot.loader.systemd-boot.enable = true;

  systemd.network = {
    networks."10-enp1s0" = {
      matchConfig.Name = "enp1s0";
      networkConfig = {
        DHCP = "ipv4";
        Address = [ "2a01:4f9:c015:2455::1/64" ];
        Gateway = "fe80::1";
      };
    };
  };

  clement.credentials.postgresql = {
    file = ./secrets.json;
    service = "postgresql";
    secrets = {
      "ca".extract = ''["postgresql"]["ca"]'';
      "cert".extract = ''["postgresql"]["cert"]'';
      "key".extract = ''["postgresql"]["key"]'';
    };
  };

  services.postgresql = {
    enable = true;
    enableTCPIP = true;
    package = pkgs.postgresql_19;
    authentication = lib.mkOverride 10 ''
      #type    database  DBuser    address                    auth-method
      local    all       postgres                             peer
      hostssl  sameuser  all       2a01:4f9:c015:2455:1::/80  cert
    '';
    settings = {
      ssl = true;
      ssl_ca_file = "/run/credentials/postgresql.service/ca";
      ssl_cert_file = "/run/credentials/postgresql.service/cert";
      ssl_key_file = "/run/credentials/postgresql.service/key";
      ssl_min_protocol_version = "TLSv1.3";
    };
  };

  clement.firewall.src."tcp:5432" = [
    "2a01:4f9:c015:2455:1::/80"
  ];

  clement.restic = {
    secrets = {
      file = ./secrets.json;
      extract = ''["restic"]'';
    };
    postgresql.databases = {
      miniflux = {};
      pocketid = {};
    };
  };

  system.stateVersion = "26.05";
}
