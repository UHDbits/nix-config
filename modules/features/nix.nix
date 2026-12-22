{ inputs, ... }:
let
  # flake.nix has to spell the caches out for the first install; reuse them here.
  inherit (import ../../flake.nix) nixConfig;
in
{
  nix = {
    channel.enable = false;
    registry.nixpkgs.flake = inputs.nixpkgs;
    settings = {
      inherit (nixConfig) extra-substituters extra-trusted-public-keys;
      auto-optimise-store = true;
      experimental-features = [
        "flakes"
        "nix-command"
      ];
      flake-registry = "";
      trusted-users = [
        "root"
        "uhdbits"
      ];
    };
  };

  nixpkgs = {
    config.allowUnfree = true;
    overlays = [ inputs.nix-cachyos-kernel.overlays.pinned ];
  };

  programs.nix-ld.enable = true;

  # Channels are disabled, but the installer leaves root's channel profile
  # behind, which makes Nix warn on every command. Remove the leftovers.
  systemd.tmpfiles.rules = [
    "R /nix/var/nix/profiles/per-user/root/channels - - - - -"
    "R /nix/var/nix/profiles/per-user/root/channels-*-link - - - - -"
    "R /root/.nix-defexpr/channels - - - - -"
  ];
}
