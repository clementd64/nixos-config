prev: final:
(import ../pkgs { inherit (final) callPackage; }) // {
  coredns = final.coredns.override {
    externalPlugins = [
      {
        name = "k8s_gateway";
        repo = "github.com/clementd64/k8s_gateway";
        version = "1154a5b6d67645dd331e8314336b1ef13da7172f";
        position.after = "file";
      }
    ];
    vendorHash = "sha256-Kyp1wS5ceJ4v1hNHo68SFQMnT9cL24eZQnSrvdYR3zE=";
  };

  patroni = final.patroni.override {
    extras = [
      "etcd3"
      "psycopg3"
      "systemd"
    ];
  };
}
