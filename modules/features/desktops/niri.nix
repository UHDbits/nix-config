{
  config,
  lib,
  pkgs,
  ...
}:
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
      greetd = {
        enable = true;
        settings.default_session.command = lib.escapeShellArgs [
          (lib.getExe pkgs.tuigreet)
          "--sessions"
          "${config.services.displayManager.sessionData.desktops}/share/wayland-sessions"
          # Together these skip straight to the password prompt.
          "--remember"
          "--user"
          "uhdbits"
          "--asterisks"
          "--time"
          "--time-format"
          "%a %d %b %I:%M %p"
        ];
        useTextGreeter = true;
      };
      # On by default for graphical sessions, but nothing here uses it.
      speechd.enable = false;
    };

    # greetd defaults to Type=idle, which stalls up to 5s waiting for other boot
    # jobs so their output can't draw over the greeter; quiet boot has none.
    systemd.services.greetd.serviceConfig.Type = lib.mkForce "simple";
  };
}
