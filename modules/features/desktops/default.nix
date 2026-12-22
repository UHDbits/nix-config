{
  lib,
  pkgs,
  scanPaths,
  ...
}:
{
  imports = scanPaths ./.;

  options.desktop = lib.mkOption {
    default = "niri";
    description = "Desktop session and greeter.";
    type = lib.types.enum [
      "gnome"
      "niri"
    ];
  };

  config.fonts = {
    packages = [
      pkgs.adwaita-fonts
      pkgs.inter
    ];
    fontconfig.defaultFonts.sansSerif = [ "Adwaita Sans" ];
  };
}
