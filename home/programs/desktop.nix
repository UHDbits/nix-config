{ pkgs, ... }:
{
  dconf.settings."org/gnome/desktop/interface" = {
    document-font-name = "Adwaita Sans 11";
    font-name = "Adwaita Sans 11";
    monospace-font-name = "JetBrains Mono 10";
  };

  home.packages = [
    pkgs.cine
    pkgs.gitte
    pkgs.loupe
  ];

  programs = {
    ghostty.enable = true;
    thunderbird = {
      enable = true;
      profiles.default.isDefault = true;
    };
    zed-editor.enable = true;
  };
}
