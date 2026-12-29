{ config, lib, pkgs, modulesPath, ... }:

{
  imports =
    [ (modulesPath + "/installer/scan/not-detected.nix")
    ];

  boot.initrd.availableKernelModules = [ "xhci_pci" "ahci" "ehci_pci" "nvme" "usbhid" "usb_storage" "sd_mod" ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ "kvm-amd" ];
  boot.extraModulePackages = [ ];

  fileSystems."/" = {
    device = "none";
    fsType = "tmpfs";
    options = [ "noatime" "mode=755" ];
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-id/ata-CT500MX500SSD1_1944E226767A-part1";
    fsType = "vfat";
  };

  fileSystems."/nix" = {
    device = "/dev/disk/by-id/ata-CT500MX500SSD1_1944E226767A-part2";
    fsType = "btrfs";
    options = [ "compress=zstd" "noatime" "subvol=nix" ];
    neededForBoot = true;
  };

  fileSystems."/var/lib/containerd" = {
    device = "/dev/disk/by-id/ata-CT500MX500SSD1_1944E226767A-part2";
    fsType = "btrfs";
    options = [ "compress=zstd" "noatime" "subvol=containerd" ];
  };

  fileSystems."/var/lib/kubelet" = {
    device = "/dev/disk/by-id/ata-CT500MX500SSD1_1944E226767A-part2";
    fsType = "btrfs";
    options = [ "compress=zstd" "noatime" "subvol=kubelet" ];
  };

  fileSystems."/var/lib/private/etcd" = {
    device = "/dev/disk/by-id/ata-CT500MX500SSD1_1944E226767A-part2";
    fsType = "btrfs";
    options = [ "compress=zstd" "noatime" "subvol=etcd" ];
  };

  fileSystems."/var/lib/postgresql" = {
    device = "/dev/disk/by-id/nvme-CT1000P3SSD8_2249E68EABAF-part1";
    fsType = "btrfs";
    options = [ "compress=zstd" "noatime" "subvol=postgresql" ];
  };

  swapDevices = [ ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
