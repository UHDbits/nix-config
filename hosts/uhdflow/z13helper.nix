{ inputs, ... }:
let
  profileConfig = ./z13helper-config.json;
in
{
  imports = [ inputs.z13helper.nixosModules.default ];

  # z13helperd restores the last applied profile from its state file at boot.
  environment.persistence."/persist".directories = [
    {
      directory = "/var/lib/z13helper";
      group = "z13helper";
      mode = "0750";
    }
  ];

  hardware.cpu.amd.ryzen-smu.enable = true;

  home-manager.users.uhdbits = { lib, ... }: {
    imports = [ inputs.z13helper.homeModules.default ];
    # Home Manager replaces the writable config. Reload it in the resident
    # app so profile changes are applied without waiting for the next login.
    home.activation.z13helperConfig = lib.hm.dag.entryBefore [ "reloadSystemd" ] (lib.mkDefault "");
    systemd.user.services.z13helper.Unit.X-Restart-Triggers = [
      (builtins.hashFile "sha256" profileConfig)
    ];
    programs.z13helper = {
      enable = true;
      systemd.enable = true;
      settings = builtins.fromJSON (builtins.readFile profileConfig);
    };
  };

  # TuneD provides the power-profiles-daemon D-Bus API via tuned-ppd.
  programs.z13helper.enablePowerProfilesDaemon = false;

  services.z13helperd = {
    enable = true;
    settings = {
      batteryLimit = 100;
      lighting = {
        keyboard.enable = false;
        lightbar.enable = false;
      };
    };
    users = [ "uhdbits" ];
  };
}
