{ inputs, pkgs, ... }:
{
  imports = [ inputs.helium.homeModules.default ];

  home.packages = [
    pkgs.cine
    pkgs.gitte
    pkgs.loupe
  ];

  programs = {
    ghostty.enable = true;
    helium.enable = true;
    thunderbird = {
      enable = true;
      profiles.default.isDefault = true;
    };
    zed-editor.enable = true;
  };
}
