{ inputs, pkgs, ... }:
{
  imports = [ inputs.helium.homeModules.default ];

  home.packages = [
    pkgs.cine
    pkgs.gitte
    pkgs.loupe
  ];

  programs = {
    ghostty = {
      enable = true;
      enableFishIntegration = true;
    };
    helium = {
      enable = true;
      flags = [ "--ozone-platform-hint=auto" ];
    };
    thunderbird = {
      enable = true;
      profiles.default = {
        isDefault = true;
        settings = { };
      };
    };
    zed-editor.enable = true;
  };
}
