{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  hm = config.home-manager.users.uhdbits;

  # Picked once per boot, before the greeter starts; the Noctalia session
  # starts on the same image (see home/programs/noctalia.nix).
  bootWallpaper = "/run/boot-wallpaper";
  greeterToml = "/var/lib/noctalia-greeter/greeter.toml";

  # Match the greeter to the scale each host gives niri, instead of the
  # greeter guessing from panel DPI.
  sessionOutput = hm.wayland.windowManager.niri.settings.output or { };

  # One directory per wallpaper: the image, and a greeter.toml with the palette
  # Noctalia derives from it using the session's scheme.
  bootThemes =
    pkgs.runCommand "boot-themes"
      {
        greeterSettings =
          (pkgs.formats.toml { }).generate "greeter.toml"
            config.services.displayManager.noctalia-greeter.settings;
        nativeBuildInputs = [
          hm.programs.noctalia.package
          pkgs.jq
        ];
      }
      ''
        export HOME=$TMPDIR
        shopt -s nullglob nocaseglob
        for img in ${inputs.wallpapers}/static/*.{png,jpg,jpeg,webp}; do
          theme="$out/$(basename "$img")"
          mkdir -p "$theme"
          ln -s "$img" "$theme/wallpaper"
          noctalia theme "$img" --scheme ${hm.programs.noctalia.settings.theme.wallpaper_scheme} --dark -o palette.json
          {
            cat "$greeterSettings"
            printf '\n[appearance.palette]\n'
            jq -r 'to_entries[] | "\(.key) = \(.value | tojson)"' palette.json
          } > "$theme/greeter.toml"
        done
      '';
in
{
  config = lib.mkIf (config.desktop == "niri") {
    environment.systemPackages = with pkgs; [
      ddcutil
      nautilus
    ];

    # Lets Noctalia (via ddcutil) set external monitor brightness over DDC/CI.
    hardware.i2c.enable = true;
    users.users.uhdbits.extraGroups = [ "i2c" ];

    programs.niri.enable = true;

    services = {
      displayManager.noctalia-greeter = {
        enable = true;
        cursorTheme.package = pkgs.adwaita-icon-theme;
        settings = {
          appearance = {
            hide_logo = true;
            # Match the session's AM/PM clock (greeter defaults to 24-hour).
            time_format = "{:%I:%M %p}";
            wallpaper = {
              fill_mode = "crop";
              path = bootWallpaper;
            };
          };
          session.default = "niri";
          output = lib.mkIf (sessionOutput ? _args && sessionOutput ? scale) {
            name = builtins.head sessionOutput._args;
            inherit (sessionOutput) scale;
          };
        };
      };
      # On by default for graphical sessions, but nothing here uses it.
      speechd.enable = false;
    };

    systemd = {
      services = {
        boot-wallpaper = {
          description = "Pick a random wallpaper for this boot";
          before = [ "greetd.service" ];
          wantedBy = [ "greetd.service" ];
          # Only pick on boot, never on nixos-rebuild switch.
          restartIfChanged = false;
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
          };
          script = ''
            theme=$(shuf -n 1 -e ${bootThemes}/*)
            ln -sfn "$theme/wallpaper" ${bootWallpaper}
            ln -sfn "$theme/greeter.toml" ${greeterToml}
          '';
        };

        # greetd defaults to Type=idle, which stalls up to 5s waiting for other
        # boot jobs; that only matters for text greeters sharing the console.
        greetd.serviceConfig.Type = lib.mkForce "simple";
      };

      # boot-wallpaper owns greeter.toml; stop tmpfiles from resetting it to the
      # palette-less config on switch.
      tmpfiles.settings."10-noctalia-greeter".${greeterToml} = lib.mkForce { };
    };
  };
}
