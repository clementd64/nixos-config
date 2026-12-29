{
  disko.devices = {
    disk.main = {
      device = "/dev/disk/by-id/ata-CT500MX500SSD1_1944E226767A";
      type = "disk";
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            name = "ESP";
            size = "512M";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
            };
          };
          main = {
            size = "100%";
            content = {
              type = "btrfs";
              extraArgs = [ "-f" ];
              subvolumes = {
                "/nix" = {
                  mountpoint = "/nix";
                  mountOptions = [ "compress=zstd" "noatime" ];
                };
                "/etcd" = {
                  mountpoint = "/var/lib/private/etcd";
                  mountOptions = [ "compress=zstd" "noatime" ];
                };
                "/containerd" = {
                  mountpoint = "/var/lib/containerd";
                  mountOptions = [ "compress=zstd" "noatime" ];
                };
                "/kubelet" = {
                  mountpoint = "/var/lib/kubelet";
                  mountOptions = [ "compress=zstd" "noatime" ];
                };
              };
            };
          };
        };
      };
    };

    disk.data = {
      device = "/dev/disk/by-id/nvme-CT1000P3SSD8_2249E68EABAF";
      type = "disk";
      content = {
        type = "gpt";
        partitions = {
          main = {
            size = "100%";
            content = {
              type = "btrfs";
              extraArgs = [ "-f" ];
              subvolumes = {
                "/postgresql" = {
                  mountpoint = "/var/lib/postgresql";
                  mountOptions = [ "compress=zstd" "noatime" ];
                };
              };
            };
          };
        };
      };
    };
  };
}