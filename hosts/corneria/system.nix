{ pkgs, lib, ... }:
{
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

  system.stateVersion = "26.11";
}
