{ config, lib, pkgs, modulesPath, ... }:

{
  imports =
    [ (modulesPath + "/profiles/qemu-guest.nix")
    ];

  boot.initrd.availableKernelModules = [ "xhci_pci" "virtio_pci" "virtio_scsi" "usbhid" "sr_mod" ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ ];
  boot.extraModulePackages = [ ];

  fileSystems."/" =
    { device = "none";
      fsType = "tmpfs";
      options = [ "noatime" "mode=755" ];
    };

  fileSystems."/boot" =
    { device = "/dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_134101093-part1";
      fsType = "vfat";
    };

  fileSystems."/nix" =
    { device = "/dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_134101093-part2";
      fsType = "btrfs";
      options = [ "compress=zstd" "noatime" "subvol=nix" ];
      neededForBoot = true;
    };

  fileSystems."/var/lib/private/etcd" =
    { device = config.fileSystems."/nix".device;
      fsType = "btrfs";
      options = [ "compress=zstd" "noatime" "subvol=etcd" ];
    };

  fileSystems."/var/lib/containerd" =
    { device = config.fileSystems."/nix".device;
      fsType = "btrfs";
      options = [ "compress=zstd" "noatime" "subvol=containerd" ];
    };

  fileSystems."/var/lib/kubelet" =
    { device = config.fileSystems."/nix".device;
      fsType = "btrfs";
      options = [ "compress=zstd" "noatime" "subvol=kubelet" ];
    };

  fileSystems."/var/lib/postgresql" =
    { device = config.fileSystems."/nix".device;
      fsType = "btrfs";
      options = [ "compress=zstd" "noatime" "subvol=postgresql" ];
    };

  swapDevices = [ ];
  nixpkgs.hostPlatform = lib.mkDefault "aarch64-linux";
}
