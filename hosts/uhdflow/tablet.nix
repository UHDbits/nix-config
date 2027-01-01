{
  config,
  lib,
  pkgs,
  ...
}:
let
  keyboardName = "on-screen-keyboard";
  keyboardService = "${keyboardName}.service";
  keyboardWidgetName = "show-keyboard";
  keyboardPlugin = "uhdbits/show-keyboard";
  keyboardWidget = "${keyboardPlugin}:show";
  systemctl = lib.getExe' pkgs.systemd "systemctl";
  noctalia = lib.getExe config.home-manager.users.uhdbits.programs.noctalia.package;
  keyboardControl = pkgs.writeShellScript "uhdflow-on-screen-keyboard" ''
    action=$1
    if [ "$action" = toggle ]; then
      if ${systemctl} --user is-active --quiet ${keyboardService}; then
        action=stop
      else
        action=start
      fi
    fi
    ${systemctl} --user "$action" ${keyboardService}
    # The widget also reads the runtime dir when Noctalia starts or reloads.
    ${noctalia} msg plugin ${keyboardWidget} all refresh >/dev/null 2>&1 || true
  '';

  # Locks iio-niri while the detachable keyboard (USB 0b05:1a30) is attached.
  # Only acts when that changes, so the rotation lock tile still works in between.
  rotationKeyboardLock = pkgs.writeShellScript "uhdflow-rotation-keyboard-lock" ''
    set -eu

    keyboard_attached() {
      local device vendor product
      for device in /sys/bus/usb/devices/*; do
        { read -r vendor < "$device/idVendor" && read -r product < "$device/idProduct"; } 2>/dev/null || continue
        if [ "$vendor:$product" = 0b05:1a30 ]; then
          return 0
        fi
      done
      return 1
    }

    set_lock() {
      ${lib.getExe config.services.iio-niri.package} msg lock-rotation "$1"
      if [ "$1" = true ]; then
        ${lib.getExe config.programs.niri.package} msg output eDP-1 transform normal
      fi
      # The tile only exists while the control center is loaded.
      ${noctalia} msg plugin uhdbits/rotation-lock:toggle all refresh >/dev/null 2>&1 || true
    }

    # Subscribe before the first check so no change is missed in between.
    exec 3< <(exec ${lib.getExe' pkgs.systemd "udevadm"} monitor --udev --subsystem-match=usb/usb_device)

    # iio-niri starts unlocked.
    locked=false
    while true; do
      if keyboard_attached; then attached=true; else attached=false; fi
      if [ "$attached" != "$locked" ]; then
        set_lock "$attached"
        locked=$attached
      fi
      read -r _ <&3 || exit 1
    done
  '';

  wvkbdIpad = pkgs.wvkbd.overrideAttrs (old: {
    pname = "wvkbd-ipad";
    src = pkgs.fetchFromGitHub {
      owner = "CyberMer";
      repo = "wvkbd-ipad";
      rev = "2329b0179e25795b4a74cac3c0053e55a8ff9205";
      hash = "sha256-6yQVsxeNetvbKFaLWHe9dHKYM6PuIi9eTfwWdoCLtEs=";
    };
    makeFlags = (old.makeFlags or [ ]) ++ [ "LAYOUT=ipad" ];
    patches = (old.patches or [ ]) ++ [ ./wvkbd-ipad-slide-in.patch ];
    meta = old.meta // {
      homepage = "https://github.com/CyberMer/wvkbd-ipad";
      mainProgram = "wvkbd-ipad";
    };
  });

  keyboardFonts = pkgs.writeText "wvkbd-ipad-fonts.conf" ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <include>/etc/fonts/fonts.conf</include>
      <dir>${pkgs.nerd-fonts.caskaydia-cove}/share/fonts</dir>
    </fontconfig>
  '';

  noctaliaState = "${config.home-manager.users.uhdbits.xdg.stateHome}/noctalia";
  keyboardThemePath = "${noctaliaState}/wvkbd-ipad.env";
  keyboardThemeTemplate =
    let
      color = name: "{{ colors.${name}.default.hex_stripped }}";
    in
    pkgs.writeText "wvkbd-ipad-theme.env" ''
      WVKBD_THEME_ARGS="${
        lib.concatStringsSep " " [
          "--bg ${color "surface_container_lowest"}"
          "--fg ${color "surface_container_high"}"
          "--fg-sp ${color "surface_container_highest"}"
          "--text ${color "on_surface"}"
          "--text-sp ${color "on_surface"}"
          "--press ${color "primary"}"
          "--press-sp ${color "primary"}"
          "--text-press ${color "on_primary"}"
          "--text-press-sp ${color "on_primary"}"
        ]
      }"
    '';
in
{
  config = lib.mkIf (config.desktop == "niri") {
    home-manager.users.uhdbits = {
      # Chromium only reports focused text fields to Niri's text-input-v3 with these.
      programs.helium-browser.commandLineArgs = [
        "--enable-wayland-ime"
        "--wayland-text-input-version=3"
      ];

      # The launcher can also toggle the keyboard outside tablet mode.
      xdg.desktopEntries.on-screen-keyboard = {
        name = "Toggle On-Screen Keyboard";
        comment = "Toggle showing the keyboard automatically when a text field is focused";
        exec = "${keyboardControl} toggle";
        icon = "input-keyboard";
        categories = [
          "Accessibility"
          "Utility"
        ];
      };

      systemd.user.services.on-screen-keyboard = {
        Service = {
          Environment = "FONTCONFIG_FILE=${keyboardFonts}";
          EnvironmentFile = "-${keyboardThemePath}";
          ExecStart = "${lib.getExe wvkbdIpad} --auto --hidden -H 450 -L 360 --corner-radius 14 $WVKBD_THEME_ARGS";
          Restart = "on-failure";
          RestartSec = "1s";
          RuntimeDirectory = keyboardName;
        };
        Unit = {
          After = [ "graphical-session.target" ];
          Description = "wvkbd-ipad on-screen keyboard";
          PartOf = [ "graphical-session.target" ];
        };
      };

      wayland.windowManager.niri = {
        # The session's niri.service comes from Home Manager, so it must run
        # the patched build too.
        inherit (config.programs.niri) package;
        settings = {
          input = {
            tablet.map-to-output = "eDP-1";
            touch.map-to-output = "eDP-1";
          };
          switch-events = {
            tablet-mode-off.spawn = [
              "${keyboardControl}"
              "stop"
            ];
            tablet-mode-on.spawn = [
              "${keyboardControl}"
              "start"
            ];
          };
        };
      };

      # Rotation lock tile. The community iio_lock plugin only drives
      # iio-hyprland/iio-sway, so this one talks to iio-niri's IPC instead.
      # Plugins in Noctalia's data dir are picked up as the "local" source.
      xdg.dataFile = {
        "noctalia/plugins/rotation-lock/plugin.toml".source = ./rotation-lock/plugin.toml;
        "noctalia/plugins/rotation-lock/toggle.luau".source = pkgs.replaceVars ./rotation-lock/toggle.luau {
          iioNiri = lib.getExe config.services.iio-niri.package;
        };
        "noctalia/plugins/show-keyboard/plugin.toml".source = ./show-keyboard/plugin.toml;
        "noctalia/plugins/show-keyboard/bar.luau".source = pkgs.replaceVars ./show-keyboard/bar.luau {
          inherit keyboardService systemctl;
          keyboardDirectory = keyboardName;
        };
      };
      programs.noctalia.settings = {
        bar.default.end = lib.mkBefore [ keyboardWidgetName ];
        control_center.shortcuts = [ { type = "uhdbits/rotation-lock:toggle"; } ];
        plugins.enabled = [
          "uhdbits/rotation-lock"
          keyboardPlugin
        ];
        theme.templates.user.wvkbd-ipad = {
          input_path = "${keyboardThemeTemplate}";
          output_path = keyboardThemePath;
          post_hook = "${systemctl} --user try-restart ${keyboardService}";
        };
        widget.${keyboardWidgetName}.type = keyboardWidget;
      };
    };

    # niri 26.12 only does three/four-finger gestures on touchpads. This is
    # niri-wm/niri#3180 as reworked in Jitsusama/core.nix (MIT): the same
    # gestures on the touchscreen, following the fingers 1:1, and cancelling
    # the window's touches once a swipe starts so it never lands as a tap.
    # Drop once niri ships touchscreen gestures.
    programs.niri.package = pkgs.niri.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ./niri-touchscreen-gestures.patch ];
      postPatch = (old.postPatch or "") + ''
        # Smithay's cancel requires a pending frame and skips touches already
        # sent in a frame, which leaves the first fingers of a swipe active in
        # Wayland clients.
        substituteInPlace "$cargoDepsCopy"/source-git-*/smithay-*/src/input/touch/mod.rs \
          --replace-fail '    fn cancel(&mut self, data: &mut D, seat: &Seat<D>) {
                let Some(marker) = self.pending_frame.take() else {
                    tracing::warn!("cancel called without prior events");
                    return;
                };

                for state in self.focus.values_mut() {
                    if state.current.map(|c| c == state.pending).unwrap_or(false) {
                        continue;
                    }

                    state.current = Some(marker);

                    if let Some((focus, _)) = state.focus.take() {' '    fn cancel(&mut self, data: &mut D, seat: &Seat<D>) {
                let marker = self
                    .pending_frame
                    .take()
                    .unwrap_or_else(|| FrameMarker(frame_marker::next()));

                for state in self.focus.values_mut() {
                    state.frame_pending = None;
                    if let Some((focus, _)) = state.focus.take() {
                        state.current = Some(marker);'
      '';
    });

    # Without --monitor, iio-niri rotates whichever output Niri lists first.
    services.iio-niri = {
      enable = true;
      extraArgs = [
        "--monitor"
        "eDP-1"
      ];
    };

    # Tied to iio-niri, which forgets the lock when it restarts.
    systemd.user.services.rotation-keyboard-lock = {
      description = "Lock screen rotation while the keyboard is attached";
      after = [ "iio-niri.service" ];
      bindsTo = [ "iio-niri.service" ];
      partOf = [ "iio-niri.service" ];
      wantedBy = [ "iio-niri.service" ];
      serviceConfig = {
        ExecStart = rotationKeyboardLock;
        # Also covers iio-niri's socket not being up yet at login.
        Restart = "on-failure";
        RestartSec = 2;
      };
    };
  };
}
