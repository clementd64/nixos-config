{ fetchStaticBinary }: let
  version = "1.38.0";
in {
  kube-apiserver = fetchStaticBinary {
    name = "kube-apiserver";
    inherit version;
    arch = {
      x86_64-linux = {
        url = "https://dl.k8s.io/release/v${version}/bin/linux/amd64/kube-apiserver";
        sha256 = "de50ec2634148f2682dd83842f5c601a37cca5a4ba76553b830019d6a9a8ef68";
      };
      aarch64-linux = {
        url = "https://dl.k8s.io/release/v${version}/bin/linux/arm64/kube-apiserver";
        sha256 = "cb8d1eaeaa1dafebe9693769cd0825381d5c15e756d40c998f1723eeb80d3a61";
      };
    };
  };

  kube-controller-manager = fetchStaticBinary {
    name = "kube-controller-manager";
    inherit version;
    arch = {
      x86_64-linux = {
        url = "https://dl.k8s.io/release/v${version}/bin/linux/amd64/kube-controller-manager";
        sha256 = "f829b76c0b51be3cf9844ffc1842fc0bf7fc8be75baf661d269ea60dd9e9be9a";
      };
      aarch64-linux = {
        url = "https://dl.k8s.io/release/v${version}/bin/linux/arm64/kube-controller-manager";
        sha256 = "e0ac3c2c28b8e46dac95a5f8154c576a1bd17b70cccc4ae31961b3acbeb75c4c";
      };
    };
  };

  kube-scheduler = fetchStaticBinary {
    name = "kube-scheduler";
    inherit version;
    arch = {
      x86_64-linux = {
        url = "https://dl.k8s.io/release/v${version}/bin/linux/amd64/kube-scheduler";
        sha256 = "deb4fa30c267934b503ecfba67755ee1037d6967ffe54a6e3a19b7e887670e72";
      };
      aarch64-linux = {
        url = "https://dl.k8s.io/release/v${version}/bin/linux/arm64/kube-scheduler";
        sha256 = "09f1d5c8a88511f068b0406b9327c95a060fcdfdf49ce7a365e75a01a517d900";
      };
    };
  };

  kube-proxy = fetchStaticBinary {
    name = "kube-proxy";
    inherit version;
    arch = {
      x86_64-linux = {
        url = "https://dl.k8s.io/release/v${version}/bin/linux/amd64/kube-proxy";
        sha256 = "fe2fac298536e4d09af40f3f9af7d874ba152f23afe68ae477cbea9316e443d2";
      };
      aarch64-linux = {
        url = "https://dl.k8s.io/release/v${version}/bin/linux/arm64/kube-proxy";
        sha256 = "bf8abce75d1f6cc6e7204b7a723591f31021b746deaa95914e40aaf89af8da38";
      };
    };
  };

  kubelet = fetchStaticBinary {
    name = "kubelet";
    inherit version;
    arch = {
      x86_64-linux = {
        url = "https://dl.k8s.io/release/v${version}/bin/linux/amd64/kubelet";
        sha256 = "5d0162dbabbb0bb933e77032e488ed1f96b7276f9d52d5e1d0d6034d31ab5c44";
      };
      aarch64-linux = {
        url = "https://dl.k8s.io/release/v${version}/bin/linux/arm64/kubelet";
        sha256 = "14397fa5aa1eacb6575a890dedad0c55ec3d6da0906f78d058f0916071a32608";
      };
    };
  };
}
