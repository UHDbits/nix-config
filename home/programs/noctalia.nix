{
  config,
  inputs,
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  seedWallpaper = pkgs.writeShellApplication {
    name = "noctalia-seed-wallpaper";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.gawk
    ];
    text = ''
      # Picked once per login, so restarting Noctalia keeps the same image.
      picked="$XDG_RUNTIME_DIR/noctalia-wallpaper"
      if [ ! -e "$picked" ]; then
        shopt -s nullglob nocaseglob
        ln -sfn "$(shuf -n 1 -e ${inputs.wallpapers}/static/*.{png,jpg,jpeg,webp})" "$picked"
      fi
      wallpaper=$(readlink -e "$picked")
      state="${config.xdg.stateHome}/noctalia/settings.toml"
      mkdir -p "$(dirname "$state")"
      touch "$state"
      {
        # Keep everything but the saved default/last/per-monitor wallpapers.
        awk '
          /^[[:space:]]*\[/ { skip = /^[[:space:]]*\[wallpaper\.(default|last|monitors\.[^]]*)\][[:space:]]*$/ }
          !skip && NF
        ' "$state"
        printf '[wallpaper.default]\npath = "%s"\n[wallpaper.last]\npath = "%s"\n' "$wallpaper" "$wallpaper"
      } > "$state.new"
      mv "$state.new" "$state"
    '';
  };
in
{
  config = lib.mkIf (osConfig.desktop == "niri") {
    programs.noctalia = {
      enable = true;
      systemd.enable = true;
      settings = {
        # Shown behind workspaces in the overview (see the niri layer-rule).
        backdrop.enabled = true;
        bar.default = {
          start = [
            "control-center"
            "workspaces"
          ];
          center = [ ];
          end = [
            "recorder"
            "battery"
            "network"
            "launcher"
            "bar" # USB manager plugin, see widget.bar
            "date"
          ];
          background_opacity = 0.7;
          concave_edge_corners = false;
          font_weight = 600;
          margin_ends = 0;
          radius = 0;
          scale = 0.95;
          thickness = 32;
        };
        battery.warning_threshold = 15;
        bluetooth.connect_when_enabled = true;
        # External monitor brightness (ddcutil + i2c set up in niri.nix).
        brightness.enable_ddcutil = true;
        calendar.event_time_format = "%I:%M %p";
        control_center.calendar.show_events_card = false;
        control_center.shortcuts = map (type: { inherit type; }) [
          "wifi"
          "bluetooth"
          "caffeine"
          "nightlight"
          "bagusk99/super-caffeine:super-caffeine-toggle"
        ];
        desktop_widgets.enabled = false;
        dock = {
          enabled = true;
          auto_hide = true;
          background_opacity = 0.26;
          border_width = 1.0;
          concave_edge_corners = false;
          launcher_position = "start";
          layer = "overlay";
          magnification = false;
          margin_edge = 8;
          radius = 24;
          reserve_space = false;
          show_dots = true;
        };
        idle = {
          pre_action_fade_seconds = 5.0;
          # Setting any behaviour replaces Noctalia's defaults, so list all.
          # They are off until enabled in the settings window.
          behavior_order = [
            "lock"
            "screen-off"
            "lock-and-suspend"
          ];
          behavior = {
            lock = {
              action = "lock";
              enabled = false;
              timeout = 300.0;
            };
            lock-and-suspend = {
              action = "lock_and_suspend";
              enabled = false;
              timeout = 900.0;
            };
            screen-off = {
              action = "screen_off";
              enabled = false;
              timeout = 660.0;
            };
          };
        };
        location = {
          address = "Scottsdale, AZ";
          custom_schedule = true;
          sunrise = "06:00";
          sunset = "21:00";
        };
        lockscreen = {
          blur_intensity = 0.7;
          blurred_desktop = true;
          fingerprint = false;
          transition = [ "fade" ];
          transition_duration = 500;
        };
        lockscreen_widgets = {
          enabled = true;
          widget_order = [
            "lockscreen-login-box@eDP-1"
            "lockscreen-widget-0000000000000001"
          ];
          widget = {
            "lockscreen-login-box@eDP-1" = {
              type = "login_box";
              output = "eDP-1";
              box_height = 196.0;
              box_width = 810.0;
              cx = 960.0;
              cy = 910.0;
              placement_height = 1080.0;
              placement_width = 1920.0;
              rotation = 0.0;
            };
            lockscreen-widget-0000000000000001 = {
              type = "clock";
              output = "eDP-1";
              box_height = 144.0;
              box_width = 528.0;
              cx = 960.0;
              cy = 236.0;
              placement_height = 1080.0;
              placement_width = 1920.0;
              rotation = 0.0;
              settings = {
                background_radius = 20;
                font_family = "";
                format = "{:%I:%M %p}";
              };
            };
          };
        };
        nightlight.enabled = true;
        osd.background_opacity = 0.5;
        # Only the plugins the settings above use.
        plugins.enabled = [
          "bagusk99/super-caffeine"
          "noctalia/screen_recorder"
          "rylos/usb-manager"
        ];
        plugin_settings."rylos/usb-manager".panel_placement = "floating";
        shell = {
          corner_radius_scale = 1.8;
          font_family = "Adwaita Sans";
          lang = "en";
          polkit_agent = true;
          show_location = false;
          # Fallback for UI without its own format; the bar clock and lock
          # screen clock widgets set theirs separately.
          time_format = "{:%I:%M %p}";
          # Start apps in their own units so a Noctalia restart (e.g. on
          # rebuild) can't kill their helper processes.
          launch_apps_as_systemd_services = true;
          animation.speed = 1.5;
          launcher = {
            category_icons_only = true;
            default_view = "all";
            fetch_exchange_rates = false;
            layout = "simple";
            # Otherwise "t3" shows a calculator result above the T3 Code app.
            # Still available with /calc.
            providers.calculator.global = false;
            show_app_origin_indicator = false;
            width = 640;
          };
          panel = {
            control_center_placement = "floating";
            open_near_click_control_center = true;
            session_placement = "floating";
            transparency_mode = "soft";
          };
          screenshot = {
            annotate = true;
            confirm_region = true;
            directory = "${config.home.homeDirectory}/Pictures/Screenshots";
            skip_annotate_on_copy_save = true;
          };
        };
        theme = {
          mode = "dark";
          source = "wallpaper";
          wallpaper_scheme = "m3-content";
          # Helium follows these colors through its GTK appearance mode
          # (Settings → Appearance → GTK) via adw-gtk3 + the gtk3 template.
          templates = {
            builtin_ids = [
              "gtk3"
              "gtk4"
              "ghostty"
              "kcolorscheme"
              "niri"
              "qt"
            ];
            community_ids = [
              "claude-code"
              "codex"
              "zed"
            ];
          };
        };
        wallpaper = {
          directory = "${inputs.wallpapers}/static";
          transition = [
            "fade"
            "pixel"
            "wipe"
            "zoom"
          ];
        };
        weather.unit = "imperial";
        widget = {
          date = {
            type = "clock";
            format = "{:%a %d %b %I:%M %p}";
          };
          network = {
            type = "network";
            show_label = false;
          };
          bar.type = "rylos/usb-manager:bar";
          recorder.type = "noctalia/screen_recorder:recorder";
        };
      };
    };

    # Seed Noctalia's persisted wallpaper with a random one before it starts, so
    # it opens on it without fading from the old one. Purely cosmetic, so "-"
    # lets Noctalia start even if it fails.
    systemd.user.services.noctalia.Service.ExecStartPre = "-${lib.getExe seedWallpaper}";
  };
}
