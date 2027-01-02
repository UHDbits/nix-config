{ pkgs, scanPaths, ... }:
{
  imports = scanPaths ./.;

  boot = {
    kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest-zen4;
    loader.limine.extraEntries = ''
      /Bazzite
        protocol: efi
        path: boot():/EFI/fedora/shimx64.efi

      /Windows
        protocol: efi
        path: boot():/EFI/Microsoft/Boot/bootmgfw.efi
    '';
  };
  autoLogin.enable = true;
  home-manager.users.uhdbits.wayland.windowManager.niri.settings.output = {
    _args = [ "eDP-1" ];
    scale = 1.5;
    # No VRR: it blocks Panel Replay (about 0.8 W at idle) and can lag or freeze after resume (drm/amd #6225).
  };
  networking.hostName = "uhdflow";
  storage = {
    bootDevice = "/dev/disk/by-partuuid/bf3c2a4a-6d8b-4fff-b9a8-c3240f283110";
    device = "/dev/disk/by-uuid/29df688c-f709-4294-a523-be0d6083c52f";
  };
  system.stateVersion = "26.11";
}
