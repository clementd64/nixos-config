{ lib, pkgs, ... }:
{
  imports = [
    ./apps/codex.nix
    ./apps/ntfy.nix
    ./apps/matrix-rtc.nix
    ./apps/synapse.nix
  ];

  systemd.network = {
    enable = true;
    networks."40-host0" = {
      matchConfig.Name = "host0";
      networkConfig.Address = [ "${pkgs.net.ip.bluemarine}/128" ];
      routes = [
        { Gateway = pkgs.net.genLinkLocal "zoness"; }
      ];
    };
  };

  clement.traefik = {
    enable = true;
    config = {
      entryPoints = {
        https = {
          address = ":443";
          http.tls.certResolver = "letsencrypt";
        };
      };

      certificatesResolvers.letsencrypt.acme = {
        email = "clement@dubreuil.dev";
        storage = "/var/lib/traefik/acme.json";
        profile = "shortlived";
        certificatesDuration = 160;
        keyType = "EC256";
        tlsChallenge = {};
      };

      log.level = "INFO";
    };
  };

  networking.firewall.allowedTCPPorts = [ 443 ];

  services.postgresql = {
    enable = true;
    package = pkgs.postgresql_18;
    authentication = lib.mkOverride 10 ''
      #type  database  DBuser    address  auth-method
      local  all       postgres           peer
      local  sameuser  all                peer
    '';
    settings.listen_addresses = lib.mkOverride 10 "";
  };

  clement.restic = {
    secrets = {
      file = ./secrets.json;
      extract = ''["restic"]'';
    };
    postgresql.databases = {
      codex = {};
      synapse.exclude-table-data = [ "public.e2e_one_time_keys_json" ];
    };
  };

  system.stateVersion = "26.05";
}
