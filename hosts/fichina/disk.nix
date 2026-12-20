{
  imports = [ ../../modules/disk/hetzner.nix ];

  disko.devices.disk.main.content.partitions.main.content.subvolumes = {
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
    "/postgresql" = {
      mountpoint = "/var/lib/postgresql";
      mountOptions = [ "compress=zstd" "noatime" ];
    };
  };
}
