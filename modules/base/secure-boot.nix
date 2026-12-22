{ config, lib, ... }:
{
  options.secureBoot.enable = lib.mkEnableOption "Limine Secure Boot";

  config = lib.mkIf config.secureBoot.enable {
    boot.loader.limine.secureBoot.enable = true;
    # The signing keys, created with sbctl.
    environment.persistence."/persist".directories = [ "/var/lib/sbctl" ];
  };
}
