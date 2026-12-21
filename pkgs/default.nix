{ callPackage }:
let
  factorio = callPackage ./factorio.nix {};
  kubernetes = callPackage ./kubernetes.nix {};
in {
  inherit (factorio) factorio factorio-env factorio-headless mapshot;
  inherit (kubernetes) kube-apiserver kube-controller-manager kube-proxy kube-scheduler kubelet;
  codex = callPackage ./codex.nix {};
  k3s = callPackage ./k3s.nix {};
  proxy64 = callPackage ./proxy64.nix {};
  synapse-delegation = callPackage ./synapse-delegation.nix {};
  synapse-miniflux = callPackage ./synapse-miniflux.nix {};
}
