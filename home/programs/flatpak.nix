{
  config,
  inputs,
  lib,
  ...
}:
{
  imports = [ inputs.nix-flatpak.homeManagerModules.nix-flatpak ];

  services.flatpak = {
    enable = true;
    packages = [ "com.orcaslicer.OrcaSlicer" ];
    # Sandboxed apps get the GTK theme itself but not Noctalia's colors, which
    # live in gtk.css/noctalia.css here.
    overrides.settings.global.Context.filesystems = [
      "xdg-config/gtk-3.0:ro"
      "xdg-config/gtk-4.0:ro"
    ];
  };

  # The Bamboo Network plugin (installed inside OrcaSlicer) blocks Bambu's cloud by
  # default, which shows up as error -6020. It edits this file itself, so only this
  # key is managed.
  home.activation.orcaBambuCloud = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    conf=${lib.escapeShellArg "${config.home.homeDirectory}/.var/app/com.orcaslicer.OrcaSlicer/config/OrcaSlicer/obn.conf"}
    if ! grep -qsE "^[[:space:]]*block_cloud[[:space:]]*=" "$conf"; then
      run mkdir -p "$(dirname "$conf")"
      run sh -c 'printf "\\nblock_cloud = 0\\n" >> "$1"' sh "$conf"
    elif ! grep -qE "^block_cloud = 0$" "$conf"; then
      run sed -i -E "s/^[[:space:]]*block_cloud[[:space:]]*=.*/block_cloud = 0/" "$conf"
    fi
  '';
}
