{ inputs, ... }:
{
  nix = {
    channel.enable = false;
    nixPath = [ "nixpkgs=flake:nixpkgs" ];
    registry.nixpkgs.flake = inputs.nixpkgs;
    settings = {
      auto-optimise-store = true;
      experimental-features = [
        "flakes"
        "nix-command"
      ];
      flake-registry = "";
      extra-substituters = [
        "https://cache.lantian.pub/lantian"
        "https://cache.numtide.com"
        "https://nix-community.cachix.org"
        "https://z13helper.cachix.org"
      ];
      extra-trusted-public-keys = [
        "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        "z13helper.cachix.org-1:61FSuMX5PXPjeOcHBnYpjcCkGpWANoahaubcLYEn9HA="
      ];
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
