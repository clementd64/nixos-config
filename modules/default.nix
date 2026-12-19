{
  system = [
    profiles/as212625
    profiles/baseline.nix
    profiles/container.nix
    profiles/router
    profiles/server.nix
    system/acme.nix
    system/compose.nix
    system/container.nix
    system/credentials.nix
    system/docker.nix
    system/etcd.nix
    system/firewall.nix
    system/ipset.nix
    system/k3s.nix
    system/local.nix
    system/mesh.nix
    system/oci.nix
    system/opentelemetry.nix
    system/proxy64.nix
    system/restic.nix
    system/secrets.nix
    system/ssh.nix
    system/systemd-protect.nix
    system/systemd-socket.nix
    system/traefik.nix
    system/wireguard.nix
    system/xserver.nix
  ];

  home = [
    home/alacritty.nix
    home/dunst.nix
    home/fish.nix
    home/ghostty.nix
    home/git.nix
    home/helix.nix
    home/htop.nix
    home/neovim
    home/rofi.nix
    home/starship
    home/tmux
    home/tools.nix
    home/vscode.nix
  ];

  disk = {
    hetzner = import disk/hetzner.nix;
    ovh = import disk/ovh.nix;
    scw-patroni = import disk/scw-patroni.nix;
    servperso = import disk/servperso.nix;
  };
}
