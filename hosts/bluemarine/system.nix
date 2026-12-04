{ lib, pkgs, ... }:
{
  imports = [
    ./apps/codex.nix
    ./apps/miniflux.nix
    ./apps/ntfy.nix
    ./apps/pocket-id.nix
    ./apps/matrix-rtc.nix
    ./apps/synapse.nix
  ];

  systemd.network = {
    enable = true;
    networks."40-host0" = {
      matchConfig.Name = "host0";
      networkConfig.Address = [ "62.3.50.47/32" "${pkgs.net.ip.bluemarine}/128" ];
      routes = [
        { Gateway = "194.28.98.82"; GatewayOnLink = true; }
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
      miniflux = {};
      pocketid = {};
      synapse.exclude-table-data = [ "public.e2e_one_time_keys_json" ];
    };
  };

  system.stateVersion = "26.05";
}
