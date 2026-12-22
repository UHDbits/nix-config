{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  # niri's default config minus the autostart and binds that call programs we
  # don't install; Noctalia replacements are bound in extraConfig below.
  niriDefaultConfig =
    pkgs.runCommand "niri-default-config.kdl"
      { src = "${config.wayland.windowManager.niri.package.src}/resources/default-config.kdl"; }
      ''
        grep -v -E \
          -e '^spawn-at-startup "waybar"' \
          -e '\{ *spawn(-sh)? "(alacritty|fuzzel|swaylock|brightnessctl)"' \
          -e 'spawn-sh "(pkill orca|playerctl)' \
          "$src" > $out
        # Fail the build if upstream changes and a line slips through.
        ! grep -q -E 'waybar|alacritty|fuzzel|swaylock|orca|playerctl|brightnessctl' <(grep -v '^\s*//' $out)
      '';
in
{
  config = lib.mkIf (osConfig.desktop == "niri") {
    home.pointerCursor = {
      enable = true;
      gtk.enable = true;
      name = "Adwaita";
      package = pkgs.adwaita-icon-theme;
      size = 24;
    };

    # adw-gtk3 uses libadwaita color names, so GTK3 apps (e.g. the pinentry/gcr
    # prompter) go dark and pick up Noctalia's generated gtk-3.0/noctalia.css.
    gtk = {
      enable = true;
      font = {
        name = "Adwaita Sans";
        size = 11;
      };
      theme = {
        name = "adw-gtk3-dark";
        package = pkgs.adw-gtk3;
      };
      gtk3.extraConfig.gtk-application-prefer-dark-theme = true;
    };

    wayland.windowManager.niri = {
      enable = true;
      # Included below without the binds/autostart for programs we don't install
      # (waybar, alacritty, fuzzel, swaylock, orca, playerctl, brightnessctl).
      enableDefaultConfig = false;
      settings.cursor = {
        xcursor-size = config.home.pointerCursor.size;
        xcursor-theme = config.home.pointerCursor.name;
      };
      extraConfig = lib.mkMerge [
        (lib.mkOrder 501 ''include "${niriDefaultConfig}"'')
        ''
          window-rule {
            // Rounded corners for a modern look.
            geometry-corner-radius 20

            // Clips window contents to the rounded corner boundaries.
            clip-to-geometry true
          }

          // Helium's close button sits in the top-right corner; a 20px clip
          // notches it, so round it less.
          window-rule {
            match app-id="^(net.imput.)?helium$"
            geometry-corner-radius 12
          }

          // Floating Noctalia settings window.
          window-rule {
            match app-id="dev.noctalia.Noctalia"
            open-floating true
            default-column-width { fixed 1080; }
            default-window-height { fixed 920; }
          }

          debug {
            // Allows notification actions and window activation from Noctalia.
            honor-xdg-activation-with-invalid-serial
          }

          binds {
            XF86MonBrightnessUp allow-when-locked=true { spawn-sh "noctalia msg brightness-up"; }
            XF86MonBrightnessDown allow-when-locked=true { spawn-sh "noctalia msg brightness-down"; }

            XF86AudioRaiseVolume allow-when-locked=true { spawn-sh "noctalia msg volume-up"; }
            XF86AudioLowerVolume allow-when-locked=true { spawn-sh "noctalia msg volume-down"; }
            XF86AudioMute allow-when-locked=true { spawn-sh "noctalia msg volume-mute"; }
            XF86AudioMicMute allow-when-locked=true { spawn-sh "noctalia msg mic-mute"; }

            XF86AudioPlay allow-when-locked=true { spawn-sh "noctalia msg media toggle"; }
            XF86AudioStop allow-when-locked=true { spawn-sh "noctalia msg media stop"; }
            XF86AudioPrev allow-when-locked=true { spawn-sh "noctalia msg media previous"; }
            XF86AudioNext allow-when-locked=true { spawn-sh "noctalia msg media next"; }

            Mod+Space hotkey-overlay-title="Run an Application" { spawn-sh "noctalia msg panel-toggle launcher"; }
            Mod+T hotkey-overlay-title="Open a Terminal: Ghostty" { spawn "ghostty"; }
            Mod+V hotkey-overlay-title="Clipboard History" { spawn-sh "noctalia msg panel-toggle clipboard"; }
            Mod+L hotkey-overlay-title="Lock the Screen" { spawn-sh "noctalia msg session lock"; }

            Print { spawn-sh "noctalia msg screenshot-region --annotate"; }
            Ctrl+Print { spawn-sh "noctalia msg screenshot-fullscreen"; }
            Alt+Print { spawn-sh "noctalia msg screenshot-window"; }
            Mod+S hotkey-overlay-title="Screenshot Region" { spawn-sh "noctalia msg screenshot-region --annotate"; }
            Mod+Shift+S hotkey-overlay-title="Screenshot Window" { spawn-sh "noctalia msg screenshot-window"; }
          }

          // Show Noctalia's backdrop in the overview and between workspaces.
          layer-rule {
            match namespace="^noctalia-backdrop"
            place-within-backdrop true
          }

          // Blur (on by default when a surface requests it) shows what is really
          // behind each window or panel, not only the wallpaper (xray).
          window-rule {
            background-effect {
              xray false
            }
          }
          layer-rule {
            background-effect {
              xray false
            }
          }

          include optional=true "${config.xdg.configHome}/niri/noctalia.kdl"
        ''
      ];
    };
  };
}
