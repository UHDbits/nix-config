{ inputs, ... }:
let
  mkProfile = name: {
    appearance.layout = "vertical";
    settings = {
      extensions.theme = {
        id = "";
        # 1 = GTK theme in Chromium's ui::SystemTheme.
        system_theme = 1;
      };
      profile.name = name;
      vertical_tabs.expand_on_hover = true;
      # Chromium defaults `standard` to serif on Linux, so override all four
      # web font families explicitly to match the desktop fontconfig defaults.
      webkit.webprefs.fonts = {
        fixed.Zyyy = "JetBrains Mono";
        sansserif.Zyyy = "Adwaita Sans";
        serif.Zyyy = "Liberation Serif";
        standard.Zyyy = "Adwaita Sans";
      };
    };
  };
in
{
  imports = [ inputs.helium.homeModules.default ];

  programs.helium-browser = {
    enable = true;
    commandLineArgs = [
      "--profile-directory=Default"
      "--ozone-platform-hint=auto"
      "--enable-zero-copy"
      "--enable-features=AcceleratedVideoDecodeLinuxGL,AcceleratedVideoDecodeLinuxZeroCopyGL,AcceleratedVideoEncoder,VaapiIgnoreDriverChecks,ParallelDownloading"
    ];
    localState.profile.info_cache = {
      Default = {
        is_using_default_name = false;
        name = "Main";
      };
      School = {
        avatar_icon = "chrome://theme/IDR_PROFILE_AVATAR_26";
        is_using_default_avatar = true;
        is_using_default_name = false;
        name = "School";
      };
    };
    profiles = {
      default = mkProfile "Main";
      school = mkProfile "School" // {
        path = "School";
      };
    };
  };
}
