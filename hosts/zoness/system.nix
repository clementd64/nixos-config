{ pkgs, lib, ... }:
{
  imports = [
    ./containers/bluemarine.nix
  ];

  clement.profile.as212625.enable = true;
  clement.opentelemetry = {
    enable = true;
    secretsFile = ./secrets.json;
  };

  boot.loader.grub.enable = true;
  boot.loader.grub.device = "/dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_drive-scsi0";

  systemd.network = {
    networks."10-ens18" = {
      matchConfig.Name = "ens18";
      networkConfig = {
        Address = [
          "194.28.98.82/27"
          "2a0c:b640:8:82::1/48"
        ];
        Gateway = [ "194.28.98.94" ];
        IPv6AcceptRA = false;
      };
    };
  };

  clement.local.addresses = [
    "${pkgs.net.ip.zoness}/128"
    "2a0c:b641:2b2::1/128"
  ];

  environment.persistence."/nix/persist" = {
    files = [
      "/etc/ssh/ssh_host_ed25519_key"
    ];
  };

  clement.profile.router.bird = {
    config = [
      ../../modules/profiles/router/servperso.conf
      ./bird.conf
    ];
    defines.PEPPER_IP = pkgs.net.genLinkLocal "pepper";
    defines.SERVPERSO_IPV4_PREFSRC = "194.28.98.82";
    defines.SERVPERSO_IPV6_PREFSRC = "2a0c:b641:2b2::1";
  };
  clement.profile.router.bgp.allowedIp = [
    "2a0c:b640:8::ffff" # Servperso
    (pkgs.net.genLinkLocal "pepper")
  ];
  clement.profile.as212625.dns.bind = [
    "194.28.98.82"
    "2a0c:b641:2b2::1"
  ];

  clement.wireguard = {
    home = {
      port = 51820;
      presharedKey = ''["wireguard"]["home"]["preshared-key"]'';
      privateKey = ''["wireguard"]["home"]["private-key"]'';
      publicKey = "fL2bCOcZFXJeUtE4372q1URCIToWgj0H0qkyTDIv0Qc=";
      secretsFile = ./secrets.json;
    };
    pixel = {
      allowedIps = [ "2a0c:b641:2b2::9/128" ];
      port = 51821;
      presharedKey = ''["wireguard"]["pixel"]["preshared-key"]'';
      privateKey = ''["wireguard"]["pixel"]["private-key"]'';
      publicKey = "Q7mUDHH4ksk/2BCQHIWso94JIvX+BcQJQhs+qluBIyI=";
      secretsFile = ./secrets.json;
    };
  };

  system.stateVersion = "23.11";
}
