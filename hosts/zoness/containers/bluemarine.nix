{ config, pkgs, ... }:
{
  systemd.network.networks."20-ve-bluemarine" = {
    matchConfig.Name = "ve-bluemarine";
    linkConfig.RequiredForOnline = "no";
    networkConfig = {
      Address = [ "${pkgs.net.genLinkLocal "zoness"}/64" ];
      DHCP = false;
      IPv6AcceptRA = false;
    };
    routes = [
      { Destination = "62.3.50.47/32"; Scope = "link"; }
      { Destination = "${pkgs.net.ip.bluemarine}/128"; GatewayOnLink = true; PreferredSource = pkgs.net.ip.zoness; }
    ];
  };

  systemd.tmpfiles.rules = [
    "d /nix/persist/traefik 0700 root root - -"
    "d /nix/persist/postgresql 0755 root root - -"
    "d /nix/persist/synapse 0700 root root - -"
  ];

  clement.secrets."bluemarine-age-key" = {
    file = ../secrets.json;
    extract = ''["bluemarine_age_key"]'';
    before = [ "container@bluemarine.service" ];
  };

  systemd.services."container@bluemarine".serviceConfig = {
    MemoryMax = "4G";
    CPUQuota = "300%";
  };

  containers.bluemarine = {
    autoStart = true;
    privateNetwork = true;
    extraFlags = [ "--network-veth" ];

    bindMounts = {
      "/nix/key.txt" = {
        hostPath = config.clement.secrets."bluemarine-age-key".path;
        isReadOnly = true;
      };
      "/var/cache/private/synapse" = {
        hostPath = "/nix/persist/synapse";
        isReadOnly = false;
      };
      "/var/lib/private/traefik" = {
        hostPath = "/nix/persist/traefik";
        isReadOnly = false;
      };
      "/var/lib/postgresql" = {
        hostPath = "/nix/persist/postgresql";
        isReadOnly = false;
      };
    };

    config = import ../../bluemarine/system.nix;
  };
}
