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
      pkgs.jetbrains-mono
      pkgs.liberation_ttf
    ];
    fontconfig.defaultFonts = {
      monospace = [ "JetBrains Mono" ];
      sansSerif = [ "Adwaita Sans" ];
      serif = [ "Liberation Serif" ];
    };
  };
}
