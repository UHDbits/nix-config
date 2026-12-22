{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
{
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
        radius_bottom_left = 0;
        radius_bottom_right = 0;
        radius_top_left = 0;
        radius_top_right = 0;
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
        behavior_order = [
          "lock"
          "screen-off"
          "lock-and-suspend"
        ];
        behavior =
          lib.mapAttrs
            (
              _: b:
              {
                enabled = false;
                command = "";
                resume_command = "";
                locked_timeout = 0.0;
              }
              // b
            )
            {
              lock = {
                action = "lock";
                timeout = 300.0;
              };
              screen-off = {
                action = "screen_off";
                timeout = 660.0;
              };
              lock-and-suspend = {
                action = "lock_and_suspend";
                timeout = 900.0;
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
            settings = {
              background_color = "surface_container";
              background_opacity = 0.88;
              background_radius = 12.0;
              center_password_text = false;
              input_opacity = 1.0;
              input_radius = 6.0;
              layout = "regular";
              show_caps_lock = true;
              show_keyboard_layout = true;
              show_login_button = true;
              show_media = true;
              show_media_controls = true;
              show_password_reveal = true;
              show_session_buttons = true;
              show_unlock_hint = true;
              show_weather = true;
            };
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
            "btop"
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
            "micro"
            "zed"
            "fastfetch"
            "cosmic"
            "fcitx5"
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
        clock = {
          type = "clock";
          capsule = false;
          format = "{:%I:%M %p}";
        };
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

  # Seed Noctalia's persisted wallpaper with the one picked at boot
  # (modules/features/niri.nix) before it starts, so the session
  # matches the greeter and opens on it without fading from the old one.
  systemd.user.services.noctalia.Service.ExecStartPre = toString (
    pkgs.writeShellScript "noctalia-seed-boot-wallpaper" ''
      set -eu
      target=$(${pkgs.coreutils}/bin/readlink -e /run/boot-wallpaper) || exit 0
      state="${config.xdg.stateHome}/noctalia/settings.toml"
      ${pkgs.coreutils}/bin/mkdir -p "$(${pkgs.coreutils}/bin/dirname "$state")"
      tmp=$(${pkgs.coreutils}/bin/mktemp "$state.XXXXXX")
      trap '${pkgs.coreutils}/bin/rm -f "$tmp"' EXIT
      {
        if [ -f "$state" ]; then
          # Drop the saved default/last/per-monitor wallpaper tables.
          ${pkgs.gawk}/bin/awk '
            /^[[:space:]]*\[/ { skip = ($0 ~ /^[[:space:]]*\[wallpaper\.(default|last|monitors\.[^]]*)\][[:space:]]*$/) }
            !skip { line[n++] = $0 }
            END { while (n > 0 && line[n - 1] ~ /^[[:space:]]*$/) n--; for (i = 0; i < n; i++) print line[i] }
          ' "$state"
        fi
        printf '\n[wallpaper.default]\npath = "%s"\n\n[wallpaper.last]\npath = "%s"\n' "$target" "$target"
      } > "$tmp"
      ${pkgs.coreutils}/bin/mv "$tmp" "$state"
    ''
  );
}
