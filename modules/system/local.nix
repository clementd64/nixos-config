{ config, lib, pkgs, ... }:

with lib; {
  options.clement.local = {
    addresses = mkOption {
      type = types.listOf types.str;
      default = [];
    };

    resolver = {
      ipv4 = mkOption {
        type = types.str;
        default = "192.168.192.168";
      };

      ipv6 = mkOption {
        type = types.str;
        default = "fd55:d249:5b9d:4dce:64fd:f7c3:cf53:9905";
      };

      allowedPrefixes = mkOption {
        type = types.listOf types.str;
        default = [];
        description = "Source prefixes allowed to query the local DNS listeners.";
      };

      resolvConf = mkOption {
        type = types.path;
        readOnly = true;
        default = pkgs.writeText "local-resolv.conf" ''
          nameserver ${config.clement.local.resolver.ipv6}
          nameserver ${config.clement.local.resolver.ipv4}
        '';
        description = "Resolver file pointing to the local DNS listeners.";
      };
    };

    routes = mkOption {
      type = types.listOf types.str;
      default = [];
    };
  };

  config = {
    systemd.network.networks."20-lo" = mkIf (builtins.length config.clement.local.addresses > 0 || builtins.length config.clement.local.routes > 0) {
      matchConfig.Name = "lo";
      networkConfig = {
        Address = config.clement.local.addresses;
      };
      routes = map (route: { Type = "local"; Destination = route; }) config.clement.local.routes;
    };

    clement.local.addresses = mkIf (builtins.length config.clement.local.resolver.allowedPrefixes > 0) [ "${config.clement.local.resolver.ipv4}/32" "${config.clement.local.resolver.ipv6}/128" ];
    clement.firewall.src = mkIf (builtins.length config.clement.local.resolver.allowedPrefixes > 0) {
      "tcp:53" = config.clement.local.resolver.allowedPrefixes;
      "udp:53" = config.clement.local.resolver.allowedPrefixes;
    };

    services.resolved = mkIf (builtins.length config.clement.local.resolver.allowedPrefixes > 0) {
      enable = true;
      settings.Resolve.DNSStubListenerExtra = [ config.clement.local.resolver.ipv4 config.clement.local.resolver.ipv6 ];
    };
  };
}
