{
  environment.persistence."/persist".directories = [
    {
      directory = "/etc/NetworkManager/system-connections";
      mode = "0700";
    }
    "/var/lib/NetworkManager"
    {
      directory = "/var/lib/bluetooth";
      mode = "0700";
    }
    "/var/lib/cups"
    "/var/lib/power-profiles-daemon"
  ];

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = false;
    settings.General = {
      Experimental = true;
      KernelExperimental = true;
    };
  };

  networking = {
    modemmanager.enable = false;
    networkmanager.enable = true;
  };

  services = {
    avahi = {
      enable = true;
      nssmdns4 = true;
    };
    fwupd.enable = true;
    ipp-usb.enable = true;
    power-profiles-daemon.enable = true;
    printing = {
      enable = true;
      # CUPS finds driverless printers through Avahi without this extra daemon.
      browsed.enable = false;
    };
    upower.enable = true;
  };
}
