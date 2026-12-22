{
  boot = {
    bcache.enable = false;
    consoleLogLevel = 3;
    kernelParams = [
      "quiet"
      "splash"
      "udev.log_level=3"
    ];
    loader = {
      efi.canTouchEfiVariables = true;
      limine = {
        enable = true;
        enableEditor = false;
        maxGenerations = 5;
        style.wallpapers = [ ../../assets/wallpaper.jpg ];
      };
      timeout = 10;
    };
    plymouth.enable = true;
  };
}
