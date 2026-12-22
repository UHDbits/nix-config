{
  config,
  lib,
  pkgs,
  ...
}:
let
  loginOrder = config.security.pam.services.greetd.rules.session.login.order;
in
{
  options.autoLogin.enable = lib.mkEnableOption "logging in with the disk passphrase entered at boot; the login keyring must use that passphrase too";

  config = lib.mkIf config.autoLogin.enable {
    assertions = [
      {
        assertion = config.storage.luks.mode == "passphrase" && config.desktop == "niri";
        message = "autoLogin requires storage.luks.mode = \"passphrase\" and the niri desktop.";
      }
    ];

    # Only runs once per boot; logging out returns to the greeter.
    services.greetd.settings.initial_session = {
      command = "niri-session";
      user = "uhdbits";
    };

    security.pam.services.greetd.rules.session = {
      # Autologin skips the greeter, which normally sets these.
      session_env = {
        order = loginOrder - 20;
        control = "optional";
        modulePath = "${pkgs.linux-pam}/lib/security/pam_env.so";
        args = [
          "conffile=${pkgs.writeText "niri-session-env" ''
            XDG_SESSION_TYPE DEFAULT=wayland
            XDG_CURRENT_DESKTOP DEFAULT=niri
            XDG_SESSION_DESKTOP DEFAULT=niri
          ''}"
          "readenv=0"
        ];
      };
      # Autologin skips PAM auth, so hand the keyring the disk passphrase here.
      fde_boot_pw = {
        order = loginOrder - 10;
        control = "optional";
        modulePath = "${pkgs.pam_fde_boot_pw}/lib/security/pam_fde_boot_pw.so";
        args = [ "inject_for=gkr" ];
      };
    };
  };
}
