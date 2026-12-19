prev: final:
{
  fetchOCIRootfs = final.callPackage ../lib/fetchOCIRootfs.nix;
  fetchStaticBinary = final.callPackage ../lib/fetchStaticBinary.nix;
  mkKubeconfig = final.callPackage ../lib/mkKubeconfig.nix;
  net = prev.callPackage ../lib/net.nix { inherit (prev) lib; };
}
